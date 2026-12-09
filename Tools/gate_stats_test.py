#!/usr/bin/env python3
"""Regression suite for Tools/gate_stats.py - the sweep history read back as a ranking.

    python Tools/gate_stats_test.py

Why this exists: the report is what a `retro` uses to decide where to spend its next hour, so
three of its answers have to be right rather than merely printed - a skip is not a pass (a gate
that never ran cannot dilute a failure rate), a killed sweep's partial line must not lose the
rest of the history, and the slowest gate is the one measured rather than the one listed first.
A wrong number here sends the fix to the wrong gate.

Each case runs the script the way a caller does - a subprocess reading stdout - against a
history file this suite writes itself, rather than importing the module, which would pin a copy
instead of the tool.
"""

from __future__ import annotations

import json
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

SCRIPT = Path(__file__).with_name("gate_stats.py")

results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def tail(text: str, limit: int = 600) -> str:
    return text[-limit:]


def sweep(when: str, gates: list[tuple[str, str, int]]) -> str:
    """One history line in the shape Tools/preflight.ps1 writes."""
    record = {
        "when": when,
        "mode": "full",
        "head": "abc1234",
        "gates": [{"name": name, "status": status, "ms": ms} for name, status, ms in gates],
    }
    return json.dumps(record)


def run(*arguments: str) -> tuple[int, str]:
    completed = subprocess.run(
        [sys.executable, str(SCRIPT), *arguments],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=False,
    )
    return completed.returncode, (completed.stdout + completed.stderr).replace("\r\n", "\n")


WORK = Path(tempfile.mkdtemp(prefix="gate-stats-test-"))


def write(name: str, lines: list[str]) -> Path:
    path = WORK / name
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")
    return path


# --------------------------------------------------------------- no history at all
code, out = run("--history", str(WORK / "absent.jsonl"))
check("a missing history is an honest failure, not an empty table",
      code == 1 and "no sweep history" in out, tail(out))
check("...naming the sweep that writes it", "preflight.ps1" in out, tail(out))

# --------------------------------------------------------------- the two rankings
counts = write("counts.jsonl", [
    sweep("2026-12-01T10:00:00", [
        ("Compile all scripts", "PASS", 9000),
        ("Anti-slop lint", "FAIL", 900),
        ("Unit tests (gdUnit4)", "PASS", 21000),
    ]),
    sweep("2026-12-02T10:00:00", [
        ("Compile all scripts", "PASS", 11000),
        ("Anti-slop lint", "PASS", 1000),
        ("Unit tests (gdUnit4)", "FAIL", 23000),
    ]),
])
code, out = run("--history", str(counts))
check("two sweeps are reported as two", "2 sweep(s)" in out, tail(out))
check("...the table names every gate it read", "Anti-slop lint" in out, tail(out))
check("...and one failure in two judged runs is 50%", "50.0%" in out, tail(out))
check("...the default limit is five rows per ranking", "Least reliable (5 shown" in out, tail(out))

code, limited = run("--history", str(counts), "--limit", "1")
check("--limit caps the ranking", "Least reliable (1 shown" in limited, tail(limited))
check("...and still prints the whole table, which is the evidence",
      "Unit tests (gdUnit4)" in limited, tail(limited))

# The slowest gate is the one with the larger average, not the one listed first: the ranking is
# what tells a `retro` where the wall-clock time goes.
code, out = run("--history", str(counts))
slow_section = out.split("Slowest", 1)[-1]
check("the slowest ranking names the 22s average first",
      slow_section.find("Unit tests (gdUnit4)") < slow_section.find("Compile all scripts"),
      tail(out))

# --------------------------------------------------------------- a skip is not a pass
skipped = write("skipped.jsonl", [
    sweep("2026-12-01T10:00:00", [("Migration parity", "SKIP", 0)]),
])
code, out = run("--history", str(skipped))
check("a gate that only ever skipped is not reported as failing",
      "no gate failed in the recorded sweeps" in out, tail(out))
check("...because a skip gave no verdict to judge", "0.0%" in out, tail(out))

# --------------------------------------------------------------- a killed sweep
# A sweep killed mid-write leaves a partial last line. Losing the whole history to one truncated
# line would hide the very failures the report exists to rank.
torn = write("torn.jsonl", [
    sweep("2026-12-01T10:00:00", [("Anti-slop lint", "FAIL", 800)]),
    '{"when": "2026-12-02T10:00:00", "gates": [{"name": "Anti-slop',
])
code, out = run("--history", str(torn))
check("a truncated line is counted rather than fatal",
      "1 unreadable line(s) skipped" in out, tail(out))
check("...and the readable sweep is still ranked", "Anti-slop lint" in out, tail(out))
check("...so the run exits 0", code == 0, str(code))

# --------------------------------------------------------------- every record empty
empty = write("empty.jsonl", [json.dumps({"when": "2026-12-01T10:00:00", "gates": []})])
code, out = run("--history", str(empty))
check("an all-empty history refuses to print a green-looking table",
      code == 1 and "nothing to rank" in out, tail(out))

# --------------------------------------------------------------------- summary
failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
