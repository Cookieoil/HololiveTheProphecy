#!/usr/bin/env python3
"""Entropy audit: the drift every other gate is blind to because each file is valid.

    python Tools/audit_entropy.py
    python Tools/audit_entropy.py --root .

Why this exists: the gates judge files one at a time - does the script compile, does the
data parse, does the index match - so a file can be perfectly valid while the system it
belongs to has quietly rotted. Two shapes of that rot are caught here, and both are
invisible in review because nothing in the diff is wrong:

  * a **dead flag** - a key in `Data/json/features.json` that no runtime script ever
    reads. It still parses, it still validates, and it gates nothing, so a reader trusts
    a rollout that does not exist.
  * an **orphan signal** - a `signal` declared on the EventBus that nothing emits and
    nothing connects. Signal Up, Call Down says a child announces itself upward; a signal
    with no raiser or no listener is a promise the tree no longer keeps.

`--grade` answers the other half of the same question as a report rather than a verdict: where the
rot is starting, not whether it is a defect. It prints a bounded scorecard - the folders by size and
largest file, the scripts no `GDTest/` suite names, the files carrying the most `#` lines - so a
`/gc` pass picks its target from evidence instead of scanning the tree. Like the graduation note it
never fails, because none of those numbers is wrong on its own; only a diff can say whether this
week's change made one of them worse.

A third shape is reported but does not fail: a flag that ships to every run, enabled,
with no `canary`. That is not drift, it is a decision that has not been made - the kill
switch is all that is left of it - so the audit names the list and lets the review pick
keep-or-delete. Only a finding the repository can call wrong fails the run.

A fourth is the mirror image and is reported the same way: a flag parked off (`enabled`:
false). Its code still ships, so the note is what keeps a parked backdrop or a staged
experiment from being forgotten between two releases; whether it comes back or the flag
goes is again the review's call, not a linter's.

A fifth is a scratch script left in the tree - a probe written to answer one question and
never deleted. It parses and it lints, so no other gate sees it, but it ships in the next
commit and the next session reads it as a real tool. Only its name says so, which is why
this audit is the gate that can: a tool nobody declares is drift.

Deliberately not checked here: a stale `Tools/slop_baseline.json` entry, which
`Tools/line_godot_slop.py --strict` already fails on, and anything the navigation index
already proves. A second copy of a gate is a cache that goes stale.

A sixth is a **dead private function**: a `func _probe(` nothing in the tree names (the
engine's own virtuals excluded). It compiles and lints, and it is the removable
exploratory edit an agent leaves behind in an otherwise clean patch (TRIM, arXiv:2607.18161).

Exit codes: 0 no drift, 1 at least one finding.
"""

from __future__ import annotations

import argparse
import importlib.util
import json
import pathlib
import re
import sys

# The shipped game: `Tools/` and `GDTest/` may name a flag (a replay tool, a test fixture)
# without the run gating on it, which is exactly the case this audit is looking for.
RUNTIME_DIRS = ("Core", "Managers", "Scenes", "Skills")

FEATURES_PATH = "Data/json/features.json"
EVENT_BUS_PATH = "Managers/EventBus.gd"
# The suites a script is "reached" by for the scorecard: the grade is a pointer to where to look,
# not a coverage measurement, so naming the file or its class in a suite is the whole test.
TEST_DIR = "GDTest"
# A script past this many lines is the size where one function has stopped being readable at a
# glance, which is the shape that quietly accumulates in a UI script nobody splits.
LARGE_SCRIPT_LINES = 400
GRADE_TOP = 5
# Single-`#` lines only: a `##` doc line is the generated map and is ratcheted by a different gate,
# so counting it here would point a cleanup at the contract instead of at the prose beside it.
COMMENT_LINE_COUNT = re.compile(r"^[ \t]*#(?!#)", re.MULTILINE)

SIGNAL_DECLARATION = re.compile(r"^signal[ \t]+([A-Za-z_][A-Za-z0-9_]*)", re.MULTILINE)

# SCRATCH: probe names this repo's transcripts used (`_tmp*`, `*_tmp*`, `Zz*`), and a `.uid` too.
SCRATCH_NAME = re.compile(r"^(?:zz|_?tmp|[^/]*_tmp)", re.IGNORECASE)
# SCRATCH: the code trees only; `reports/` is gitignored scratch space.
SCRATCH_PARTS = ("Tools", TEST_DIR, *RUNTIME_DIRS)

# A `#` line is prose, not a use: a flag named only in a doc comment gates nothing, and a
# `.connect(` quoted in a comment listens to nothing. Stripping the lines before the search
# is what keeps the audit from being satisfied by a mention.
COMMENT_LINE = re.compile(r"^[ \t]*#.*$", re.MULTILINE)

