#!/usr/bin/env python3
"""Regression suite for Tools/session_lessons.py - the record a rewritten handoff cannot keep.

    python Tools/session_lessons_test.py

Why this exists: the tool's whole reason for being is that `HANDOFF.md` is *overwritten*, so the
only thing standing between a session's lessons and oblivion is this copy. Two properties carry
that job and both are silent when they break: idempotency (a store that grows a duplicate on
every run turns "this keeps happening" into noise, and the count stops meaning anything) and
recurrence (an approach counted once when it failed twice is a rule that never gets built). Each
case below is one of those, plus the parse failures that would let a template's placeholder or a
fenced example masquerade as a lesson.

Every case runs the script the way a session does - a subprocess against a scratch root this
suite writes itself - rather than importing the module, which would pin a copy instead of the
tool.
"""

from __future__ import annotations

import json
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

SCRIPT = Path(__file__).with_name("session_lessons.py")
WORK = Path(tempfile.mkdtemp(prefix="session-lessons-test-"))
results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def run(root: Path, *arguments: str) -> tuple[int, str]:
    completed = subprocess.run(
        [sys.executable, str(SCRIPT), "--root", str(root), *arguments],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=False,
    )
    return completed.returncode, (completed.stdout + completed.stderr).strip()


NOTE = """# Handoff
- Branch / commit: main @ abc1234
- Goal: finish the thing

## Verified (ran and passed)
- `python Tools/doc_links.py` - every path resolves

## Dead ends (do not retry)
- guessing the ledger format - it is tab separated
- reading the map page as Docs/map/<path>.md - the generator names it after the stem
- guessing the ledger format - the columns are result, gate, first failing line

## Decisions (made in this session)
- a tool, not a hook - the extension runs no hooks

## Open questions / assumptions
- whether the runner is case-sensitive

```
## Dead ends
- an example inside a fence - never a lesson
```

## Dead ends
- <approach tried> - <why it failed>
"""

root = WORK / "repo"
root.mkdir(parents=True, exist_ok=True)
(root / "HANDOFF.md").write_text(NOTE, encoding="utf-8")
store = root / "reports" / "session_lessons.jsonl"

# ------------------------------------------------------------------------------- the archive
code, out = run(root, "--archive", "--branch", "test/branch")
check("--archive copies the note's lessons and says how many", code == 0 and "archived 4 lesson(s)" in out, out)
rows = [json.loads(line) for line in store.read_text(encoding="utf-8").splitlines() if line.strip()]
check("...four rows: three dead ends and one decision", len(rows) == 4, str(len(rows)))
check("...a fenced example is not a lesson", not any("inside a fence" in str(row.get("text")) for row in rows), str(rows))
check("...a placeholder seed is not a lesson",
      not any(str(row.get("text", "")).startswith("<") for row in rows), str(rows))
check("...every row carries the branch it was recorded on",
      all(row.get("branch") == "test/branch" for row in rows), str(rows))

code, out = run(root, "--archive")
check("--archive again adds nothing and says so, so a session may run it twice",
      code == 0 and "archived 0 lesson(s)" in out and "4 already recorded" in out, out)
check("...and the store did not grow", len(store.read_text(encoding="utf-8").splitlines()) == 4, out)

# -------------------------------------------------------------------------------- the report
code, out = run(root, "--report")
check("--report marks the approach that was ruled out twice",
      "! 2x  guessing the ledger format" in out, out)
check("...and counts it as the one recurring approach", "1 recurring" in out, out)
check("...while a single occurrence stays unmarked", " 1x  a tool, not a hook" in out, out)

# The report is useful before anything is archived: the live note is read as well as the store.
fresh = WORK / "fresh"
fresh.mkdir(parents=True, exist_ok=True)
(fresh / "HANDOFF.md").write_text(
    "# Handoff\n\n## Dead ends\n- re-running the sweep - it was the same tree\n", encoding="utf-8"
)
code, out = run(fresh, "--report")
check("a note that was never archived still reports", code == 0 and "1 lesson(s)" in out, out)
check("...and says a repeat is a rule to build rather than a sentence",
      "no approach has failed twice" in out, out)

# Two spellings of one approach are one recurring mistake: the bucket is keyed on the lowercased
# text, because a session that writes `Using X` on Tuesday and `using X` on Thursday is retrying
# the same thing and the count is what says so.
casing = WORK / "casing"
casing.mkdir(parents=True, exist_ok=True)
(casing / "HANDOFF.md").write_text(
    "# Handoff\n\n## Dead ends\n"
    "- Using a pager for the diff - the stream desynchronised\n"
    "- using a pager for the diff - it waited for a keypress\n",
    encoding="utf-8",
)
code, out = run(casing, "--report")
check("one approach written in two casings counts as one recurring mistake",
      "! 2x" in out and "1 distinct approach(es), 1 recurring" in out, out)

# ------------------------------------------------------------- a note written with CRLF line ends
# An editor on Windows writes CRLF, and a parse that keeps the carry return on a bullet's tail
# makes two identical lessons hash differently - the duplicate the store exists to not have.
crlf = WORK / "crlf"
crlf.mkdir(parents=True, exist_ok=True)
(crlf / "HANDOFF.md").write_bytes(NOTE.replace("\n", "\r\n").encode("utf-8"))
code, out = run(crlf, "--archive")
check("a CRLF note archives the same four lessons", "archived 4 lesson(s)" in out, out)
code, out = run(crlf, "--archive")
check("...and is still idempotent on a second run", "archived 0 lesson(s)" in out, out)
crlf_rows = [json.loads(line) for line in (crlf / "reports" / "session_lessons.jsonl").read_text(encoding="utf-8").splitlines() if line.strip()]
# A scratch root has no repository of its own, so with no --branch the answer is whatever the
# enclosing repository says - or `--` where there is none at all; either way it must be an answer,
# not a crash and not an empty string.
check("...and with no --branch the archive records a branch rather than an empty field",
      bool(crlf_rows) and all(str(row.get("branch", "")).strip() for row in crlf_rows), str(crlf_rows))

# ------------------------------------------------------------------------------- the json shape
code, out = run(root, "--report", "--json")
parsed = json.loads(out) if out.startswith("{") else {}
sections = parsed.get("sections") if isinstance(parsed, dict) else None
check("--json carries both sections with their groups",
      isinstance(sections, dict) and set(sections) == {"dead_ends", "decisions"}, out)
groups = sections.get("dead_ends") if isinstance(sections, dict) else None
check("...the recurring approach first, with its count as a number",
      isinstance(groups, list) and bool(groups) and groups[0].get("count") == 2, str(groups))

# -------------------------------------------------------------------- the honest empty answers
empty = WORK / "empty"
empty.mkdir(parents=True, exist_ok=True)
code, out = run(empty, "--report")
check("a repository with no note and no store says nothing is recorded, not that all is well",
      code == 0 and "nothing recorded yet" in out, out)
code, out = run(empty, "--archive")
check("--archive with no note says there is nothing to archive and stays green",
      code == 0 and "nothing to archive" in out, out)
code, out = run(empty)
check("no mode selected is a usage error rather than a silent no-op", code == 1, out)

# --------------------------------------------------------------------- summary
failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
