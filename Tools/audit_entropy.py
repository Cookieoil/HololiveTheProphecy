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

A third shape is reported but does not fail: a flag that ships to every run, enabled,
with no `canary`. That is not drift, it is a decision that has not been made - the kill
switch is all that is left of it - so the audit names the list and lets the review pick
keep-or-delete. Only a finding the repository can call wrong fails the run.

Deliberately not checked here: a stale `Tools/slop_baseline.json` entry, which
`Tools/line_godot_slop.py --strict` already fails on, and anything the navigation index
already proves. A second copy of a gate is a cache that goes stale.

Exit codes: 0 no drift, 1 at least one finding.
"""

from __future__ import annotations

import argparse
import json
import pathlib
import re
import sys

# The shipped game: `Tools/` and `GDTest/` may name a flag (a replay tool, a test fixture)
# without the run gating on it, which is exactly the case this audit is looking for.
RUNTIME_DIRS = ("Core", "Managers", "Scenes", "Skills")

FEATURES_PATH = "Data/json/features.json"
EVENT_BUS_PATH = "Managers/EventBus.gd"

SIGNAL_DECLARATION = re.compile(r"^signal[ \t]+([A-Za-z_][A-Za-z0-9_]*)", re.MULTILINE)

# A `#` line is prose, not a use: a flag named only in a doc comment gates nothing, and a
# `.connect(` quoted in a comment listens to nothing. Stripping the lines before the search
# is what keeps the audit from being satisfied by a mention.
COMMENT_LINE = re.compile(r"^[ \t]*#.*$", re.MULTILINE)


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


def check(root: pathlib.Path) -> tuple[list[str], list[str], dict[str, int]]:
    """Findings (which fail the gate), notes (which do not), and what was actually read.

    The counts are what keep a gate that has stopped seeing anything from reporting a
    green zero: a renamed directory or a moved EventBus would otherwise pass silently.
    """
    findings: list[str] = []
    notes: list[str] = []
    counts = {"flags": 0, "signals": 0, "graduated": 0}

    sources = _runtime_sources(root)
    if not sources:
        findings.append(
            f"no first-party script under {'/, '.join(RUNTIME_DIRS)}/ - nothing was judged"
        )
        return findings, notes, counts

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

    graduated: list[str] = []
    for name in sorted(flags):
        entry = flags[name]
        if not isinstance(entry, dict):
            continue
        if entry.get("enabled") is not True or entry.get("canary"):
            continue
        if _share(entry) == 100:
            graduated.append(name)
    counts["graduated"] = len(graduated)
    if graduated:
        notes.append(
            f"{len(graduated)} flag(s) ship to every run with no canary: " + ", ".join(graduated)
        )
        notes.append(
            "  each is launch-ready, so what is left is a decision, not a test:"
            " keep the kill switch or delete the flag"
        )
    return findings, notes, counts


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--root",
        type=pathlib.Path,
        default=pathlib.Path(__file__).resolve().parent.parent,
        help="Repository root (defaults to the parent of Tools/).",
    )
    args = parser.parse_args()
    root = args.root.resolve()
    findings, notes, counts = check(root)
    if findings:
        print("\n".join(findings))
        print(
            f"\nEntropy audit failed: {len(findings)} finding(s). Fix the drift at its "
            "source - no gate can see a flag that gates nothing.\n"
            "  FIX: a dead flag is deleted from `Data/json/features.json` (or read by the "
            "script that should gate on it); an orphan signal is deleted from "
            "`Managers/EventBus.gd` (or emitted and connected where it was promised)."
        )
        return 1
    print(
        f"Entropy audit passed ({counts['flags']} flag(s) read, "
        f"{counts['signals']} EventBus signal(s) in use, "
        f"{counts['graduated']} graduation candidate(s))."
    )
    for note in notes:
        print(note)
    return 0


if __name__ == "__main__":
    sys.exit(main())

