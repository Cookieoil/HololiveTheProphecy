#!/usr/bin/env python3
"""Regression suite for Tools/devloop.ps1 - blueprint chaining and 2-strike circuit breaker.

    python Tools/devloop_test.py

Pins:
  * `-Edit` and `-Ready` together are refused with exit 2,
  * a failing step records strike 1/2, a second consecutive failure prints `CIRCUIT BREAKER`,
  * a passing run resets the breaker back to 0 strikes and prints the active task recitation,
  * `-ResetBreaker` clears the strike state explicitly.
"""

from __future__ import annotations

import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

SCRIPT = Path(__file__).with_name("devloop.ps1")
TASKS = Path(__file__).with_name("task_progress.py")
WORK = Path(tempfile.mkdtemp(prefix="devloop-test-"))

results: list[tuple[str, bool, str]] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    results.append((name, bool(condition), detail))


def find_pwsh() -> str:
    for name in ("pwsh", "powershell"):
        found = shutil.which(name)
        if found:
            return found
    return ""


PWSH = find_pwsh()
if not PWSH:
    print("SKIPPED: no pwsh on PATH, so Tools/devloop.ps1 cannot be run here.")
    raise SystemExit(0)


def make_stub_repo(name: str, quick_exit: int = 0, with_health: bool = False) -> Path:
    root = WORK / name
    if root.exists():
        shutil.rmtree(root)
    tools = root / "Tools"
    tools.mkdir(parents=True)
    shutil.copy2(TASKS, tools / "task_progress.py")
    if with_health:
        # WHY: devloop finds the guard in the stub's Tools, so one case copies the module and its reader.
        for helper in ("session_health.py", "transcript_search.py"):
            shutil.copy2(Path(__file__).with_name(helper), tools / helper)
    (tools / "quick_check.ps1").write_text(
        f"param([switch]$Changed, [switch]$Compile, [string]$Godot = 'godot')\n"
        f"Write-Output 'stub quick_check exit={quick_exit}'\n"
        f"exit {quick_exit}\n",
        encoding="utf-8",
    )
    (tools / "preflight.ps1").write_text(
        "param([switch]$Summary, [switch]$Review, [string]$Godot = 'godot')\n"
        "Write-Output 'stub preflight ok'\n"
        "exit 0\n",
        encoding="utf-8",
    )
    (tools / "verify_done.ps1").write_text(
        "param([switch]$Strict)\n"
        "Write-Output 'VERIFIED'\n"
        "exit 0\n",
        encoding="utf-8",
    )
    (root / "HANDOFF.md").write_text(
        "# Handoff\n- [ ] Keep recitation visible\n      Check: `python --version`\n",
        encoding="utf-8",
    )
    # The recitation prints the session's own task list, so the stub repo needs one recorded the
    # same way a session records it - through the tool, never by hand-editing the state file.
    subprocess.run(
        [sys.executable, str(tools / "task_progress.py"), "--root", str(root),
         "--add", "Keep recitation visible", "--check", "python --version"],
        capture_output=True,
        text=True,
        check=False,
    )
    return root


def make_loop_session(store: Path, root: Path) -> None:
    """One recorded session that replaced its window three times without keeping a summary file."""
    folder = store / "looping"
    folder.mkdir(parents=True, exist_ok=True)
    messages: list[dict[str, object]] = [
        {"role": "user", "content": [{"type": "text", "text": f"work in {root}"}]},
    ]
    for _ in range(3):
        for tokens in (90_000, 30_000):
            messages.append({
                "role": "assistant",
                "modelInfo": {"id": "stub-model"},
                "metrics": {"inputTokens": tokens, "outputTokens": 1, "cacheReadTokens": 0,
                            "cacheWriteTokens": 0, "cost": 0.0},
            })
    (folder / "looping.messages.json").write_text(
        json.dumps({"version": 1, "messages": messages}), encoding="utf-8"
    )


def run_devloop(root: Path, *args: str, env: dict[str, str] | None = None) -> tuple[int, str]:
    environment = os.environ.copy()
    if env:
        environment.update(env)
    completed = subprocess.run(
        [PWSH, "-NoProfile", "-NonInteractive", "-File", str(SCRIPT), "-Root", str(root), *args],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=False,
        env=environment,
    )
    return completed.returncode, (completed.stdout + completed.stderr).replace("\r\n", "\n")


repo_ok = make_stub_repo("ok", quick_exit=0)
code, out = run_devloop(repo_ok, "-Edit", "-Ready")
check("-Edit and -Ready together exit 2", code == 2, out)

