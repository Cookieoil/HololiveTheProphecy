#!/usr/bin/env python3
"""Diff-scoped mutation check: does a change's own test actually fail when its new logic breaks?

A new assertion like `assert_int(clamp(5)).is_equal(5)` passes whether the clamp exists or not
when the bound it tests never crosses the boundary: the suite is green, the line is uncovered,
and no static rule can see the difference. A surviving mutant is that gap stated as evidence.

Scope: only lines a change *adds* under `Core/`, `Managers/`, `Skills/` - the trunk state
transitions - and only deterministic single-operator flips (comparison strictness, arithmetic,
`and`/`or`, `true`/`false`). A file reached by more than `--max-suites` suites is mutated with
the first `--max-suites` suites, and a survivor is rerun against the dropped suites; both sets
are named in the notes rather than silently skipped.

Usage:
    python Tools/mutate_diff.py --base origin/main
    python Tools/mutate_diff.py                     # working tree vs HEAD
    python Tools/mutate_diff.py --report            # name the mutants, run nothing

Exit codes: 0 no survivor, 1 a survivor (or a red baseline / unfetched base), 2 bad invocation.
"""

from __future__ import annotations

import argparse
import importlib.util
import pathlib
import re
import subprocess
import sys
from typing import Callable, NamedTuple

TRUNK_PREFIXES = ("Core/", "Managers/", "Skills/")
SCRIPT_SUFFIX = ".gd"
DEFAULT_LIMIT = 12
DEFAULT_MAX_SUITES = 15
DEFAULT_TIMEOUT = 180

DIFF_FILE_HEADER = re.compile(r"^diff --git a/(.+?) b/(.+)$")
DIFF_HUNK = re.compile(r"^@@ -\d+(?:,\d+)? \+(\d+)(?:,\d+)? @@")

# STRICT: a boundary flip is the off-by-one a test written against the happy path never sees.
COMPARISONS = (
    re.compile(r"(?<![<>=!\-])>="),
    re.compile(r"(?<![<>=!\-])<="),
    re.compile(r"(?<![<>=!\-])=="),
    re.compile(r"(?<![<>=!\-])!="),
    re.compile(r"(?<![<>=!\-])>(?!=)"),
    re.compile(r"(?<![<>=!\-])<(?!=)"),
)
ARITHMETIC = (
    re.compile(r"(?<=\s)\+(?=\s)"),
    re.compile(r"(?<=\s)-(?=\s)"),
)
LOGIC = (re.compile(r"(?<![A-Za-z0-9_])(and|or)(?![A-Za-z0-9_])"),)
BOOLEANS = (re.compile(r"(?<![A-Za-z0-9_])(true|false)(?![A-Za-z0-9_])"),)
FLIP = {
    ">=": ">", "<=": "<", "==": "!=", "!=": "==", ">": ">=", "<": "<=",
    "+": "-", "-": "+",
    "and": "or", "or": "and", "true": "false", "false": "true",
}
DECLARATION_PREFIXES = ("@", "func ", "static func ", "class_name ", "extends ", "signal ")


class Mutant(NamedTuple):
    """One single-line change: the file, the 1-based line, and the flip applied to it."""

    path: str
    line: int
    before: str
    after: str
    note: str


Runner = Callable[[pathlib.Path, list[str], int], "bool | None"]


def _git_diff(root: pathlib.Path, base: str | None) -> str | None:
    args = ["git", "-C", str(root), "diff", "-U0", "--no-color", "--no-ext-diff"]
    args.append(f"{base}...HEAD" if base else "HEAD")
    try:
        completed = subprocess.run(
            args, capture_output=True, text=True, encoding="utf-8", errors="replace", check=False
        )
    except OSError:
        return None
    return completed.stdout if completed.returncode == 0 else None