# TRIM: a private function nothing names is a removable edit; engine virtuals are excluded.
PRIVATE_FUNCTION = re.compile(r"^(?:static\s+)?func\s+(_[A-Za-z0-9_]+)\s*\(", re.MULTILINE)
VIRTUAL_FUNCTIONS = frozenset({
    "_init", "_ready", "_process", "_physics_process", "_enter_tree", "_exit_tree",
    "_input", "_unhandled_input", "_unhandled_key_input", "_shortcut_input", "_gui_input",
    "_draw", "_notification", "_to_string", "_get_property_list", "_set", "_get",
    "_validate_property", "_can_drop_data", "_drop_data", "_get_drag_data",
    "_make_custom_tooltip", "_get_configuration_warnings", "_integrate_forces",
    "_visibility_changed", "_get_minimum_size", "_has_point", "_get_tooltip", "_about_to_stringify",
})
# The files that can name a private function: tests call internals, scenes connect handlers.
REFERENCE_SUFFIXES = (".gd", ".tscn")
EXCLUDED_PARTS = {"addons", ".godot", ".git", "Trash", "bin", "reports", "__pycache__", "Playground"}


def _runtime_sources(root: pathlib.Path) -> list[tuple[str, str]]:
    """Every first-party runtime script, as (repository path, code), in a stable order.

    Code, not source: the `#` lines are removed here so neither the flag search nor the
    signal search can be satisfied by a comment that merely names the thing.
    """
    sources: list[tuple[str, str]] = []
    for directory in RUNTIME_DIRS:
        base = root / directory
        if not base.is_dir():
            continue
        for path in sorted(base.rglob("*.gd")):
            if path.is_file():
                text = path.read_text(encoding="utf-8", errors="replace")
                sources.append((path.relative_to(root).as_posix(), COMMENT_LINE.sub("", text)))
    return sources


def _flags(root: pathlib.Path) -> tuple[dict, str]:
    """The declared flags, and the reason there are none to judge ('' when there are)."""
    path = root / FEATURES_PATH
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError) as problem:
        return {}, f"{FEATURES_PATH}: cannot be read ({problem})"
    flags = data.get("flags") if isinstance(data, dict) else None
    if not isinstance(flags, dict):
        return {}, f"{FEATURES_PATH}: no `flags` object, so no flag can be judged"
    return flags, ""


def _share(entry: dict) -> int:
    """A rollout percent as an int, or -1 when the entry does not state one readable."""
    try:
        return int(float(entry.get("rollout_percent", 100)))
    except (TypeError, ValueError):
        return -1


def _reference_texts(root: pathlib.Path, runtime: list[tuple[str, str]]) -> list[tuple[str, str]]:
    """Every file that could name a private function: runtime code, tools, tests and scenes.

    Comments in `.gd` are stripped for the same reason a flag search strips them: a name
    quoted in prose is not a call. A `.tscn` connection or animation track is a real caller.
    """
    texts: list[tuple[str, str]] = list(runtime)
    seen = {rel for rel, _ in runtime}
    for path in sorted(root.rglob("*")):
        if not path.is_file() or path.suffix not in REFERENCE_SUFFIXES:
            continue
        rel = path.relative_to(root).as_posix()
        if EXCLUDED_PARTS.intersection(path.parts) or rel in seen:
            continue
        try:
            text = path.read_text(encoding="utf-8", errors="replace")
        except OSError:
            continue
        code = COMMENT_LINE.sub("", text) if path.suffix == ".gd" else text
        texts.append((path.relative_to(root).as_posix(), code))
    return texts


def _dead_private_findings(root: pathlib.Path, runtime: list[tuple[str, str]]) -> tuple[list[str], int]:
    """Findings for private functions nothing in the tree names, plus how many were scanned."""
    references = _reference_texts(root, runtime)
    findings: list[str] = []
    scanned = 0
    for rel, code in runtime:
        for match in PRIVATE_FUNCTION.finditer(code):
            name = match.group(1)
            if name in VIRTUAL_FUNCTIONS:
                continue
            scanned += 1
            declaration = re.compile(r"(?m)^(?:static\s+)?func\s+" + re.escape(name) + r"\s*\(")
            declarations = sum(len(declaration.findall(text)) for _, text in references)
            use = re.compile(r"\b" + re.escape(name) + r"\b")
            occurrences = sum(len(use.findall(text)) for _, text in references)
            if occurrences > declarations:
                continue
            line = code.count("\n", 0, match.start()) + 1
            findings.append(
                f"{rel}:{line}: private function `{name}` is never referenced anywhere in the tree - "
                "a dead probe left behind; delete it or call it"
            )
    return findings, scanned


