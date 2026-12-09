#!/usr/bin/env python3
"""Which gate costs the most, and which one keeps failing - read back from the sweep history.

    python Tools/gate_stats.py
    python Tools/gate_stats.py --limit 5
    python Tools/gate_stats.py --history reports/gate_history.jsonl

Why this exists: `reports/last_gate_summary.txt` is overwritten by every sweep, so it answers
"is the tree green now" and nothing else. A `retro` asks a different question - which gate fails
most often, which one the inner loop waits on, whether the sweep is getting slower - and that
needs history rather than a snapshot. `Tools/preflight.ps1` appends one JSON line per sweep to
`reports/gate_history.jsonl` (the mode, the commit, and every gate's status plus its measured
duration); this reads it back as two rankings: the least reliable gates and the slowest ones.

The same shape as the rest of Tools/: standard library only, read-only, and honest when there
is nothing to report - a missing history file is exit 1 with a line saying how to create one,
never a table of zeros that looks like a clean record.

Exit codes: 0 a report was printed, 1 no sweep history to read.
"""

from __future__ import annotations

import argparse
import json
import pathlib
import sys

HISTORY_RELATIVE = pathlib.Path("reports") / "gate_history.jsonl"
STATUSES = ("PASS", "FAIL", "SKIP")
# A gate name is printed in full: a truncated name is ambiguous, and the reader's next move is
# a `rg` after the one that was cut. The column only stops growing at a name that is not a tool.
NAME_WIDTH_LIMIT = 34
NAME_MIN_WIDTH = 12


def read_sweeps(path: pathlib.Path) -> tuple[list[dict], int]:
    """Every readable sweep record, plus the number of lines that could not be parsed."""
    sweeps: list[dict] = []
    unreadable = 0
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        text = line.strip()
        if not text:
            continue
        try:
            record = json.loads(text)
        except json.JSONDecodeError:
            # A sweep killed mid-write leaves a partial line; that is a fact about the run, not
            # a reason to lose the whole history, so it is counted and skipped.
            unreadable += 1
            continue
        if not isinstance(record, dict) or not isinstance(record.get("gates"), list):
            unreadable += 1
            continue
        sweeps.append(record)
    return sweeps, unreadable


def gate_rows(sweeps: list[dict]) -> dict[str, dict[str, int]]:
    """One row per gate: how many sweeps ran it, each verdict count, and the measured time."""
    rows: dict[str, dict[str, int]] = {}
    for sweep in sweeps:
        for gate in sweep.get("gates", []):
            if not isinstance(gate, dict):
                continue
            name = str(gate.get("name", "")).strip()
            if not name:
                continue
            row = rows.setdefault(
                name, {"runs": 0, "PASS": 0, "FAIL": 0, "SKIP": 0, "ms": 0, "timed": 0}
            )
            status = str(gate.get("status", "")).upper()
            row["runs"] += 1
            if status in STATUSES:
                row[status] += 1
            milliseconds = gate.get("ms")
            if isinstance(milliseconds, (int, float)) and milliseconds > 0:
                row["ms"] += int(milliseconds)
                row["timed"] += 1
    return rows


def average_seconds(row: dict[str, int]) -> float:
    """Mean duration over the sweeps that measured one (a skipped gate measured nothing)."""
    if row["timed"] == 0:
        return 0.0
    return row["ms"] / row["timed"] / 1000.0


def failure_rate(row: dict[str, int]) -> float:
    """Failures as a share of the sweeps that gave a verdict, so a skip is not a pass."""
    judged = row["PASS"] + row["FAIL"]
    if judged == 0:
        return 0.0
    return row["FAIL"] / judged


def name_width(rows: dict[str, dict[str, int]]) -> int:
    """One column width for every row, so the numbers line up under their headings."""
    longest = max([len(name) for name in rows] + [len("gate"), NAME_MIN_WIDTH])
    return min(longest, NAME_WIDTH_LIMIT)


def fit(name: str, width: int) -> str:
    """Pad a name to the shared column, trimming one that would otherwise push the row out."""
    return name[:width].ljust(width)


def print_table(rows: dict[str, dict[str, int]]) -> None:
    width = name_width(rows)
    print(f"{fit('gate', width)}  runs  pass  fail  skip  fail%   avg")
    print("-" * (width + 34))
    for name in sorted(rows):
        row = rows[name]
        print(
            f"{fit(name, width)}  {row['runs']:>4}  {row['PASS']:>4}  {row['FAIL']:>4}  "
            f"{row['SKIP']:>4}  {failure_rate(row) * 100:>5.1f}%  {average_seconds(row):>5.1f}s"
        )


def print_rankings(rows: dict[str, dict[str, int]], limit: int) -> None:
    failing = [(name, row) for name, row in rows.items() if row["FAIL"] > 0]
    failing.sort(key=lambda entry: (failure_rate(entry[1]), entry[1]["FAIL"]), reverse=True)
    print("")
    print(f"Least reliable ({limit} shown, most failures first):")
    if not failing:
        print("  no gate failed in the recorded sweeps")
    for name, row in failing[:limit]:
        print(
            f"  {name} - {row['FAIL']}/{row['PASS'] + row['FAIL']} judged failed "
            f"({failure_rate(row) * 100:.0f}%), avg {average_seconds(row):.1f}s"
        )

    timed = [(name, row) for name, row in rows.items() if row["timed"] > 0]
    timed.sort(key=lambda entry: average_seconds(entry[1]), reverse=True)
    print("")
    print(f"Slowest ({limit} shown, average seconds):")
    if not timed:
        print("  no sweep recorded a duration")
    for name, row in timed[:limit]:
        print(f"  {name} - {average_seconds(row):.1f}s over {row['timed']} run(s)")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--root",
        type=pathlib.Path,
        default=pathlib.Path(__file__).resolve().parent.parent,
        help="Repository root (defaults to the parent of Tools/).",
    )
    parser.add_argument(
        "--history",
        type=pathlib.Path,
        default=None,
        help=f"Sweep history to read (defaults to <root>/{HISTORY_RELATIVE.as_posix()}).",
    )
    parser.add_argument(
        "--limit",
        type=int,
        default=5,
        help="Rows printed per ranking (default 5).",
    )
    args = parser.parse_args()

    history = args.history if args.history is not None else args.root.resolve() / HISTORY_RELATIVE
    if not history.is_file():
        print(f"gate_stats.py: no sweep history at {history.as_posix()}.")
        print("  It is written by `pwsh -File Tools/preflight.ps1`, one line per sweep.")
        return 1

    sweeps, unreadable = read_sweeps(history)
    if not sweeps:
        print(f"gate_stats.py: {history.as_posix()} holds no readable sweep record.")
        print("  Run a sweep (`pwsh -File Tools/preflight.ps1 -Summary`) and read it again.")
        return 1

    when = [str(sweep.get("when", "")) for sweep in sweeps if sweep.get("when")]
    span = f"{when[0]} .. {when[-1]}" if when else "no timestamps recorded"
    print(f"gate_stats.py - {len(sweeps)} sweep(s), {span}")
    if unreadable:
        print(f"  {unreadable} unreadable line(s) skipped (a killed sweep leaves a partial line)")

    rows = gate_rows(sweeps)
    if not rows:
        print("gate_stats.py: every sweep record was empty, so there is nothing to rank.")
        return 1
    print("")
    print_table(rows)
    print_rankings(rows, max(args.limit, 1))
    return 0


if __name__ == "__main__":
    sys.exit(main())
