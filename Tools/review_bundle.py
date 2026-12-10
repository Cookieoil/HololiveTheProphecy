#!/usr/bin/env python3
"""One bounded bundle for reviewing an uncommitted change: the diff, its suites, the open boxes.

    python Tools/review_bundle.py
    python Tools/review_bundle.py --staged
    python Tools/review_bundle.py --paths Core/Card.gd Scenes/HUD/SettingsPopup.tscn
    python Tools/review_bundle.py --limit 10

Why this exists: an honest review of a change needs five facts that live in five places - what the
session was for (`reports/session_intent.txt`), what moved (`Tools/diff_summary.py`), which gdUnit4
suites can see it (`Tools/affected_tests.py`), what `PLAN.md`/`HANDOFF.md` still lists as unchecked,
and which gate is red (`reports/last_gate_summary.txt`). Gathering them one call at a time is five
round trips, and the one that gets skipped is the checklist - which is why a change that passes every
gate can still be the wrong change. Printing them together is what makes the review run against the
spec instead of against the edits: the reviewer reads a file list beside the acceptance criteria in
one breath, and the goal at the top is what turns "does this look right" into "does this serve what
the session set out to do, or is it scope nobody agreed to".

The blast-radius tier and the measured fan-in (`Tools/review_diff.gd`) are deliberately not here:
that needs the engine. This bundle is the engine-free half, cheap enough to run every turn, and the
tier is one command away when the diff is trunk.

Exit codes: 0 the bundle printed (a clean tree included), 2 git cannot answer for this root.
"""

from __future__ import annotations

import argparse
import pathlib
import re
import sys
import types

TOOLS_DIR = pathlib.Path(__file__).resolve().parent
GATE_LEDGER = pathlib.Path("reports") / "last_gate_summary.txt"
# The one-line goal `Tools/session_context.ps1 -Intent` records: the top of the spec this bundle
# judges the diff against, and the field a session forgets first.
INTENT_FILE = pathlib.Path("reports") / "session_intent.txt"
CHECKLIST_FILES = ("PLAN.md", "HANDOFF.md")
# The bundle is a screen, not the diff: past these caps the count carries the rest, because a change
# wide enough to overflow one is the change a reviewer should ask about by name.
DEFAULT_LIMIT = 20
CHECKLIST_LIMIT = 6
FAIL_LIMIT = 3
BOX = re.compile(r"^\s*-\s*\[\s*\]\s*(?P<text>.+)$")
CHECK_LINE = re.compile(r"^\s+[-*]?\s*Check:\s*(?P<command>.+)$")
FENCE = re.compile(r"^\s*(```|~~~)")


def helpers() -> tuple[types.ModuleType, types.ModuleType]:
    """The two tools this bundle reuses, imported where `sys.path` already carries `Tools/`."""
    if str(TOOLS_DIR) not in sys.path:
        sys.path.insert(0, str(TOOLS_DIR))
    import affected_tests
    import diff_summary

    return affected_tests, diff_summary


def session_intent(root: pathlib.Path) -> str:
    """The one-line goal the session recorded, or "" when none was ever set.

    Read from `reports/session_intent.txt` (the file `-Intent` rewrites, so a second goal replaces the
    first) rather than from the note: it is tool-owned, and a reviewer who reads a goal instead of a
    paraphrase cannot be talked into calling scope creep "the intent".
    """
    path = root / INTENT_FILE
    if not path.is_file():
        return ""
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        text = line.strip()
        if text:
            return text
    return ""