code, out = run_devloop(repo_ok, "-Edit", "-SkipTests")
check("passing -Edit blueprint exits 0", code == 0 and "DEVLOOP EDIT PASSED" in out, out)
check("...printing the active criteria recitation card", "Keep recitation visible" in out, out)
check("...and writing reports/.gdignore when creating reports state",
      (repo_ok / "reports" / ".gdignore").is_file(), "")

repo_loop = make_stub_repo("looping", quick_exit=0, with_health=True)
sessions = WORK / "sessions"
make_loop_session(sessions, repo_loop)
code, out = run_devloop(
    repo_loop, "-Edit", "-SkipTests",
    env={"CLINE_SESSIONS_DIR": str(sessions), "CLINE_TASK_DIR": str(WORK / "no-tasks")},
)
check("a looping session prints the loop guard in the edit blueprint",
      code == 0 and "Session health (loop guard)" in out, out)
check("...and the compaction line is among the first lines the blueprint prints",
      "compaction(s)" in out, out)

code, out = run_devloop(repo_ok, "-Ready")
check("passing -Ready blueprint runs preflight + verify_done and exits 0",
      code == 0 and "DEVLOOP READY" in out, out)

repo_fail = make_stub_repo("fail", quick_exit=1)
code1, out1 = run_devloop(repo_fail, "-Edit", "-SkipTests")
check("first consecutive failure exits 1 at strike 1/2 without breaker banner",
      code1 == 1 and "strike 1/2" in out1 and "CIRCUIT BREAKER" not in out1, out1)

code2, out2 = run_devloop(repo_fail, "-Edit", "-SkipTests")
check("second consecutive failure triggers CIRCUIT BREAKER with DeadEnd hint",
      code2 == 1 and "strike 2/2" in out2 and "CIRCUIT BREAKER" in out2 and "-DeadEnd" in out2,
      out2)

code_r, out_r = run_devloop(repo_fail, "-ResetBreaker")
check("-ResetBreaker clears the breaker and exits 0",
      code_r == 0 and "0 strikes" in out_r, out_r)

code3, out3 = run_devloop(repo_fail, "-Edit", "-SkipTests")
check("after reset, next failure starts at strike 1/2 again",
      code3 == 1 and "strike 1/2" in out3 and "CIRCUIT BREAKER" not in out3, out3)

def make_git_repo(name: str) -> Path:
    root = make_stub_repo(name)
    (root / "Tools" / "quick_check.ps1").write_text(
        "param([switch]$Changed, [switch]$Compile, [string]$Godot = 'godot')\n"
        "Write-Output ('stub quick_check compile=' + $Compile + ' changed=' + $Changed)\n"
        "exit 0\n",
        encoding="utf-8",
    )
    git = shutil.which("git")
    if not git:
        return root
    for command in (
        ["init", "-q"],
        ["add", "."],
        ["-c", "user.email=t@example.invalid", "-c", "user.name=t", "commit", "-q", "-m", "stub"],
    ):
        subprocess.run([git, "-C", str(root), *command], capture_output=True, check=False)
    return root


repo_git = make_git_repo("gitrepo")
(repo_git / "Tools" / "widget.py").write_text("value = 1\n", encoding="utf-8")
(repo_git / "Tools" / "widget_test.py").write_text(
    "print('PYSUITE-RAN')\n", encoding="utf-8"
)
code, out = run_devloop(repo_git, "-Edit")
check("a changed Tools/*.py runs its paired *_test.py suite",
      code == 0 and "paired Python suite" in out and "PYSUITE-RAN" in out, out)

(repo_git / "Scenes").mkdir(parents=True, exist_ok=True)
(repo_git / "Scenes" / "Widget.gd").write_text("extends Node\n", encoding="utf-8")
code, out = run_devloop(repo_git, "-Edit", "-SkipTests")
check("a changed .gd auto-enables the headless compile check",
      "auto: -Compile added" in out and "compile=True" in out, out)

if shutil.which("git"):
    subprocess.run(
        [shutil.which("git") or "git", "-C", str(repo_git), "checkout", "-q", "--detach"],
        capture_output=True,
        check=False,
    )
    code, out = run_devloop(repo_git, "-Edit", "-SkipTests")
    check("a detached HEAD prints the land-it-on-a-branch warning",
          "DEVLOOP WARNING: HEAD is detached" in out and "git push -u origin HEAD" in out, out)

failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