def _clone_module():
    """Tools/clone_check.py loaded by path, so `--grade` can report legacy clones."""
    path = pathlib.Path(__file__).with_name("clone_check.py")
    if not path.is_file():
        return None
    spec = importlib.util.spec_from_file_location("clone_check", path)
    if spec is None or spec.loader is None:
        return None
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def check(root: pathlib.Path) -> tuple[list[str], list[str], dict[str, int]]: # noqa: C901 - legacy: complexity 21, do not grow
    """Findings (which fail the gate), notes (which do not), and what was actually read.

    The counts are what keep a gate that has stopped seeing anything from reporting a
    green zero: a renamed directory or a moved EventBus would otherwise pass silently.
    """
    findings: list[str] = []
    notes: list[str] = []
    counts = {"flags": 0, "signals": 0, "graduated": 0, "parked": 0, "scratch": 0, "private": 0}

    sources = _runtime_sources(root)
    if not sources:
        findings.append(
            f"no first-party script under {'/, '.join(RUNTIME_DIRS)}/ - nothing was judged"
        )
        return findings, notes, counts

    leftovers: list[str] = []
    for directory in SCRATCH_PARTS:
        base = root / directory
        if not base.is_dir():
            continue
        for path in sorted(base.rglob("*")):
            if path.is_file() and SCRATCH_NAME.match(path.name):
                leftovers.append(path.relative_to(root).as_posix())
    for name in leftovers:
        findings.append(
            f"{name}: a scratch script left in the tree - it parses and it lints, so no other "
            "gate sees it; delete it once its answer is recorded"
        )
    counts["scratch"] = len(leftovers)

    flags, problem = _flags(root)
    if problem:
        findings.append(problem)
    for name in sorted(flags):
        literal = '"' + name + '"'
        if any(literal in text for _, text in sources):
            continue
        findings.append(
            f"{FEATURES_PATH}: flag `{name}` is never read by runtime code - "
            "a flag nothing gates is data pretending to be a rollout"
        )
    counts["flags"] = len(flags)

    bus = root / EVENT_BUS_PATH
    if not bus.is_file():
        findings.append(f"{EVENT_BUS_PATH}: missing, so no signal can be judged")
    else:
        declared = SIGNAL_DECLARATION.findall(bus.read_text(encoding="utf-8", errors="replace"))
        counts["signals"] = len(declared)
        if not declared:
            # A file with no `signal` line at all is a parser that stopped seeing the file,
            # not an EventBus with nothing to announce: report it rather than pass with a
            # count nobody reads.
            findings.append(
                f"{EVENT_BUS_PATH}: no `signal` declaration matched - the parser has "
                "stopped seeing this file, so no signal was judged"
            )
        for name in declared:
            emitted = any(("EventBus." + name + ".emit") in text for _, text in sources)
            connected = any(("." + name + ".connect") in text for _, text in sources)
            if emitted or connected:
                continue
            findings.append(
                f"{EVENT_BUS_PATH}: signal `{name}` is declared but nothing emits or "
                "connects it, so it is a promise the tree no longer keeps"
            )

    dead_private, private_count = _dead_private_findings(root, sources)
    findings.extend(dead_private)
    counts["private"] = private_count

    graduated: list[str] = []
    parked: list[str] = []
    for name in sorted(flags):
        entry = flags[name]
        if not isinstance(entry, dict):
            continue
        # SYNC: same rule as FeatureFlags.is_switched_off() - disabled switch or rollout 0.
        if entry.get("enabled") is False or _share(entry) == 0:
            parked.append(name)
            continue
        if entry.get("enabled") is not True or entry.get("canary"):
            continue
        if _share(entry) == 100:
            graduated.append(name)
    counts["graduated"] = len(graduated)
    counts["parked"] = len(parked)
    if graduated:
        notes.append(
            f"{len(graduated)} flag(s) ship to every run with no canary: " + ", ".join(graduated)
        )
        notes.append(
            "  each is launch-ready, so what is left is a decision, not a test:"
            " keep the kill switch or delete the flag"
        )
    if parked:
        notes.append(f"{len(parked)} flag(s) are parked off: " + ", ".join(parked))
        notes.append(
            "  the code still ships behind the switch, so what is left is a decision too:"
            " turn it back on or delete the flag with it"
        )
    return findings, notes, counts


def _tools_lines(root: pathlib.Path) -> int:
    """Non-test lines under `Tools/`, the harness side of the ratio the grade prints."""
    tools = root / "Tools"
    if not tools.is_dir():
        return 0
    total = 0
    for path in sorted(tools.rglob("*")):
        if not path.is_file() or path.suffix not in (".py", ".ps1", ".gd"):
            continue
        if path.name.endswith("_test.py") or EXCLUDED_PARTS.intersection(path.parts):
            continue
        total += len(path.read_text(encoding="utf-8", errors="replace").splitlines())
    return total