def _added_lines(diff_text: str) -> dict[str, list[tuple[int, str]]]:
    """`path -> [(line_no, text)]` for every line a unified diff adds."""
    added: dict[str, list[tuple[int, str]]] = {}
    path = ""
    line_no = 0
    for raw in diff_text.splitlines():
        header = DIFF_FILE_HEADER.match(raw)
        if header:
            path = header.group(2).strip()
            continue
        if raw.startswith("+++ "):
            candidate = raw[4:].strip()
            path = candidate[2:] if candidate.startswith("b/") else ""
            continue
        if raw.startswith("--- "):
            continue
        hunk = DIFF_HUNK.match(raw)
        if hunk:
            line_no = int(hunk.group(1))
            continue
        if not path:
            continue
        if raw.startswith("+"):
            added.setdefault(path, []).append((line_no, raw[1:]))
            line_no += 1
        elif raw.startswith(" "):
            line_no += 1
    return added


def _in_scope(path: str) -> bool:
    return path.endswith(SCRIPT_SUFFIX) and path.startswith(TRUNK_PREFIXES)


def _code_mask(line: str) -> str:
    """The line with quoted spans blanked and the comment cut, at the same character offsets."""
    out: list[str] = []
    quote = ""
    escaped = False
    for char in line:
        if escaped:
            escaped = False
            out.append(" ")
            continue
        if quote:
            if char == "\\":
                escaped = True
            elif char == quote:
                quote = ""
            out.append(" ")
            continue
        if char in "\"'":
            quote = char
            out.append(" ")
            continue
        if char == "#":
            break
        out.append(char)
    return "".join(out)


def _strip_comment(line: str) -> str:
    """The line up to the first unquoted `#`, keeping string literals intact."""
    out: list[str] = []
    quote = ""
    escaped = False
    for char in line:
        if escaped:
            escaped = False
            out.append(char)
            continue
        if quote:
            if char == "\\":
                escaped = True
            elif char == quote:
                quote = ""
            out.append(char)
            continue
        if char in "\"'":
            quote = char
            out.append(char)
            continue
        if char == "#":
            break
        out.append(char)
    return "".join(out)


def _arithmetic_evidence(code: str) -> bool:
    """True when a `+`/`-` flip has numeric evidence and no string or array operand."""
    if '"' in code or "'" in code or "[" in code or "]" in code:
        return False
    if re.search(r"\b(?:String|StringName|Array|Packed\w+)\b", code):
        return False
    if re.search(r"\b(?:str|tr)\s*\(", code):
        return False
    if re.search(r"\b(?:int|float|double|Vector[234]i?)\b", code):
        return True
    return re.search(r"\d", code) is not None


def _line_mutant(text: str) -> tuple[str, str] | None:
    """`(mutated_line, note)` for the first deterministic flip on this line, or None."""
    mask = _code_mask(text)
    stripped = mask.lstrip()
    if not stripped or stripped.startswith(DECLARATION_PREFIXES):
        return None
    code = _strip_comment(text)
    for group in (COMPARISONS, ARITHMETIC, LOGIC, BOOLEANS):
        if group is ARITHMETIC and not _arithmetic_evidence(code):
            continue
        for pattern in group:
            found = pattern.search(mask)
            if found:
                original = found.group(0)
                replacement = FLIP[original]
                return (
                    text[:found.start()] + replacement + text[found.end():],
                    f"{original} -> {replacement}",
                )
    return None


def _affected_module():
    """Tools/affected_tests.py loaded by path, so the suite pick is the same one `-Changed` uses."""
    path = pathlib.Path(__file__).with_name("affected_tests.py")
    if not path.is_file():
        return None
    spec = importlib.util.spec_from_file_location("affected_tests", path)
    if spec is None or spec.loader is None:
        return None
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def _read_source(path: pathlib.Path) -> str:
    with open(path, encoding="utf-8", errors="replace", newline="") as handle:
        return handle.read()


def _write_source(path: pathlib.Path, text: str) -> None:
    with open(path, "w", encoding="utf-8", newline="") as handle:
        handle.write(text)


def _line_ending(original: str) -> str:
    for ending in ("\r\n", "\n", "\r"):
        if original.endswith(ending):
            return ending
    return ""


