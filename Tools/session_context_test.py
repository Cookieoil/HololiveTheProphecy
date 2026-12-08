#!/usr/bin/env python3
"""Regression suite for Tools/session_context.ps1 - the session-boot ledger itself.

    python Tools/session_context_test.py

Why this exists: the checklist section is the one part of the ledger a compaction must not
be allowed to fake. A summary that promotes an unchecked `- [ ]` line to done is exactly
the failure the section was added to prevent, so the parser is pinned here against
handoffs this suite writes itself: no handoff, no checklist, a partial one, a finished
one, and a fenced code block whose example boxes must never count.

Each case runs the script the way a session does - `pwsh -File` inside a scratch git
repository, reading stdout - rather than re-implementing the parse in Python, which would
pin a copy instead of the tool. Where `pwsh` is genuinely absent the suite says so and
exits 0: a skip on a machine that cannot run the script is honest, and silence is not.
"""

from __future__ import annotations

import os
import shutil
import subprocess
import tempfile
from pathlib import Path

SCRIPT = Path(__file__).with_name("session_context.ps1")
PROGRESS_MARKER = "=== Task progress (checklist in HANDOFF.md) ==="
HANDOFF_MARKER = "=== Handoff (HANDOFF.md) ==="

results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def tail(text: str, limit: int = 400) -> str:
    return text[-limit:]


def find_pwsh() -> str:
    for name in ("pwsh", "powershell"):
        found = shutil.which(name)
        if found:
            return found
    return ""


def progress_block(output: str) -> str:
    """Only the progress section, so the echoed note cannot satisfy a check about it."""
    start = output.find(PROGRESS_MARKER)
    if start < 0:
        return ""
    end = output.find(HANDOFF_MARKER, start)
    return output[start:end if end >= 0 else len(output)]


def git(root: Path, *args: str) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        ["git", "-C", str(root), *args],
        capture_output=True,
        text=True,
        check=False,
    )


def repo(name: str, handoff: str = "") -> Path:
    """A scratch git repository with one commit and, when given, a HANDOFF.md."""
    root = WORK / name
    if root.exists():
        shutil.rmtree(root)
    root.mkdir(parents=True)
    if handoff:
        (root / "HANDOFF.md").write_text(handoff, encoding="utf-8")
    git(root, "init", "-q")
    git(
        root,
        "-c",
        "user.name=session context test",
        "-c",
        "user.email=test@example.com",
        "commit",
        "--allow-empty",
        "-q",
        "-m",
        "scratch",
    )
    return root


def run(root: Path, ceiling: str = "") -> tuple[int, str]:
    environment = dict(os.environ)
    if ceiling:
        # Left to itself git walks up out of the scratch directory and can find a
        # repository above it - a dotfiles repo in the user's home, say - which would turn
        # the "outside a repository" case into a report about somebody else's tree.
        environment["GIT_CEILING_DIRECTORIES"] = ceiling
    completed = subprocess.run(
        [PWSH, "-NoProfile", "-NonInteractive", "-File", str(SCRIPT)],
        cwd=str(root),
        capture_output=True,
        text=True,
        check=False,
        env=environment,
    )
    return completed.returncode, completed.stdout + completed.stderr


PWSH = find_pwsh()
if not PWSH:
    print("SKIPPED: no pwsh on PATH, so the ledger script cannot be run here.")
    print("The suite runs wherever PowerShell 7 does; CI installs it or skips this line.")
    raise SystemExit(0)

WORK = Path(tempfile.mkdtemp(prefix="session-context-test-"))


# --------------------------------------------------------------- no handoff at all
missing = repo("no-handoff")
code, out = run(missing)
check("with no handoff the ledger says the checklist is absent",
      "No handoff yet, so no checklist." in out, tail(out))
check("...and still exits 0, because a boot report is not a failure", code == 0, str(code))
check("...after printing the branch it actually read", "=== Branch ===" in out, tail(out))

# ------------------------------------------------------- a handoff without boxes
plain = repo("no-checklist", "# Handoff\n\n## Verified\n- gate 3 passed\n")
code, out = run(plain)
check("a handoff with no boxes reports no checklist",
      "No checklist in HANDOFF.md." in out, tail(out))
check("...and a plain list item is not mistaken for one",
      "criteria met" not in progress_block(out), progress_block(out))
check("...while the note itself is still printed in full", "- gate 3 passed" in out, tail(out))

# ------------------------------------------------------------- a partial checklist
partial = repo(
    "partial",
    "# Handoff\n\n## Checklist\n"
    "- [x] rename the workflow\n"
    "- [ ] add the collision test\n"
    "- [ ] run the gates\n",
)
code, out = run(partial)
check("a partial checklist counts the boxes and the open ones",
      "1/3 criteria met, 2 open." in out, tail(out))
check("...and names the first open box as the next step",
      "Next unchecked: add the collision test" in out, tail(out))

# --------------------------------------------------------------- a finished checklist
finished = repo("finished", "- [x] one\n- [X] two\n")
code, out = run(finished)
check("an uppercase X counts as done, as a hand-edited box may be",
      "2/2 criteria met, 0 open." in out, tail(out))
check("...and a finished list asks for the check command before it is called done",
      "Every criterion is checked" in out, tail(out))

# ------------------------------------------------- a fenced block is not a task
fenced = repo(
    "fenced",
    "- [x] ship the rename\n"
    "- [ ] add the collision test\n"
    "\n"
    "```markdown\n"
    "- [ ] example inside a fence\n"
    "- [x] nor this one\n"
    "```\n"
    "\n"
    "- [ ] run the gates\n",
)
code, out = run(fenced)
check("a box inside a fenced block is an example, not a task",
      "1/3 criteria met, 2 open." in out, tail(out))
check("...and it is never promoted to the next step",
      "Next unchecked: add the collision test" in out, tail(out))
check("...nor does it reach the progress section at all",
      "example inside a fence" not in progress_block(out), progress_block(out))

# ------------------------------------------------------- outside a repository
outside = WORK / "outside"
outside.mkdir(parents=True)
code, out = run(outside, ceiling=str(WORK))
check("outside a repository it refuses instead of reporting an empty session",
      code == 1 and "not inside a git repository" in out, tail(out))

# --------------------------------------------------------------------- summary
failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
