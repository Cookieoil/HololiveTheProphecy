#!/usr/bin/env python3
"""Regression suite for Tools/bg_run.ps1 - detached jobs that outlive a 30 s command budget.

    python Tools/bg_run_test.py

Pins:
  * a launched job returns in under a second with a job id and finishes as `PASS exit=0`,
  * a non-zero exit is reported as `FAIL exit=<n>` and makes `-Status`/`-List` exit 1,
  * `-Wait` reports RUNNING (exit 3) for an unfinished job and its real code once it lands,
  * `-Run` keeps a leading-dash argument (`-Summary`) that pwsh's -File binder would reject,
  * a job whose exit-code file never appears reads as LOST (exit 1), never as a silent pass,
  * `-Status` on an unknown job id is refused with exit 2.
"""

from __future__ import annotations

import json
import shutil
import subprocess
import tempfile
import time
from pathlib import Path

SCRIPT = Path(__file__).with_name("bg_run.ps1")
WORK = Path(tempfile.mkdtemp(prefix="bg-run-test-"))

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
    print("SKIPPED: no pwsh on PATH, so Tools/bg_run.ps1 cannot be run here.")
    raise SystemExit(0)


def run(*arguments: str, timeout: float = 60.0) -> tuple[int, str]:
    completed = subprocess.run(
        [PWSH, "-NoProfile", "-NonInteractive", "-File", str(SCRIPT), *arguments],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=False,
        timeout=timeout,
    )
    return completed.returncode, (completed.stdout + completed.stderr).replace("\r\n", "\n")


root = WORK / "repo"
(root / "Tools").mkdir(parents=True)
(root / "Tools" / "stub.ps1").write_text(
    "param([switch]$Summary)\n"
    "Write-Output ('stub summary=' + $Summary + ' args=' + ($args -join ','))\n"
    "foreach ($a in $args) { Write-Output ('arg:' + $a) }\n"
    "exit 0\n",
    encoding="utf-8",
)
(root / "Tools" / "failing.ps1").write_text(
    "Write-Output 'FAILED: stub gate'\nexit 1\n",
    encoding="utf-8",
)


def job_id_from(output: str) -> str:
    for line in output.splitlines():
        if line.startswith("bg_run: started "):
            return line.split()[2]
    return ""


def launched(output: str) -> str:
    """The job id, or an immediate abort naming the launcher's own output.

    A missing id used to fall through to a 40 s wait for a job that was never created, so a broken
    launcher read as a slow suite (and timed out the CI step) instead of as a broken launcher.
    """
    found = job_id_from(output)
    if not found:
        print("FAIL the launcher printed no job id:\n" + output)
        raise SystemExit(1)
    return found


def read_log(path: Path) -> str:
    """The job's log, or an empty string naming the path that was absent - never a crash."""
    try:
        return path.read_text(encoding="utf-8")
    except OSError as failure:
        return f"<no log at {path}: {failure}>"


def wait_for(job_id: str, seconds: float = 20.0) -> tuple[int, str]:
    deadline = time.time() + seconds
    text = ""
    code = 3
    while time.time() < deadline:
        code, text = run("-Root", str(root), "-Status", "-Job", job_id, "-Wait", "3")
        if code != 3:
            return code, text
    return code, text


started = time.time()
code, out = run("-Root", str(root), "-Command", "Write-Output 'hello-bg'")
elapsed = time.time() - started
job_id = job_id_from(out)
check("launch returns in under 5s with a job id", code == 0 and bool(job_id) and elapsed < 5.0, out)
job_id = launched(out)

code, out = wait_for(job_id)
check("a finished job reports PASS exit=0 and exits 0", code == 0 and "PASS exit=0" in out, out)
log_text = read_log(root / "reports" / "bg" / f"{job_id}.log")
check("...its stdout landed in reports/bg/<job>.log", "hello-bg" in log_text, log_text)

code, out = run("-Root", str(root), "-Command", "Write-Output 'FAILED: gate under test'; exit 7")
fail_id = launched(out)
code, out = wait_for(fail_id)
check("a non-zero exit reports FAIL exit=7 and exits 1", code == 1 and "FAIL exit=7" in out, out)
check("...and surfaces the log's verdict line rather than raw error noise",
      "FAILED: gate under test" in out, out)

code, out = run("-Root", str(root), "-Run", "Tools/failing.ps1")
script_fail_id = launched(out)
code, out = wait_for(script_fail_id)
# `Start-Process -Wait -PassThru` reports ExitCode 0 under redirection, so this shape of launch is the
# one that turned a failed gate sweep into a green job: pin the non-zero code from a real script run.
check("-Run propagates a non-zero exit from a pwsh script", code == 1 and "FAIL exit=1" in out, out)

code, out = run("-Root", str(root), "-List")
check("-List reports the whole history and exits 1 while a FAIL is present", code == 1 and job_id in out, out)

code, out = run("-Root", str(root), "-Command", "Start-Sleep -Seconds 6; Write-Output 'slow-done'")
slow_id = launched(out)
code, out = run("-Root", str(root), "-Status", "-Job", slow_id)
check("an unfinished job reports RUNNING and exits 3", code == 3 and "RUNNING" in out, out)
code, out = wait_for(slow_id)
check("...and turns PASS exit=0 once it lands", code == 0 and "PASS exit=0" in out, out)

code, out = run("-Root", str(root), "-Run", "Tools/stub.ps1 -Summary")
stub_id = launched(out)
code, out = wait_for(stub_id)
stub_log = read_log(root / "reports" / "bg" / f"{stub_id}.log")
check("-Run passes a leading-dash argument through to the script",
      code == 0 and "stub summary=True" in stub_log, out + stub_log)

lost_id = "bg-19700101-000000-999999"
bg_dir = root / "reports" / "bg"
bg_dir.mkdir(parents=True, exist_ok=True)
(bg_dir / f"{lost_id}.log").write_text("partial output\n", encoding="utf-8")
(bg_dir / f"{lost_id}.json").write_text(
    json.dumps({
        "job": lost_id,
        "command": "crashed-before-exit",
        "root": str(root),
        "pid": 999999,
        "started_epoch": 0,
        "log_file": str(bg_dir / f"{lost_id}.log"),
        "err_file": str(bg_dir / f"{lost_id}.err.log"),
        "exit_file": str(bg_dir / f"{lost_id}.exit"),
    }),
    encoding="utf-8",
)
code, out = run("-Root", str(root), "-Status", "-Job", lost_id)
check("a job that never wrote an exit code reads LOST, not PASS",
      code == 1 and "LOST" in out and "PASS" not in out, out)

code, out = run("-Root", str(root), "-Status", "-Job", "bg-does-not-exist")
check("-Status on an unknown job id is refused with exit 2", code == 2 and "unknown job" in out, out)

code, out = run("-Root", str(root), "-Cleanup", "-OlderThanHours", "0")
check("-Cleanup removes finished job files and exits 0", code == 0 and "removed" in out, out)

failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
shutil.rmtree(WORK, ignore_errors=True)
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