def _godot_runner(root: pathlib.Path, suites: list[str], timeout: int) -> bool | None:
    """True when every suite passed, None when the run produced no verdict."""
    script = root / "Tools" / "run_godot.ps1"
    if not script.is_file():
        return None
    args = [
        "pwsh", "-NoProfile", "-File", str(script),
        "--headless", "--path", ".", "-s", "res://addons/gdUnit4/bin/GdUnitCmdTool.gd",
    ]
    for suite in suites:
        args += ["-a", f"res://GDTest/{suite}.gd"]
    args += ["-c", "--ignoreHeadlessMode"]
    try:
        completed = subprocess.run(
            args, cwd=root, capture_output=True, text=True, encoding="utf-8", errors="replace",
            timeout=timeout, check=False,
        )
    except (OSError, subprocess.TimeoutExpired):
        return None
    return completed.returncode == 0


def _rank_suites(path: str, suites: list[str]) -> list[str]:
    """The mirrored `GDTest/<Name>Test.gd` first, then the rest by name."""
    own = pathlib.PurePosixPath(path).stem + "Test"
    return sorted(suites, key=lambda name: (0 if name == own else 1, name))


def _plan(
    root: pathlib.Path, added: dict[str, list[tuple[int, str]]], limit: int, max_suites: int
) -> tuple[list[tuple[Mutant, list[str], list[str]]], list[str], int, bool]:
    """The mutants, notes, skipped-file count, and whether any added line went unmutated."""
    affected = _affected_module()
    if affected is None:
        return [], ["affected_tests.py is missing - no suite can be picked, nothing was mutated"], 0, True
    suites = affected.load_suites(root)
    planned: list[tuple[Mutant, list[str], list[str]]] = []
    notes: list[str] = []
    skipped_files = 0
    unmutated = False
    for path in sorted(added):
        if not _in_scope(path) or not (root / path).is_file():
            continue
        candidates: list[tuple[int, str, tuple[str, str]]] = []
        for line_no, text in sorted(added[path]):
            mutant = _line_mutant(text)
            if mutant is not None:
                candidates.append((line_no, text, mutant))
        if not candidates:
            continue
        found = _rank_suites(path, sorted(affected.suites_for(root, path, suites) & set(suites)))
        spare: list[str] = []
        if not found:
            notes.append(f"{path}: no suite names this script - its added lines are not mutated")
            skipped_files += 1
            unmutated = True
            continue
        if len(found) > max_suites:
            if max_suites <= 0:
                notes.append(
                    f"{path}: {len(found)} suites reach this file (over --max-suites 0) - "
                    "not mutated"
                )
                skipped_files += 1
                unmutated = True
                continue
            notes.append(
                f"{path}: {len(found)} suites reach this file (over --max-suites {max_suites}) - "
                f"mutating with the first {max_suites}"
            )
            spare = found[max_suites:]
            found = found[:max_suites]
        for line_no, text, mutant in candidates:
            if len(planned) >= limit:
                notes.append(f"{path}: more added lines past --limit {limit} were not mutated")
                unmutated = True
                break
            planned.append((Mutant(path, line_no, text, mutant[0], mutant[1]), found, spare))
    return planned, notes, skipped_files, unmutated


def run(
    root: pathlib.Path,
    base: str | None,
    limit: int,
    max_suites: int,
    timeout: int,
    runner: Runner,
    report_only: bool = False,
) -> tuple[list[str], dict[str, int]]:
    """Messages (errors and notes) and the counts that keep a zero from reading as proof."""
    counts = {"mutants": 0, "killed": 0, "survived": 0, "inconclusive": 0, "skipped": 0}
    messages: list[str] = []
    diff_text = _git_diff(root, base)
    if diff_text is None:
        return [f"mutate_diff: could not read the diff{_base_note(base)}"], counts
    planned, notes, skipped_files, unmutated = _plan(
        root, _added_lines(diff_text), limit, max_suites
    )
    counts["mutants"] = len(planned)
    counts["skipped"] = skipped_files
    counts["unmutated"] = 1 if unmutated else 0
    messages.extend(notes)
    if report_only or not planned:
        for mutant, suite_names, _spare in planned:
            messages.append(
                f"{mutant.path}:{mutant.line}: would flip {mutant.note} [{', '.join(suite_names)}]"
            )
        return messages, counts
    baseline_suites = sorted(
        {name for _, suite_names, spare in planned for name in (*suite_names, *spare)}
    )
    baseline = runner(root, baseline_suites, timeout)
    if baseline is None:
        messages.append(
            "mutate_diff: the baseline run produced no verdict (no engine, or a timeout) - "
            "a mutation result would be a guess"
        )
        return messages, counts
    if not baseline:
        messages.append(
            "mutate_diff: the baseline run already fails - fix the suite before a mutant can "
            "prove anything"
        )
        return messages, counts
    for mutant, suite_names, spare in planned:
        messages.extend(_judge(root, mutant, suite_names, spare, timeout, runner, counts))
    return messages, counts