def grade(root: pathlib.Path) -> str:
    """The bounded scorecard `--grade` prints: folders by size, oversized and unreached scripts.

    Every section is capped, because the point of a grade is a short list a session can act on:
    an unbounded report costs the context the whole exercise exists to protect.
    """
    scripts: list[tuple[str, str]] = []
    for directory in RUNTIME_DIRS:
        base = root / directory
        if not base.is_dir():
            continue
        for path in sorted(base.rglob("*.gd")):
            if path.is_file():
                scripts.append((path.relative_to(root).as_posix(),
                                path.read_text(encoding="utf-8", errors="replace")))
    if not scripts:
        return f"no first-party script under {'/, '.join(RUNTIME_DIRS)}/ - nothing to grade"

    by_folder: dict[str, list[tuple[str, str]]] = {}
    for name, text in scripts:
        by_folder.setdefault(name.split("/")[0], []).append((name, text))
    folders: list[tuple[int, str]] = []
    for folder, items in by_folder.items():
        total = sum(len(text.splitlines()) for _, text in items)
        heaviest = max(items, key=lambda item: len(item[1].splitlines()))
        folders.append((total, (f"{folder:<11} {len(items):>3} script(s) {total:>6} line(s), "
                                f"largest {heaviest[0]} ({len(heaviest[1].splitlines())})")))
    sections = ["## Size by folder\n" + "\n".join(row for _, row in sorted(folders, reverse=True)[:GRADE_TOP])]
    game_lines = sum(len(text.splitlines()) for _, text in scripts)
    tools_lines = _tools_lines(root)
    ratio = float(tools_lines) / float(max(game_lines, 1))
    sections.append(
        "## Harness vs game\n"
        f"Tools/ non-test lines {tools_lines} vs game {game_lines} ({ratio:.2f}x)"
    )

    sized = sorted(((len(text.splitlines()), name) for name, text in scripts), reverse=True)
    oversize = [f"{lines:>5} line(s)  {name}" for lines, name in sized if lines >= LARGE_SCRIPT_LINES]
    sections.append(f"## Scripts past {LARGE_SCRIPT_LINES} lines\n"
                    + ("\n".join(oversize[:GRADE_TOP]) if oversize
                       else f"none - every script is under {LARGE_SCRIPT_LINES} lines"))

    suite_dir = root / TEST_DIR
    suites = "\n".join(path.read_text(encoding="utf-8", errors="replace")
                       for path in sorted(suite_dir.rglob("*.gd")) if path.is_file()) \
        if suite_dir.is_dir() else ""
    unreached = [name for name, _ in scripts if name.rsplit("/", 1)[-1].removesuffix(".gd") not in suites]
    sections.append(f"## Scripts no {TEST_DIR}/ suite names\n"
                    + ("\n".join(unreached[:GRADE_TOP]) if unreached
                       else "none - every script is named by a suite"))

    weighted = sorted(((len(COMMENT_LINE_COUNT.findall(text)), name) for name, text in scripts),
                      reverse=True)
    sections.append("## Comment lines (single `#`)\n"
                    + "\n".join(f"{count:>4} line(s)  {name}" for count, name in weighted[:GRADE_TOP]))

    clone = _clone_module()
    if clone is not None:
        duplicates = clone.tree_duplicates(root, limit=GRADE_TOP)
        sections.append("## Duplicated functions\n"
                        + ("\n".join(duplicates) if duplicates
                           else "none - no function in the game tree duplicates another at 90% or more"))
    return "\n\n".join(sections)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--root",
        type=pathlib.Path,
        default=pathlib.Path(__file__).resolve().parent.parent,
        help="Repository root (defaults to the parent of Tools/).",
    )
    parser.add_argument(
        "--grade",
        action="store_true",
        help="Print the bounded health scorecard instead of judging drift (never fails).",
    )
    args = parser.parse_args()
    root = args.root.resolve()
    if args.grade:
        print(grade(root))
        return 0
    findings, notes, counts = check(root)
    if findings:
        print("\n".join(findings))
        print(
            f"\nEntropy audit failed: {len(findings)} finding(s). Fix the drift at its "
            "source - no gate can see a flag that gates nothing.\n"
            "  FIX: a dead flag is deleted from `Data/json/features.json` (or read by the "
            "script that should gate on it); an orphan signal is deleted from "
            "`Managers/EventBus.gd` (or emitted and connected where it was promised); a dead "
            "private function is deleted or called; a scratch script is deleted once its "
            "answer is recorded."
        )
        return 1
    print(
        f"Entropy audit passed ({counts['flags']} flag(s) read, "
        f"{counts['signals']} EventBus signal(s) in use, "
        f"{counts['private']} private function(s) referenced, "
        f"{counts['graduated']} graduation candidate(s), "
        f"{counts['parked']} parked, {counts['scratch']} scratch script(s))."
    )
    for note in notes:
        print(note)
    return 0


if __name__ == "__main__":
    sys.exit(main())

