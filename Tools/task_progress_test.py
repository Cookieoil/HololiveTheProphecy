#!/usr/bin/env python3
"""Regression suite for Tools/task_progress.py - the verification-gated task list.

    python Tools/task_progress_test.py

Why this exists: the tool's whole reason for being is that "done" must be a passing command, not a
box someone crossed. Two properties carry that job and both are silent when they break: a task that
is flipped to done by the mere act of adding it (the checkbox the file exists to replace), and a
`--run` whose failing check still leaves the task marked passing (a false proof the next summary
would carry). Each case below pins one of those, plus the idempotency that keeps `--run` cheap to
repeat.

Every case runs the script the way a session does - a subprocess against a scratch root this suite
writes itself - rather than importing the module, which would pin a copy instead of the tool.
"""

from __future__ import annotations

import json
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

SCRIPT = Path(__file__).with_name("task_progress.py")
WORK = Path(tempfile.mkdtemp(prefix="task-progress-test-"))
PASS = f'"{sys.executable}" -c "raise SystemExit(0)"'
FAIL = f'"{sys.executable}" -c "raise SystemExit(3)"'
results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def run(root: Path, *arguments: str) -> tuple[int, str]:
    completed = subprocess.run(
        [sys.executable, str(SCRIPT), "--root", str(root), *arguments],
        capture_output=True, text=True, encoding="utf-8", errors="replace", check=False,
    )
    return completed.returncode, (completed.stdout + completed.stderr).strip()


def fresh(name: str) -> Path:
    root = WORK / name
    if root.exists():
        shutil.rmtree(root)
    root.mkdir(parents=True)
    return root


# ------------------------------------------------------------------------- adding and listing
root = fresh("add")
code, out = run(root, "--add", "add the collision test", "--check", PASS)
check("--add appends a task and says which id it took", code == 0 and "added task 1" in out, out)
code, out = run(root, "--add", "wire the resolver")
check("...and a second task gets the next id", code == 0 and "added task 2" in out, out)

code, out = run(root, "--list")
check("--list names both tasks and their state", "[ ] 1" in out and "[ ] 2" in out, out)
check("...showing the check command a task carries", f"Check: {PASS}" in out, out)
check("...and the one without a check carries none", "[ ] 2  wire the resolver" in out, out)

# A task must never start done: the whole point is that a command flips it, not the add.
code, out = run(root, "--open")
check("a freshly added task is not done", "tasks: 0/2 met" in out, out)
check("...and the next task is the first unchecked one, with its proof", "next: add the collision test" in out, out)

# ------------------------------------------------------------------------ the gated run
code, out = run(root, "--run", "1")
check("--run flips a task whose check passes", code == 0 and "verified" in out, out)
check("...and the summary moves the met count", "tasks: 1/2 met" in out, out)
code, out = run(root, "--run", "2")
check("--run with no check command refuses instead of guessing", code == 1 and "no check command" in out, out)

# A failing check must never leave a passing task behind: that is the false proof.
root_fail = fresh("fail")
run(root_fail, "--add", "a task that is not ready", "--check", FAIL)
code, out = run(root_fail, "--run", "1")
check("--run whose check fails is an error result", code == 1 and "FAILED" in out, out)
check("...and the task stays unchecked, because the command said so", "tasks: 0/1 met" in out, out)
state = json.loads((root_fail / "reports" / "task_progress.json").read_text(encoding="utf-8"))
check("...with no proof fields stamped on a task that never passed",
      state["items"][0].get("passes") is False and "verified_command" not in state["items"][0], str(state))

# A task that passed, then regresses, is un-passed: the check is the truth, not the history.
root_regress = fresh("regress")
run(root_regress, "--add", "flaps", "--check", PASS)
run(root_regress, "--run", "1")
file_path = root_regress / "reports" / "task_progress.json"
data = json.loads(file_path.read_text(encoding="utf-8"))
data["items"][0]["check"] = FAIL
file_path.write_text(json.dumps(data), encoding="utf-8")
code, out = run(root_regress, "--run", "1")
check("a check that stops passing un-marks the task", code == 1 and "tasks: 0/1 met" in out, out)

# ----------------------------------------------------------------------------- remove + json
code, out = run(root, "--remove", "2")
check("--remove drops a task and says so", code == 0 and "removed task 2" in out, out)
code, out = run(root, "--remove", "99")
check("...and an unknown id is refused rather than silently ignored", code == 1 and "no task 99" in out, out)