def _base_note(base: str | None) -> str:
    return f" against `{base}...HEAD`" if base else ""


def _judge(
    root: pathlib.Path,
    mutant: Mutant,
    suite_names: list[str],
    spare_suites: list[str],
    timeout: int,
    runner: Runner,
    counts: dict[str, int],
) -> list[str]:
    """Apply one mutant, run its suites, restore the file, and say what the verdict means."""
    target = root / mutant.path
    original = _read_source(target)
    lines = original.splitlines(keepends=True)
    if mutant.line < 1 or mutant.line > len(lines):
        return []
    if lines[mutant.line - 1].rstrip("\r\n") != mutant.before:
        counts["inconclusive"] += 1
        return [
            (
                f"{mutant.path}:{mutant.line}: NOTE: the working file does not carry the line "
                f"the diff added (`{mutant.before.strip()}`) - it moved since HEAD, so this "
                "mutant was never applied and the line was not judged"
            )
        ]
    lines[mutant.line - 1] = mutant.after + _line_ending(lines[mutant.line - 1])
    try:
        _write_source(target, "".join(lines))
        passed = runner(root, suite_names, timeout)
        if passed is True and spare_suites:
            passed = runner(root, spare_suites, timeout)
    finally:
        _write_source(target, original)
    if passed is None:
        counts["inconclusive"] += 1
        return [
            (
                f"{mutant.path}:{mutant.line}: NOTE: no verdict on {mutant.note} - the run timed "
                "out, so this line was not judged"
            )
        ]
    if not passed:
        counts["killed"] += 1
        return []
    counts["survived"] += 1
    return [
        (
            f"{mutant.path}:{mutant.line}: ERROR: mutant survived - {', '.join(suite_names)} "
            f"still pass when the line becomes `{mutant.after.strip()}` (was "
            f"`{mutant.before.strip()}`); the behaviour this line guards is not asserted"
        )
    ]


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Mutate the trunk lines a diff adds and report the mutants the suites miss."
    )
    parser.add_argument(
        "--root", type=pathlib.Path, default=pathlib.Path(__file__).resolve().parent.parent
    )
    parser.add_argument("--base", default=None, help="diff `<base>...HEAD`; default is HEAD")
    parser.add_argument("--limit", type=int, default=DEFAULT_LIMIT, help="mutants to run")
    parser.add_argument(
        "--max-suites", type=int, default=DEFAULT_MAX_SUITES, help="skip a file this many reach"
    )
    parser.add_argument("--timeout", type=int, default=DEFAULT_TIMEOUT, help="seconds per run")
    parser.add_argument(
        "--fail-on-unmutated",
        action="store_true",
        help="exit 1 when added trunk lines were left unmutated or cut by --limit",
    )
    parser.add_argument("--report", action="store_true", help="name the mutants, run nothing")
    args = parser.parse_args(argv)
    messages, counts = run(
        args.root.resolve(), args.base, args.limit, args.max_suites, args.timeout,
        _godot_runner, args.report,
    )
    if messages:
        print("\n".join(messages))
    print(
        f"\nmutate_diff: {counts['mutants']} mutant(s) - {counts['killed']} killed, "
        f"{counts['survived']} survived, {counts['inconclusive']} inconclusive, "
        f"{counts['skipped']} skipped file(s)"
    )
    unmutated = counts.get("unmutated", 0) > 0
    failed = any(": ERROR:" in message for message in messages) or any(
        message.startswith("mutate_diff:") for message in messages
    )
    return 1 if failed or (args.fail_on_unmutated and unmutated) else 0


if __name__ == "__main__":
    sys.exit(main())

