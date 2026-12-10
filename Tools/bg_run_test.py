#!/usr/bin/env python3
"""Regression suite for Tools/bg_run.ps1 - detached jobs that outlive a 30 s command budget.

    python Tools/bg_run_test.py

Pins:
  * a launched job returns in under a second with a job id and finishes as `PASS exit=0`,
  * a non-zero exit is reported as `FAIL exit=<n>` and makes `-Status`/`-List` exit 1,
  * `-Wait` reports RUNNING (exit 3) for an unfinished job and its real code once it lands,
  * `-Run` keeps a leading-dash argument (`-Summary`) that pwsh's -File binder would reject,
  * a job whose exit-code file never appears reads as LOST (exit 1), never as a silent pass,
  * `-Status` on an unknown job id is refused with exit 2,
  * no `Start-Process` call is handed one path for both streams - the Unix detach block is the only
    thing that branch does, it never executes on a Windows dev machine, and handing it `/dev/null`
    twice killed the launcher on CI before it could print a job id,
  * that block then runs for real here with `$env:OS` overridden, so a launch that only CI could test
    fails in the local loop instead.
"""

from __future__ import annotations

import json
import os
import re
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


def run(*arguments: str, timeout: float = 60.0,
        env: dict[str, str] | None = None) -> tuple[int, str]:
    completed = subprocess.run(
        [PWSH, "-NoProfile", "-NonInteractive", "-File", str(SCRIPT), *arguments],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=False,
        env=env,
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


# Start-Process refuses one path for both streams ("RedirectStandardOutput" and "RedirectStandardError"
# are same), and the Unix detach block once handed it /dev/null twice: the launcher died without a job
# id. Pinned statically because that branch only runs on a Unix host, so a Windows loop never sees it.
REDIRECT = re.compile(r"^\s*(\$?[\w.]*RedirectStandard(?:Output|Error))\s*=\s*(.+?)\s*$", re.M)
source = SCRIPT.read_text(encoding="utf-8")
assignments = [(m.group(1).split(".")[-1], m.group(2)) for m in REDIRECT.finditer(source)]
paths: dict[str, list[str]] = {}
for stream, target in assignments:
    paths.setdefault(target, []).append(stream)
shared = sorted(target for target, streams in paths.items() if len(set(streams)) > 1)
check("the detach block redirects the runner's stdout and stderr",
      {"$startArgs.RedirectStandardOutput", "$startArgs.RedirectStandardError"}.issubset(
          {m.group(1) for m in REDIRECT.finditer(source)}), str(assignments))
check("no Start-Process call is given one path for both streams", not shared,
      f"shared {shared} in {assignments}")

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

# A job that cannot finish until this test lets it, so "RUNNING" is a fact rather than a race with a
# timer: a 6-second sleep lost to pwsh startup on a loaded machine and reported the finished job.
release = WORK / "release.slow"
(root / "Tools" / "slow.ps1").write_text(
    "while (-not (Test-Path -LiteralPath '" + release.as_posix() + "')) { Start-Sleep -Milliseconds 200 }\n"
    "Write-Output 'slow-done'\n",
    encoding="utf-8",
)
code, out = run("-Root", str(root), "-Run", "Tools/slow.ps1")
slow_id = launched(out)
code, out = run("-Root", str(root), "-Status", "-Job", slow_id)
check("an unfinished job reports RUNNING and exits 3", code == 3 and "RUNNING" in out, out)
release.write_text("go", encoding="utf-8")
code, out = wait_for(slow_id)
check("...and turns PASS exit=0 once it lands", code == 0 and "PASS exit=0" in out, out)

code, out = run("-Root", str(root), "-Run", "Tools/stub.ps1 -Summary")
stub_id = launched(out)
code, out = wait_for(stub_id)
stub_log = read_log(root / "reports" / "bg" / f"{stub_id}.log")
check("-Run passes a leading-dash argument through to the script",
      code == 0 and "stub summary=True" in stub_log, out + stub_log)

# The Unix detach branch is the one that reached CI untested: `/dev/null` for both streams is refused by
# Start-Process, so the launcher died before printing a job id and a 2-minute CI step reported a slow
# suite. Overriding `$env:OS` runs that branch on this host (it is `Start-Process` redirection either
# way); argv quoting differs by platform, so a checkout whose path has a space cannot be simulated.
UNIX_ENV = dict(os.environ, OS="Linux")
if os.name == "nt" and " " not in str(WORK):
    code, out = run("-Root", str(root), "-Command", "Write-Output 'unix-branch'", env=UNIX_ENV)
    unix_id = launched(out)
    check("the Unix detach branch launches with the caller's pipes unbroken", code == 0, out)
    code, out = wait_for(unix_id)
    unix_logs = [root / "reports" / "bg" / f"{unix_id}{suffix}" for suffix in (".runner.out.log", ".runner.err.log")]
    check("...its job lands PASS exit=0", code == 0 and "PASS exit=0" in out, out)
    check("...to two distinct runner stream files, never the same path twice",
          all(path.exists() for path in unix_logs), str(unix_logs))
else:
    print("note: the Unix detach branch is left to CI here (non-Windows host, or a path with a space).")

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
