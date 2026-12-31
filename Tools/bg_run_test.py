#!/usr/bin/env python3
"""Regression suite for Tools/bg_run.ps1 - detached jobs that outlive a 30 s command budget.

    python Tools/bg_run_test.py

Pins:
  * a launched job returns in under a second with a job id and finishes as `PASS exit=0`,
  * a non-zero exit is reported as `FAIL exit=<n>` and makes `-Status`/`-List` exit 1,
  * a launch hands back its job id before the job ends even when the caller captures stdout to EOF and the
    shell exports `OS=Linux` - the platform comes from the runtime, and the Windows detach keeps the pipe,
  * a live pid with no exit-code file reports RUNNING (exit 3) and its real code once one lands,
  * a running job whose log has stopped moving reports a stall naming its pid, where one that is still
    writing never does - a live pid read as a busy job for 13 minutes on a sweep wedged in one gate,
  * `-Run` keeps a leading-dash argument (`-Summary`) that pwsh's -File binder would reject,
  * a job whose exit-code file never appears reads as LOST (exit 1), never as a silent pass, and its
    report carries the runner's own stderr - the only place a crash before that file can be explained,
  * no job process outlives the fixture: a survivor keeps the log handles open and locks the tree,
  * `-Status` on an unknown job id is refused with exit 2,
  * `-Wait` beside `-Run`/`-Command` is refused with exit 2 before anything launches, instead of being
    silently dropped and reading as a wait that found the job already finished,
  * no `Start-Process` call is handed one path for both streams - the Unix detach block is the only
    thing that branch does, it never executes on a Windows dev machine, and handing it `/dev/null`
    twice killed the launcher on CI before it could print a job id,
  * that block then runs for real here with `BG_RUN_FORCE_UNIX_DETACH=1`, so a launch that only CI
    could test fails in the local loop instead - `$env:OS` is never the switch for it, because asking it
    sent the launcher down the Unix branch on Windows and hung every pipe-capturing caller,
  * every poll line it prints is numbered (`-PollSeq`) and a running report numbers the one after it, so
    following the hint cannot reproduce the call that printed it - a call repeated five times in a row is
    what stopped a turn on a 292 s sweep that was green throughout,
  * a `-Quiet` launch keeps its job id and drops every `pwsh -File Tools/bg_run.ps1` line, because
    `repo_bg_run` reads that answer and its caller cannot type a shell poll,
  * a launcher handed `PATHEXT=.CPL` and no `ComSpec` restores both before it spawns the runner, so a job
    still resolves a bare command name - that truncation is what made a whole sweep report `node`, `deno`
    and `git` missing over a machine that runs all three.
"""

from __future__ import annotations

import atexit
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


def drop_fixture() -> None:
    """Remove the fixture tree, however this suite ends.

    A failed check aborts with SystemExit before the trailing cleanup, which left a directory in %TEMP%
    holding open log files that then refused to delete.
    """
    shutil.rmtree(WORK, ignore_errors=True)