code, out = run(root, "--json")
parsed = json.loads(out) if out.startswith("{") else {}
check("--json carries the whole state as one object", isinstance(parsed, dict) and "items" in parsed, out)
check("...with a next_id that does not reuse a live id",
      isinstance(parsed.get("next_id"), int) and parsed["next_id"] > 1, out)

# --------------------------------------------------------------------- id and timeout hygiene
# `--run 0` must not fall through to the usage error: a caller asked about task 0, and the honest
# answer is that no such task exists. The same holds for a task a check never proves in time.
ids = fresh("ids")
run(ids, "--add", "a real task", "--check", PASS)
code, out = run(ids, "--run", "0")
check("--run 0 answers about task 0 instead of falling through to usage", code == 1 and "no task 0" in out, out)
code, out = run(ids, "--remove", "0")
check("--remove 0 is refused the same way", code == 1 and "no task 0" in out, out)

slow = fresh("slow")
run(slow, "--add", "a check that never returns", "--check", f'"{sys.executable}" -c "import time; time.sleep(5)"')
code, out = run(slow, "--run", "1", "--timeout", "1")
check("a check that overruns the timeout is a failed check", code == 1 and "did not finish within 1s" in out, out)
check("...and the task stays unchecked, never a hang that looks green", "tasks: 0/1 met" in out, out)
# 124 is the shell convention for "never finished", so a red check does not read as "returned 1",
# and the hint names the detached runner that would outlive an agent's command budget.
check("...recorded as exit 124, not a check that returned 1", "exit 124" in out, out)
check("...naming Tools/bg_run.ps1 as the detached re-run", "bg_run.ps1" in out, out)

# --------------------------------------------------------------------- the shell a Check line runs in
# `shell=True` is cmd.exe on Windows, so a PowerShell-shaped criterion would report a red check for a
# command that was never wrong. `--shell auto` re-routes exactly that shape and nothing else.
if not (shutil.which("pwsh") or shutil.which("powershell")):
    print("SKIPPED: no pwsh on PATH, so the PowerShell re-route cannot be observed here.")
else:
    shapes = fresh("shapes")
    run(shapes, "--add", "a PowerShell-shaped check", "--check", "Write-Output 'routed-ok'")
    code, out = run(shapes, "--run", "1")
    check("a PowerShell-shaped Check passes under --shell auto", code == 0 and "verified" in out, out)
    code, forced = run(shapes, "--run", "1", "--shell", "cmd")
    check("...and --shell cmd forces the platform shell, so the same Check is red",
          "FAILED its check" in forced, forced)

    quoted = fresh("quoted")
    # A `;` inside a quoted -c argument is not a PowerShell marker: re-routing it would change how
    # the quoting is parsed and break a command that worked.
    run(quoted, "--add", "a cmd-style check with a quoted semicolon", "--check",
        f'"{sys.executable}" -c "import sys; sys.exit(0)"')
    code, out = run(quoted, "--run", "1")
    check("a quoted `;` stays in the platform shell and still passes",
          code == 0 and "verified" in out, out)

# A truncated or hand-broken state file must read as empty rather than crash, and the next write must
# repair it - the save is atomic, so no half-written `.tmp` is left behind either.
broken = fresh("broken")
(broken / "reports").mkdir(parents=True)
(broken / "reports" / "task_progress.json").write_text('{"items": [', encoding="utf-8")
code, out = run(broken, "--open")
check("a truncated state file reads as empty, not a traceback", code == 0 and "none recorded" in out, out)
code, out = run(broken, "--add", "recover the store")
check("...and the next add repairs it with a valid file", code == 0 and "added task 1" in out, out)
repaired = json.loads((broken / "reports" / "task_progress.json").read_text(encoding="utf-8"))
check("...written whole, with no leftover temp file",
      len(repaired["items"]) == 1 and not list((broken / "reports").glob("*.tmp")), str(repaired))

# --------------------------------------------------------------------- the honest empty answers
empty = fresh("empty")
code, out = run(empty, "--open")
check("an empty store says nothing is recorded, not that all is well", code == 0 and "none recorded" in out, out)
code, out = run(empty, "--list")
check("--list on an empty store points at how to add one", "no tasks recorded" in out and "--add" in out, out)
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