def open_boxes(root: pathlib.Path) -> list[str]:
    """Every unchecked `- [ ]` line in `PLAN.md` and `HANDOFF.md`, with the Check that closes it.

    A fenced block is a snippet to copy, so a box inside one is an example rather than a task. The
    `Check:` line indented under a box travels with it: a criterion without the command that proves
    it is the one a reviewer ticks by feel, which is the failure the checklist exists to prevent.
    """
    found: list[str] = []
    for name in CHECKLIST_FILES:
        path = root / name
        if not path.is_file():
            continue
        lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
        in_fence = False
        for index, line in enumerate(lines):
            if FENCE.match(line):
                in_fence = not in_fence
                continue
            if in_fence:
                continue
            box = BOX.match(line)
            if box is None:
                continue
            text = box.group("text").strip()
            for following in lines[index + 1 :]:
                if not following.strip():
                    continue
                check = CHECK_LINE.match(following)
                if check is not None:
                    text = f"{text} (Check: {check.group('command').strip()})"
                break
            found.append(text)
    return found


def failing_gates(root: pathlib.Path) -> list[str] | None:
    """The FAIL lines of the last sweep, or None when no sweep has been recorded.

    A SKIP is a tool this machine lacks, not a red gate, so it is not carried: a heading that mixes
    the two teaches a reviewer to distrust the heading.
    """
    path = root / GATE_LEDGER
    if not path.is_file():
        return None
    failing: list[str] = []
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        if line.startswith("#") or not line.strip():
            continue
        fields = line.split("\t")
        if len(fields) < 2 or fields[0] != "FAIL":
            continue
        detail = fields[2].strip() if len(fields) > 2 else ""
        failing.append(fields[1] if not detail else f"{fields[1]} - {detail}")
    return failing


def diff_lines(diff_summary: types.ModuleType, payload: dict[str, object], limit: int) -> list[str]:
    """The change in one line per file, labelled with the declarations the diff falls inside."""
    files = list(payload["files"])  # type: ignore[arg-type]
    if not files:
        return ["the working tree is clean - nothing to review"]
    header = (
        f"{len(files)} file(s), +{payload['added']} -{payload['removed']} "
        f"({payload['staged']} staged, {payload['untracked']} untracked)"
    )
    lines = [header]
    for entry in files[:limit]:
        symbols = list(entry["symbols"])  # type: ignore[arg-type]
        shown = ", ".join(symbols[: diff_summary.SYMBOL_LIMIT])
        tail = f"  {shown}" if shown else ""
        lines.append(
            f"  {str(entry['status']):<6} {entry['path']}  +{entry['added']} -{entry['removed']}{tail}"
        )
    if len(files) > limit:
        lines.append(f"  ... {len(files) - limit} more file(s); --limit raises this cap")
    return lines


def suite_lines(
    affected_tests: types.ModuleType, root: pathlib.Path, staged: bool, paths: list[str] | None
) -> list[str] | None:
    """The suites the change reaches, `ALL` when it reaches every one, or None without a diff."""
    suites = affected_tests.load_suites(root)
    if paths:
        changed = list(paths)
    else:
        listed = affected_tests.changed_paths(root, staged=staged)
        if listed is None:
            return None
        changed = listed
    if not suites:
        return ["no GDTest/ suites in this checkout - the full sweep is the answer"]
    wanted, run_all = affected_tests.resolve(root, changed, suites)
    if run_all:
        return ["ALL - the change reaches every suite (pwsh -File Tools/run_test.ps1 -All)"]
    if not wanted:
        return ["none - no suite reaches this diff (pwsh -File Tools/quick_check.ps1 is that loop)"]
    return sorted(wanted)


def section(title: str, lines: list[str], cap: int = 0) -> list[str]:
    """One `##` block of the bundle, capped so no section can become the report it summarises."""
    shown = lines[:cap] if cap else lines
    if cap and len(lines) > cap:
        shown = shown + [f"  ... {len(lines) - cap} more"]
    return ["", f"## {title}", *shown]