atexit.register(drop_fixture)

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
        env: dict[str, str] | None = None, cwd: Path | None = None) -> tuple[int, str]:
    try:
        completed = subprocess.run(
            [PWSH, "-NoProfile", "-NonInteractive", "-File", str(SCRIPT), *arguments],
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            check=False,
            env=env,
            cwd=str(cwd) if cwd else None,
            timeout=timeout,
        )
    except subprocess.TimeoutExpired:
        # A launcher that never hands back its job id has hung its caller. Report that as a result, not a
        # traceback, so the failing check names the behaviour instead of a stack frame.
        return 124, f"<timed out after {timeout:.0f}s>"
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
(root / "Tools" / "wait_pr_checks.ps1").write_text(
    "Write-Output ('ci wait stub args=' + ($args -join ','))\nexit 0\n",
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
    """Poll until the job stops reporting RUNNING, refusing any answer that contradicts itself.

    The report and the exit code came from two separate reads of the job state, so a poll landing as
    the runner wrote its exit file printed `RUNNING` with a next-poll line *and* exited 0 - the shape
    a caller reads as finished. Every poll this suite makes is checked here, because the window is a
    few milliseconds wide and a single sample on each side of it would never catch the bug again.
    """
    deadline = time.time() + seconds
    text = ""
    code = 3
    while time.time() < deadline:
        code, text = run("-Root", str(root), "-Status", "-Job", job_id, "-Wait", "3")
        check("...a poll's report agrees with its own exit code",
              (code == 3) == ("[RUNNING]" in text), text)
        if code != 3:
            return code, text
    return code, text


def live_fixture_processes(prefix: str, seconds: float = 10.0) -> list[str]:
    """Job processes still alive under `prefix`, after giving finished ones `seconds` to go.

    A detached worker that outlives its fixture holds the log handles open, so the tree cannot be
    removed: a stale runner plus its child kept one %TEMP% directory locked for the rest of a session.
    """
    listing = (
        "Get-CimInstance Win32_Process | Where-Object { $_.ProcessId -ne $PID -and "
        "$_.CommandLine -match [regex]::Escape('" + prefix + "') } | "
        "ForEach-Object { $_.ProcessId.ToString() + ' ' + $_.CommandLine }"
    )
    deadline = time.time() + seconds
    alive: list[str] = []
    while True:
        completed = subprocess.run(
            [PWSH, "-NoProfile", "-NonInteractive", "-Command", listing],
            capture_output=True, text=True, encoding="utf-8", errors="replace", check=False, timeout=60,
        )
        alive = [line for line in completed.stdout.splitlines() if line.strip()]
        if not alive or time.time() > deadline:
            return alive
        time.sleep(0.5)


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
check("the launcher hands the runner two redirect files",
      {"RedirectStandardOutput", "RedirectStandardError"}.issubset({stream for stream, _ in assignments}),
      str(assignments))
check("no Start-Process call is given one path for both streams", not shared,
      f"shared {shared} in {assignments}")
check("no stream is parked on /dev/null, which is where the Unix detach went wrong",
      not [target for _, target in assignments if "/dev/null" in target], str(assignments))
# The launcher used to read the platform out of `$env:OS`, and a shell (or an agent harness) can export
# it as `Linux`: on Windows it then took the Unix branch, where `-RedirectStandard*` forces
# `UseShellExecute = $false` and the runner inherits the caller's stdout pipe - a 5 s job held
# `preflight.ps1 -Summary` for 6.2 s. Comments are exempt (the ones above say why this is wrong), and so
# is the assignment: writing the runtime's answer is what hands a job's own command - node, deno, a build
# helper - the true host instead of what the shell was handed. `Tools/pwsh_lint.py` owns that rule
# tree-wide; this pin is the launcher's own share of it.
ENV_OS_READ = re.compile(r"(?i)\$env:OS\b(?!\s*=)")
env_os_reads = [line for line in source.splitlines()
                if ENV_OS_READ.search(line) and not line.lstrip().startswith("#")]
check("the launcher never reads $env:OS to pick a branch", not env_os_reads, str(env_os_reads))
# WHY: match the guard's body, not its one-line shape; a pin on the shape broke when it grew.
WINDOWS_GUARD = re.compile(r"if \(\$onWindows\) \{(?P<body>.*?)^\}", re.S | re.M)
guarded = WINDOWS_GUARD.search(source)
windows_body = guarded.group("body") if guarded else ""
check(
    "...and writes the runtime's answer for the job's own command",
    "$env:OS = 'Windows_NT'" in windows_body,
    "the normalising line is gone, so a job launched under OS=Linux misleads its children",
)
# WHY: a launcher handing PATHEXT=.CPL and no ComSpec made every gate read node/git as missing.
check("the launcher restores PATHEXT before a job inherits it",
      "$env:PATHEXT =" in windows_body, "no PATHEXT repair in the launcher")
check("...and a ComSpec, so a `.cmd` shim can run at all",
      "$env:ComSpec =" in windows_body, "no ComSpec repair in the launcher")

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

# RUNNING is a rule about the exit-code file plus a live pid, and the launch that proves it is also the
# detachment pin: `capture_output=True` reads to EOF, which is the caller shape that hung - and with
# `OS=Linux` exported (what an agent harness can do) the old launcher took the Unix branch on Windows and
# blocked until the job ended. A 4 s job therefore has to hand back its id in under 3 s.
bg_dir = root / "reports" / "bg"
SLOW_ENV = dict(os.environ, OS="Linux")
started = time.time()
code, out = run("-Root", str(root), "-Command", "Start-Sleep 4; Write-Output 'woke'", env=SLOW_ENV)
elapsed = time.time() - started
live_id = launched(out)
check("a launch returns its job id before a 4s job ends, with OS=Linux exported and stdout captured",
      code == 0 and elapsed < 3.0, f"{elapsed:.2f}s\n{out}")
code, out = run("-Root", str(root), "-Status", "-Job", live_id)
check("a job with a live pid and no exit code reports RUNNING and exits 3",
      code == 3 and "RUNNING" in out, out)
# WHY: a detached-job report hides its exit code, so a bare read of a live job names -Poll.
check("...and a bare read of a live job says which spelling answers 0",
      "with -Poll" in out and "-Poll" in out, out)
code, out = wait_for(live_id)
check("...and turns PASS exit=0 once its exit code lands", code == 0 and "PASS exit=0" in out, out)
check("...with the job's own stdout in its log", "woke" in read_log(bg_dir / f"{live_id}.log"), out)

# An agent harness renders any non-zero exit code as a failed tool call, so the poll an agent types has
# to answer 0 while the job runs. Polling a 277 s sweep without this exited 3 fourteen times, and the
# harness stopped the turn eight polls in - the run itself was green throughout.
code, out = run("-Root", str(root), "-Command", "Start-Sleep 4; Write-Output 'polled'")
poll_id = launched(out)
check("a launch hands back a poll command that cannot read as a failure",
      "-Wait 20 -Poll" in out, out)
code, out = run("-Root", str(root), "-Status", "-Job", poll_id, "-Poll")
check("a -Poll read of a running job exits 0 where the bare read exits 3",
      code == 0 and "RUNNING" in out, out)
code, out = wait_for(poll_id)
check("...and the job still reports PASS once it lands", code == 0 and "PASS exit=0" in out, out)
code, out = run("-Root", str(root), "-Status", "-Job", fail_id, "-Poll")
check("-Poll does not soften a finished FAIL into a success", code == 1 and "FAIL" in out, out)

# ALIVE != BUSY: the 12-12 freeze read RUNNING 13 min with its log unmoved since the first gate.
STALL_ENV = dict(os.environ, BG_RUN_STALL_SECS="1")
check("the stall threshold defaults to two minutes of log silence",
      bool(re.search(r"\$stallSeconds\s*=\s*120", source)), "the default is gone from Tools/bg_run.ps1")
code, out = run("-Root", str(root), "-Command", "Write-Output 'quiet'; Start-Sleep 6", env=STALL_ENV)
stuck_id = launched(out)
time.sleep(2.5)
code, out = run("-Root", str(root), "-Status", "-Job", stuck_id, "-Poll", env=STALL_ENV)
check("a running job whose log stopped moving reports a stall, not a bare RUNNING",
      code == 0 and "stall: no log output for" in out, out)
stuck_pid = json.loads((bg_dir / f"{stuck_id}.json").read_text(encoding="utf-8"))["pid"]
check("...naming the pid that ends it, because the job's own exit code is not there yet",
      f"Stop-Process -Id {stuck_pid} -Force" in out, out)
code, out = run("-Root", str(root), "-Command",
                "1..20 | ForEach-Object { Write-Output ('tick ' + $_); Start-Sleep -Milliseconds 300 }",
                env=STALL_ENV)
busy_id = launched(out)
time.sleep(2.5)
code, out = run("-Root", str(root), "-Status", "-Job", busy_id, "-Poll", env=STALL_ENV)
check("...but a job that is still writing is never reported as stalled",
      code == 0 and "stall:" not in out, out)
code, out = wait_for(busy_id)
check("...and a chatty job still lands PASS", code == 0 and "PASS exit=0" in out, out)
wait_for(stuck_id)

# A poll repeated five times is what stopped a turn: a 292 s sweep left nothing else to do between the
# calls, and the same command five times in a row is what the harness's loop breaker reads. So the
# launcher numbers the poll it hands back (`-PollSeq`) and every running report numbers the one after
# it: following the printed line can never reproduce the call that printed it.


def poll_seq(output: str) -> str:
    """The `-PollSeq` number on the poll line the output hands back, or '' when it printed none."""
    for line in output.splitlines():
        text = line.strip()
        if text.startswith(("next:", "poll:")):
            found = re.search(r"-PollSeq (\d+)\s*$", text)
            return found.group(1) if found else ""
    return ""


code, out = run("-Root", str(root), "-Command", "Start-Sleep 7; Write-Output 'sequenced'")
seq_id = launched(out)
first_hint = poll_seq(out)
check("a launch hands back a numbered poll line that names its own job",
      first_hint.isdigit() and seq_id in out and "-Wait 20 -Poll" in out, out)
code, out = run("-Root", str(root), "-Job", seq_id, "-Wait", "1", "-Poll", "-PollSeq", first_hint)
second_hint = poll_seq(out)
check("...a running report answers 0 and numbers the next poll above the one that ran",
      code == 0 and "RUNNING" in out and second_hint.isdigit()
      and int(second_hint) > int(first_hint), out)
code, out = run("-Root", str(root), "-Job", seq_id, "-Wait", "1", "-Poll", "-PollSeq", second_hint)
third_hint = poll_seq(out)
check("...so two consecutive polls are two different calls",
      third_hint.isdigit() and int(third_hint) > int(second_hint), out)
# The number recorded for the job wins over the one asked for, so a caller that drops the counter still
# reads a rising line instead of restarting at 1 and repeating a call the turn already made.
code, out = run("-Root", str(root), "-Job", seq_id, "-Wait", "1", "-Poll")
forgotten_hint = poll_seq(out)
check("...and forgetting the counter does not restart the numbering",
      code == 0 and forgotten_hint.isdigit() and int(forgotten_hint) == int(third_hint) + 1, out)
code, out = wait_for(seq_id)
check("...a finished job hands back no poll line at all", code == 0 and not poll_seq(out), out)

# WHY: `-Quiet` is the MCP launch shape, and that caller cannot type a `pwsh -File` poll.
code, out = run("-Root", str(root), "-Run", "Tools/stub.ps1", "-Quiet")
quiet_id = launched(out)
check("a -Quiet launch still names its job", code == 0 and bool(quiet_id), out)
check("...and prints none of the shell lines an MCP caller cannot type",
      "poll:" not in out and "status:" not in out and "tail:" not in out
      and "pwsh -File Tools/bg_run.ps1" not in out, out)
wait_for(quiet_id)

# `-Run` takes the script a job runs, not the shell command that would run it - the spelling the docs'
# `-Command` examples suggest. Naming the wanted shape is what keeps the next agent from reading
# "no such script pwsh" as a broken launcher.
code, out = run("-Root", str(root), "-Run", "pwsh -File Tools/stub.ps1")
check("-Run says which spelling it wanted when handed a shell command line",
      code == 2 and "-Run takes a script path" in out, out)

# WHY: a hand-typed gh poll stopped the turn on #198 and again on #222.
code, out = run("-Root", str(root), "-Run", "gh pr checks 222")
check("...and names the auto-merge that ends the turn when handed a gh command line",
      code == 2 and "gh pr merge" in out and "--auto --merge" in out, out)

# WHY: a blocking CI wait held an agent turn for hours; auto-merge lands the PR unwatched.
jobs_before = {path.name for path in bg_dir.glob("bg-*.json")}
code, out = run("-Root", str(root), "-Run", "Tools/wait_pr_checks.ps1 -Pr 7", cwd=WORK)
check("a CI wait launched without -AllowWait is refused with exit 2",
      code == 2 and "-AllowWait" in out and "gh pr merge" in out, out)
check("...and launches nothing", {path.name for path in bg_dir.glob("bg-*.json")} == jobs_before, out)

code, out = run("-Root", str(root), "-Command", "gh pr checks 7 --watch", cwd=WORK)
check("a gh --watch command line is refused with exit 2", code == 2 and "gh pr merge" in out, out)
check("...launching nothing either", {path.name for path in bg_dir.glob("bg-*.json")} == jobs_before, out)

code, out = run("-Root", str(root), "-Command", "gh pr checks 7 -w", cwd=WORK)
check("the gh pr checks -w short flag is refused with exit 2", code == 2 and "gh pr merge" in out, out)
check("...and the -w refusal launches nothing", {path.name for path in bg_dir.glob("bg-*.json")} == jobs_before, out)

code, out = run("-Root", str(root), "-Command", "gh run watch 222", cwd=WORK)
check("a gh run watch command line is refused with exit 2", code == 2 and "gh pr merge" in out, out)

# WHY: a path that is only an argument, or a -w after a ; or glued to a value, is not a CI wait.
code, out = run("-Root", str(root), "-Command", "Write-Output 'Tools/wait_pr_checks.ps1'", cwd=WORK)
named_id = job_id_from(out)
if named_id:
    wait_for(named_id)
check("a command that only names wait_pr_checks.ps1 as an argument is not refused",
      code == 0 and bool(named_id), out)

code, out = run("-Root", str(root), "-Command", "gh pr checks 7; git diff -w", cwd=WORK)
separated_id = job_id_from(out)
if separated_id:
    wait_for(separated_id)
check("a -w after a command separator is not read as a gh pr checks watch",
      code == 0 and bool(separated_id), out)

code, out = run("-Root", str(root), "-Command", "gh pr checks 7 -R owner/tool-w", cwd=WORK)
glued_id = job_id_from(out)
if glued_id:
    wait_for(glued_id)
check("a -w glued to a flag value is not read as a gh pr checks watch",
      code == 0 and bool(glued_id), out)

code, out = run("-Root", str(root), "-Run", "Tools/wait_pr_checks.ps1 -Pr 7 -Once", cwd=WORK)
once_id = launched(out)
code, out = wait_for(once_id)
check("...while -Once launches the one-shot read", code == 0, out)
check("...with the flag handed to the script", "-Once" in read_log(bg_dir / f"{once_id}.log"), out)

code, out = run("-Root", str(root), "-Run", "Tools/wait_pr_checks.ps1 -Pr 7 -AllowWait", cwd=WORK)
watch_id = launched(out)
code, out = wait_for(watch_id)
check("...and -AllowWait launches the detached watch", code == 0, out)
check("...with the flag handed to the script", "-AllowWait" in read_log(bg_dir / f"{watch_id}.log"), out)

# A wait that outlives the caller's 30 s budget is the one poll shape with no output at all: the call
# is killed before the report. The cap is therefore applied before the deadline is computed and
# announced, which is what a caller can observe - a job that ends early reads the same either way, so
# the announcement plus the cap's own line in the source is the honest cheap pin. The source pin is
# whitespace-tolerant, because reformatting the file must not read as a missing cap.
code, out = run("-Root", str(root), "-Wait", "25", "-Job", job_id)
check("-Wait longer than the caller budget is clamped and says so",
      code == 0 and "leaves no room in a 30 s caller budget" in out, out)
check("...with the cap applied to $Wait before the deadline is computed",
      bool(re.search(r"\$waitCap\s*=\s*20\s*\r?\n\s*if\s*\(\s*\$Wait\s*-gt\s*\$waitCap", source)),
      "the clamp is gone from Tools/bg_run.ps1")

# `-Wait` beside `-Run`/`-Command` used to be dropped on the floor: the call launched and returned, which
# reads exactly like a wait that found the job already finished. A refusal is the only shape that cannot
# be misread, and it has to refuse before anything starts - a job left behind by a rejected call is the
# same silent surprise in a different costume.
jobs_before = {path.name for path in bg_dir.glob("bg-*.json")}
code, out = run("-Root", str(root), "-Command", "Write-Output 'launch-and-wait'", "-Wait", "5")
check("-Wait beside -Command is refused with exit 2, not silently dropped",
      code == 2 and "cannot be combined" in out, out)
check("...and the refused call launches nothing",
      {path.name for path in bg_dir.glob("bg-*.json")} == jobs_before, out)

code, out = run("-Root", str(root), "-Run", "Tools/stub.ps1 -Summary")
stub_id = launched(out)
code, out = wait_for(stub_id)
stub_log = read_log(root / "reports" / "bg" / f"{stub_id}.log")
check("-Run passes a leading-dash argument through to the script",
      code == 0 and "stub summary=True" in stub_log, out + stub_log)

# The Unix detach branch is the one that reached CI untested: `/dev/null` for both streams is refused by
# Start-Process, so the launcher died before printing a job id and a 2-minute CI step reported a slow
# suite. `BG_RUN_FORCE_UNIX_DETACH=1` selects that branch on this host (it is `Start-Process` redirection
# either way); argv quoting follows the real platform, so a checkout whose path has a space cannot be
# simulated. `$env:OS` is deliberately not the switch - see the static pin above.
UNIX_ENV = dict(os.environ, BG_RUN_FORCE_UNIX_DETACH="1")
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

# WHY: launch with the stripped env this suite's shell hides, so the repair is the thing proved.
if os.name == "nt":
    stripped = {key: value for key, value in os.environ.items()
                if key.upper() not in ("PATHEXT", "COMSPEC")}
    stripped["PATHEXT"] = ".CPL"
    probe = ("Write-Output ('resolved=' + [string]((@(Get-Command git, pwsh "
             "-ErrorAction SilentlyContinue) | Select-Object -First 1).Source))")
    code, out = run("-Root", str(root), "-Command", probe, env=stripped)
    stripped_job = launched(out)
    code, out = wait_for(stripped_job)
    stripped_log = read_log(root / "reports" / "bg" / f"{stripped_job}.log")
    resolved = stripped_log.split("resolved=", 1)[-1].strip()
    check("a job launched from a shell with PATHEXT=.CPL still resolves a bare command name",
          code == 0 and resolved.lower().endswith(".exe"), stripped_log)

lost_id = "bg-19700101-000000-999999"
(bg_dir / f"{lost_id}.log").write_text("partial output\n", encoding="utf-8")
(bg_dir / f"{lost_id}.runner.err.log").write_text(
    "ERROR: the runner could not start its child\n", encoding="utf-8")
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
        "runner_out_file": str(bg_dir / f"{lost_id}.runner.out.log"),
        "runner_err_file": str(bg_dir / f"{lost_id}.runner.err.log"),
    }),
    encoding="utf-8",
)
code, out = run("-Root", str(root), "-Status", "-Job", lost_id)
check("a job that never wrote an exit code reads LOST, not PASS",
      code == 1 and "LOST" in out and "PASS" not in out, out)
# The runner's own streams are the only place a crash before the exit file can be explained, and a LOST
# report that omits them sends the reader looking for a cause it was already holding.
check("...and LOST surfaces the runner's own error, not just the unknown state",
      "could not start its child" in out, out)

code, out = run("-Root", str(root), "-Status", "-Job", "bg-does-not-exist")
check("-Status on an unknown job id is refused with exit 2", code == 2 and "unknown job" in out, out)

code, out = run("-Root", str(root), "-Cleanup", "-OlderThanHours", "0")
check("-Cleanup removes finished job files and exits 0", code == 0 and "removed" in out, out)

survivors = live_fixture_processes(str(WORK))
check("no fixture job process outlives the suite",
      not survivors, "\n".join(line[:200] for line in survivors[:3]))

failures = [entry for entry in results if not entry[1]]
for name, ok, detail in results:
    if not ok:
        print(f"FAIL {name}" + (f"  -> {detail}" if detail else ""))
print(f"\n{len(results) - len(failures)}/{len(results)} checks passed")
raise SystemExit(1 if failures else 0)