def build(root: pathlib.Path, staged: bool, paths: list[str] | None, limit: int) -> list[str] | None:
    """The whole bundle, or None when git cannot answer for this root."""
    affected_tests, diff_summary = helpers()
    if not diff_summary.is_repository(root):
        return None
    payload = diff_summary.describe(root, staged)
    if "error" in payload:
        return None
    suites = suite_lines(affected_tests, root, staged, paths)
    if suites is None:
        return None

    code, branch = diff_summary.run_git(root, ["rev-parse", "--abbrev-ref", "HEAD"])
    _, short = diff_summary.run_git(root, ["rev-parse", "--short", "HEAD"])
    place = branch.strip() if code == 0 and branch.strip() else "(no branch yet)"
    if short.strip():
        place = f"{place} @ {short.strip()}"

    files = list(payload["files"])  # type: ignore[arg-type]
    intent = session_intent(root)
    lines = [f"review_bundle: {place} - {len(files)} changed file(s)"]
    if paths:
        # `--paths` answers "which suites does this list reach", not "show me this list": the diff
        # below is still the tree, and saying so keeps a reviewer from reading it as that answer.
        lines.append(
            f"judged: {len(paths)} path(s) by name - the Diff below is the working tree, not this list"
        )
    lines += section("Session intent (reports/session_intent.txt)", [intent] if intent else [
        "none recorded - the review has no goal to judge scope against",
        "record one: pwsh -File Tools/session_context.ps1 -Intent \"<goal> - <what done looks like>\"",
    ])
    lines += section("Diff (declarations the change falls inside)", diff_lines(diff_summary, payload, limit))
    lines += section("Suites this change reaches", suites)
    boxes = open_boxes(root)
    if not boxes:
        lines += section(
            "Open checklist (PLAN.md / HANDOFF.md)",
            ["no unchecked box - re-run each Check before calling the spec met"],
        )
    else:
        lines += section(
            "Open checklist (PLAN.md / HANDOFF.md)", [f"- [ ] {box}" for box in boxes], CHECKLIST_LIMIT
        )
    failing = failing_gates(root)
    if failing is None:
        lines += section(
            "Gates (last sweep)",
            ["no sweep recorded - run `pwsh -File Tools/preflight.ps1 -Summary` before trusting this"],
        )
    elif not failing:
        lines += section("Gates (last sweep)", ["all green - the verdicts are in reports/last_gate_summary.txt"])
    else:
        lines += section("Gates (last sweep)", [f"FAIL {entry}" for entry in failing], FAIL_LIMIT)
    lines += section(
        "Review it as a spec",
        [
            "Read the Diff against the Session intent above: does every file serve that goal, or is",
            "some of it scope the session never agreed to? Then the open boxes: does every box have",
            "code behind it, and every file a box? Name the tier before trusting a leaf skim (`godot",
            "--headless --path . --script res://Tools/review_diff.gd`), and state the least-sure risk",
            "in the pull request. The full diff stays one `git diff` away; this bundle is the map, not",
            "the territory.",
        ],
    )
    return lines


def main(argv: list[str]) -> int:
    for stream in (sys.stdout, sys.stderr):
        reconfigure = getattr(stream, "reconfigure", None)
        if reconfigure is not None:
            reconfigure(encoding="utf-8", errors="replace")

    parser = argparse.ArgumentParser(
        description="Print the diff, its suites, the open checklist and the red gates as one bundle.",
    )
    parser.add_argument("--root", default="", help="repository root (default: this file's parent)")
    parser.add_argument("--staged", action="store_true", help="review the index instead of the work tree")
    parser.add_argument(
        "--paths",
        nargs="*",
        default=None,
        help="answer the suite lookup for these paths instead of the diff (the Diff stays the tree)",
    )
    parser.add_argument(
        "--limit", type=int, default=DEFAULT_LIMIT, help=f"files printed (default {DEFAULT_LIMIT})"
    )
    arguments = parser.parse_args(argv)

    root = (
        pathlib.Path(arguments.root).resolve()
        if arguments.root
        else pathlib.Path(__file__).resolve().parent.parent
    )
    lines = build(root, arguments.staged, arguments.paths, max(arguments.limit, 1))
    if lines is None:
        print("review_bundle.py: git does not answer for this root (it is not a repository).", file=sys.stderr)
        return 2
    for line in lines:
        print(line)
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))


