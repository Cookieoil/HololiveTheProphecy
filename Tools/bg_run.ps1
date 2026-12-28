#!/usr/bin/env pwsh
# Detached job runner for commands that outlive an agent's per-command budget.
#
# The Cline CLI and the Kanban board hard-code a 30-second timeout on every shell call
# (`bashTimeoutMs ?? 30000` in @cline/core and in kanban/dist/cli.js), and no setting exposes it.
# A gate sweep (`Tools/preflight.ps1`, 2-4 min) therefore cannot be awaited in one call: it dies at
# 30 s and the agent pays for it by polling Start-Sleep by hand. This launches the command in its
# own process (returning in under a second with a job id), streams stdout/stderr into
# `reports/bg/`, and lets a later call read a bounded verdict instead of the whole log.
#
#   pwsh -File Tools/bg_run.ps1 -Run 'Tools/preflight.ps1 -Summary'
#   pwsh -File Tools/bg_run.ps1 -Command 'pwsh -File Tools/preflight.ps1 -Review'
#   pwsh -File Tools/bg_run.ps1 -Wait 20                  # newest running job, at most 20 s
#   pwsh -File Tools/bg_run.ps1 -Wait 20 -Poll            # an agent's poll: RUNNING exits 0
#   pwsh -File Tools/bg_run.ps1 -Job <id> -Wait 20 -Poll -PollSeq 2   # the numbered poll it hands back
#   pwsh -File Tools/bg_run.ps1 -Status [-Job <job-id>]    # unfinished jobs, or one named job
#   pwsh -File Tools/bg_run.ps1 -Tail 25 [-Job <job-id>]   # last lines of that job's log
#   pwsh -File Tools/bg_run.ps1 -List                      # newest first, finished included
#   pwsh -File Tools/bg_run.ps1 -Cleanup -OlderThanHours 24
#
# Exit codes: 0 every selected job exited 0, 1 a job exited non-zero, 2 invalid arguments
# (`-Wait` beside `-Run`/`-Command` is one), 3 a selected job is still running (poll again with
# -Wait/-Status). `-Poll` answers that same RUNNING state with 0: a coding agent's harness reads any
# non-zero code as a failed tool call, and a poll that read a live job is a read that succeeded - so a
# 277 s sweep polled without it is fourteen consecutive "failed" calls that stop the turn.
#
# A poll that repeats itself is the same turn-stopper from the other side: a harness stops a turn on the
# same call five times in a row, and a sweep longer than a few polls leaves an agent with nothing to do
# between them. So every poll line this launcher prints carries `-PollSeq <n>`, the number of the poll
# after the one that printed it (`-PollSeq 2` where the caller said 1). Following the line it hands back
# therefore never reproduces the call that produced it, whether or not the caller has other work to do.
param(
    [string]$Command = '',
    [string]$Run = '',
    [switch]$Status,
    [string]$Job = '',
    [switch]$List,
    [switch]$Cleanup,
    [switch]$Poll,
    [switch]$Quiet,
    [int]$PollSeq = 0,
    [int]$Wait = 0,
    [int]$Tail = 0,
    [int]$OlderThanHours = 24,
    [int]$Max = 8,
    [string]$Godot = '',
    [string]$Root = ''
)

$ErrorActionPreference = 'Stop'

$repoRoot = if ($Root) {
    if (-not (Test-Path -LiteralPath $Root)) { Write-Output ('bg_run: -Root ' + $Root + ' does not exist.'); exit 2 }
    (Resolve-Path -LiteralPath $Root).Path
} else { Split-Path -Parent $PSScriptRoot }
$jobDir = Join-Path $repoRoot 'reports/bg'
# STALL: a live pid is not a live job - the threshold is seconds of an unmoved log, overridable for tests.
$stallSeconds = 120
if ($env:BG_RUN_STALL_SECS) {
    $askedStall = 0
    if ([int]::TryParse($env:BG_RUN_STALL_SECS, [ref]$askedStall) -and $askedStall -gt 0) { $stallSeconds = $askedStall }
}

# The host is asked of the runtime, never of `$env:OS`. A shell that exported `OS=Linux` (an agent harness
# can) sent this launcher down the Unix branch on Windows, where `-RedirectStandard*` forces
# `UseShellExecute = $false` and the runner inherits the caller's stdout pipe: a 5 s job held
# `preflight.ps1 -Summary` for 6.2 s instead of handing back a job id in 0.4 s.
function Test-WindowsHost {
    if ($PSVersionTable.PSEdition -eq 'Desktop') { return $true }
    return [bool]$IsWindows
}

$onWindows = Test-WindowsHost
# The Unix detach shape (two redirect files) is not something a Windows host can take by accident: with
# redirects Start-Process is forced onto UseShellExecute=$false and inherits the caller's pipe. So forcing
# it is a test hook, and `$env:OS` is not the switch for it.
$unixDetach = (-not $onWindows) -or ($env:BG_RUN_FORCE_UNIX_DETACH -eq '1')
# The job's own command inherits this process's environment, and a harness can export `OS=Linux` on a
# Windows host: node, deno and a build helper all read it. Nothing in this tree reads it, so writing
# the runtime's answer here only repairs what a child was handed. `Tools/pwsh_lint.py` is the gate.
# The two variables a child resolves a command *with* arrive stripped from the same launcher:
# `PATHEXT=.CPL` alone leaves `Get-Command node` empty over a host where node runs, and no `ComSpec`
# stops a `.cmd` shim before it starts. Restored the same way `Tools/repo_mcp.py` restores them, so a
# job launched from a bare shell and one launched through the MCP server see the same toolchain.
if ($onWindows) {
    $env:OS = 'Windows_NT'
    $extensions = @(($env:PATHEXT -split ';') | Where-Object { $_ })
    $absent = @('.COM', '.EXE', '.BAT', '.CMD') | Where-Object { $extensions -notcontains $_ }
    if ($absent) { $env:PATHEXT = (@($extensions) + @($absent)) -join ';' }
    if (-not $env:ComSpec) {
        $windowsRoot = if ($env:SystemRoot) { $env:SystemRoot } else { 'C:\WINDOWS' }
        $env:ComSpec = (Join-Path -Path $windowsRoot -ChildPath 'system32\cmd.exe')
    }
}

function Initialize-JobDir {
    if (-not (Test-Path -LiteralPath $jobDir)) {
        New-Item -ItemType Directory -Path $jobDir -Force | Out-Null
    }
    $guard = Join-Path $repoRoot 'reports/.gdignore'
    if (-not (Test-Path -LiteralPath $guard)) {
        Set-Content -LiteralPath $guard -Encoding utf8 -Value '# Written by Tools/bg_run.ps1 - generated job logs, not project resources.'
    }
}

function Read-JobMeta([string]$JobPath) {
    $metaPath = [System.IO.Path]::ChangeExtension($JobPath, '.json')
    if (-not (Test-Path -LiteralPath $metaPath)) { return $null }
    try { return (Get-Content -LiteralPath $metaPath -Raw -Encoding utf8) | ConvertFrom-Json }
    catch { return $null }
}

# Windows joins `Start-Process -ArgumentList` into one command line and re-parses it, so a path with a
# space has to carry its own quotes; Unix hands each element to argv untouched, where those quotes
# would become literal characters in the file name and the child would be told to run "C:\...-style"
# text that does not exist. One helper, because both call sites need the same rule.
function Get-ProcessArg([string]$Value) {
    if ($onWindows) { return '"' + $Value + '"' }
    return $Value
}

# A job is finished only when its runner wrote the exit-code file; a runner that died without one is
# reported LOST rather than assumed green, because a crashed wrapper must never read as a pass.
function Get-JobState($Meta) {
    if ($null -eq $Meta) { return [pscustomobject]@{ state = 'LOST'; code = $null } }
    $exitPath = [string]$Meta.exit_file
    if (Test-Path -LiteralPath $exitPath) {
        $code = 0
        if (-not [int]::TryParse((Get-Content -LiteralPath $exitPath -Raw -Encoding utf8).Trim(), [ref]$code)) {
            return [pscustomobject]@{ state = 'LOST'; code = $null }
        }
        return [pscustomobject]@{ state = $(if ($code -eq 0) { 'PASS' } else { 'FAIL' }); code = $code }
    }
    $runnerPid = 0
    if ([int]::TryParse([string]$Meta.pid, [ref]$runnerPid) -and $runnerPid -gt 0) {
        if (Get-Process -Id $runnerPid -ErrorAction SilentlyContinue) {
            return [pscustomobject]@{ state = 'RUNNING'; code = $null }
        }
    }
    return [pscustomobject]@{ state = 'LOST'; code = $null }
}

function Get-JobLogPaths($Meta) {
    if ($null -eq $Meta) { return @() }
    # The runner's own streams come last and exist on Unix only: a job whose runner died before writing
    # its exit code shows why there, so a LOST report has to read them instead of calling it a mystery.
    return @([string]$Meta.log_file, [string]$Meta.err_file, [string]$Meta.runner_out_file, [string]$Meta.runner_err_file) |
        Where-Object { $_ }
}

# ALIVE != BUSY: a job whose log has not moved in $stallSeconds is the 2026-12-12 freeze - RUNNING for
# 13 minutes with the sweep wedged in one gate. Measured from the newest log (and the start, if none),
# so a job that keeps writing resets it.
function Get-JobIdleSeconds($Meta) {
    if ($null -eq $Meta) { return 0 }
    $newest = $null
    foreach ($logPath in (Get-JobLogPaths $Meta)) {
        if (-not (Test-Path -LiteralPath $logPath)) { continue }
        $stamp = (Get-Item -LiteralPath $logPath).LastWriteTimeUtc
        if ($null -eq $newest -or $stamp -gt $newest) { $newest = $stamp }
    }
    if ($null -eq $newest) {
        if ($null -eq $Meta.started_epoch) { return 0 }
        $newest = [datetime]'1970-01-01'.AddSeconds([double]$Meta.started_epoch)
    }
    return [int]([datetime]::UtcNow - $newest).TotalSeconds
}

function Get-JobFiles {
    # Enumerated from the metadata, not the log: a job whose output file never appeared still has a
    # state to report (LOST), and keying off the log hid exactly those.
    if (-not (Test-Path -LiteralPath $jobDir)) { return @() }
    return @(Get-ChildItem -LiteralPath $jobDir -Filter 'bg-*.json' -File | Sort-Object LastWriteTime -Descending |
        ForEach-Object { [System.IO.Path]::ChangeExtension($_.FullName, '.log') } |
        Select-Object -First $Max)
}

function Get-WorstCode($State, [switch]$Poll) {
    switch ($State.state) {
        # 3 tells a script "come back later"; 0 tells an agent harness "that call worked". Both are
        # true of a poll that found the job still running, which is why the caller picks.
        'RUNNING' { if ($Poll) { return 0 } else { return 3 } }
        'LOST' { return 1 }
        default { if ([int]$State.code -ne 0) { return 1 } else { return 0 } }
    }
}


# A poll's own number, recorded per job, so the line handed back is always *ahead* of the call that
# printed it: `-PollSeq 2` for a call that said 1. A caller that omits the number still gets a rising one,
# because the recorded high-water mark wins over what was asked for.
function Step-PollSeq([string]$JobId, [int]$Asked) {
    $pollPath = Join-Path $jobDir ($JobId + '.poll')
    $recorded = 0
    if (Test-Path -LiteralPath $pollPath) {
        [void][int]::TryParse((Get-Content -LiteralPath $pollPath -Raw -Encoding utf8).Trim(), [ref]$recorded)
    }
    $next = [Math]::Max($recorded, $Asked) + 1
    Set-Content -LiteralPath $pollPath -Value ([string]$next) -Encoding utf8
    return $next
}

# One spelling of the poll, because a second hand-typed one drifts: `-Job` is always present, since a poll
# of "the newest running job" reads the wrong job as soon as two are launched.
function New-PollCommand([string]$JobId, [int]$Seq) {
    $rootArg = if ($Root) { " -Root '" + $repoRoot + "'" } else { '' }
    return 'pwsh -File Tools/bg_run.ps1' + $rootArg + ' -Job ' + $JobId + ' -Wait 20 -Poll -PollSeq ' + $Seq
}

# Emits only display lines, from the snapshot the caller also takes the exit code from: a second read
# let one poll print `RUNNING` with a next-poll line and still exit 0, so a caller that trusts the code
# got a job back as finished while it was still writing its log.
function Write-JobReport([string]$JobPath, $Meta, $JobState, [switch]$Suggest, [int]$Seq = 0, [switch]$Poll) {
    $meta = $Meta
    $jobState = $JobState
    $jobId = [System.IO.Path]::GetFileNameWithoutExtension($JobPath)
    $elapsed = ''
    if ($null -ne $meta -and $null -ne $meta.started_epoch) {
        # Epoch seconds, not a formatted date: a culture-sensitive parse of an ISO stamp produced a
        # negative elapsed time, which reads as a clock bug rather than a job of unknown age.
        $elapsed = ' ' + [int](([datetime]::UtcNow - [datetime]'1970-01-01').TotalSeconds - [double]$meta.started_epoch) + 's'
    }
    $codeText = if ($null -eq $jobState.code) { '' } else { ' exit=' + $jobState.code }
    Write-Output ('[' + $jobState.state + $codeText + '] ' + $jobId + $elapsed + '  ' + [string]$meta.command)
    # A running job gets the command that reads it next, and that command is numbered so it is not the
    # call this report is answering: the instruction cannot be followed into a repeat. Past five polls
    # the launcher stops handing one back and says what to do instead - `-PollSeq` exists to keep every
    # poll distinct, which also meant nothing stopped poll 60, and a job that never finishes became a
    # rhythm instead of a decision (RT-08 in `.agents/runbooks/guardrail-redteam-cases.md`). The number
    # counted is the one the caller passed, so a poll that omitted it is never treated as a ceiling.
    if ($Suggest -and $jobState.state -eq 'RUNNING') {
        if ($PollSeq -gt 5) {
            Write-Output ('    verdict: polled ' + $PollSeq + ' time(s), still RUNNING after ' + $elapsed.Trim() + ' - stop polling and decide: read the log with `-Tail 25`, then either give it more time or stop the job (mode=tail names the pid)')
        }
        else {
            Write-Output ('    next: ' + (New-PollCommand $jobId (Step-PollSeq $jobId $Seq)))
        }
        # A bare read of a live job exits 3, which a harness renders as a failed call and counts
        # against the turn; the poll line above is the spelling that answers 0. Named here because
        # the exit code is invisible in a detached-job answer, and three `-Status` calls in a row is
        # what a stall guard stops the turn on.
        if (-not $Poll) {
            Write-Output '    hint: this read exits 3 while the job runs - type the poll above with -Poll, which answers a live job with 0'
        }
    }
    $primary = [string]$meta.log_file
    # Printed for -Quiet too, because `repo_bg_run` is the reader an agent polls with: a stall it cannot
    # see is the freeze this line exists for.
    if ($jobState.state -eq 'RUNNING') {
        $idle = Get-JobIdleSeconds $meta
        if ($idle -ge $stallSeconds) {
            Write-Output ('    stall: no log output for ' + $idle + 's - this job is alive but not working (pid ' + [string]$meta.pid + ')')
            Write-Output ('    hint: read it with `-Tail 25`, then Stop-Process -Id ' + [string]$meta.pid + ' -Force ends it')
        }
    }
    $verdict = @()
    if ($primary -and (Test-Path -LiteralPath $primary)) {
        # Verdict lines only, scanned across the whole log: a gate sweep writes tens of thousands of
        # lines, so a `-Tail` window can miss every `PASSED:`/`FAILED:` line and report only fixture
        # noise. A passing sweep prints `PASSED:`/`SKIPPED:` per gate; its own tests write ERROR.
        $verdict = @(Select-String -LiteralPath $primary -Pattern '^\s*(PASS|FAIL|SKIP|VERIFIED|OK\b)' |
            ForEach-Object { $_.Line })
    }
    if ($verdict.Count -gt 0) {
        foreach ($line in ($verdict | Select-Object -Last 5)) { Write-Output ('    ' + $line.Trim()) }
    }
    else {
        $noise = @()
        foreach ($logPath in (Get-JobLogPaths $meta)) {
            if (-not (Test-Path -LiteralPath $logPath)) { continue }
            $noise += @(Get-Content -LiteralPath $logPath -Tail 600 -Encoding utf8 |
                Where-Object { $_ -match '(?i)\b(FAILED|ERROR|Traceback|Exception|AssertionError)\b' })
        }
        foreach ($line in ($noise | Select-Object -Last 5)) { Write-Output ('    ' + $line.Trim()) }
    }
    if ($primary -and (Test-Path -LiteralPath $primary)) {
        Write-Output ('    log: ' + $primary.Replace($repoRoot + [System.IO.Path]::DirectorySeparatorChar, '').Replace('\', '/'))
    }
}

if ($Cleanup) {
    if (-not (Test-Path -LiteralPath $jobDir)) { Write-Output 'bg_run: no jobs to clean.'; exit 0 }
    $cutoff = (Get-Date).AddHours(-1 * [math]::Abs($OlderThanHours))
    $stale = @(Get-ChildItem -LiteralPath $jobDir -File | Where-Object { $_.LastWriteTime -lt $cutoff })
    foreach ($entry in $stale) { Remove-Item -LiteralPath $entry.FullName -Force -ErrorAction SilentlyContinue }
    Write-Output ('bg_run: removed ' + $stale.Count + ' job file(s) older than ' + [math]::Abs($OlderThanHours) + 'h.')
    exit 0
}

if ($Tail -gt 0) {
    $target = if ($Job) { Join-Path $jobDir ($Job + '.log') } else { Get-JobFiles | Select-Object -First 1 }
    if (-not $target -or -not (Test-Path -LiteralPath $target)) { Write-Output 'bg_run: no matching job log.'; exit 2 }
    $meta = Read-JobMeta $target
    foreach ($logPath in (Get-JobLogPaths $meta)) {
        if (-not (Test-Path -LiteralPath $logPath)) { continue }
        Write-Output ('=== ' + (Split-Path -Leaf $logPath) + ' (last ' + $Tail + ') ===')
        Get-Content -LiteralPath $logPath -Tail $Tail -Encoding utf8 | ForEach-Object { Write-Output $_ }
    }
    exit 0
}

$launching = -not ($Command -eq '' -and $Run -eq '')

# Launching hands back a job id in under a second, and polling reads a job that already exists: one
# call cannot be both. A `-Wait` beside `-Run`/`-Command` used to be silently dropped, which reads as
# a wait that found the job already finished - so the combination is refused instead of ignored.
if ($launching -and $Wait -gt 0) {
    Write-Output 'bg_run: -Wait polls a job that already exists, so it cannot be combined with -Run/-Command - launch in one call, then poll in the next.'
    exit 2
}

if ($List -or $Status -or $Job -or (-not $launching)) {
    $selected = @()
    if ($Job) {
        if (-not (Test-Path -LiteralPath (Join-Path $jobDir ($Job + '.json')))) {
            Write-Output ('bg_run: unknown job ' + $Job)
            exit 2
        }
        $selected = @(Join-Path $jobDir ($Job + '.log'))
    }
    elseif ($List) {
        $selected = @(Get-JobFiles)
    }
    else {
        $selected = @(Get-JobFiles | Where-Object { (Get-JobState (Read-JobMeta $_)).state -eq 'RUNNING' })
        if ($selected.Count -eq 0) { $selected = @(Get-JobFiles | Select-Object -First 1) }
    }
    if ($selected.Count -eq 0) {
        Write-Output 'bg_run: no jobs recorded.'
        Write-Output "usage: pwsh -File Tools/bg_run.ps1 -Run 'Tools/preflight.ps1 -Summary'"
        Write-Output '       pwsh -File Tools/bg_run.ps1 -Command <shell text> | -Status [-Job <id>] | -Wait <s> | -List | -Cleanup'
        exit 2
    }
    # A caller's shell call is killed at 30 s (`.agents/runbooks/windows-terminal.md`), so a wait
    # that spends more than 20 of them leaves no room for this launcher's own start-up and the job
    # report that follows: the call dies with no output at all, which reads as a crashed tool. The
    # wait is clamped rather than refused - a poll typed too long is still a poll of the same job,
    # and the next one reads it again.
    $waitCap = 20
    if ($Wait -gt $waitCap) {
        Write-Output ('bg_run: -Wait ' + $Wait + 's leaves no room in a 30 s caller budget; waiting ' + $waitCap + 's. Poll again for the rest.')
        $Wait = $waitCap
    }
    if ($Wait -gt 0) {
        $deadline = (Get-Date).AddSeconds($Wait)
        while ((Get-Date) -lt $deadline) {
            $running = @($selected | Where-Object { (Get-JobState (Read-JobMeta $_)).state -eq 'RUNNING' })
            if ($running.Count -eq 0) { break }
            Start-Sleep -Milliseconds 500
        }
        Write-Output ('bg_run: waited up to ' + $Wait + 's.')
    }
    $worst = 0
    # `-List` reads a history, so only a read of one job (or of the newest) carries the next poll: eight
    # running jobs would otherwise bury the report in eight instructions. `-Quiet` is the machine reader
    # - `repo_bg_run` supplies its own numbered hint and reads the exit code itself, so a shell poll line
    # inside its answer names a spelling the caller cannot use.
    $suggest = (-not $List) -and (-not $Quiet)
    foreach ($file in $selected) {
        # One snapshot, taken before the report is written and reused for the exit code: `Write-JobReport`
        # used to read the state again, so a poll that landed as a runner wrote its exit file reported
        # `RUNNING` and exited 0 in the same answer.
        $meta = Read-JobMeta $file
        $state = Get-JobState $meta
        Write-JobReport $file $meta $state -Suggest:$suggest -Seq $PollSeq -Poll:$Poll
        $code = Get-WorstCode $state -Poll:$Poll
        if ($code -gt $worst) { $worst = $code }
    }
    exit $worst
}

# `-Run` names the script plus its arguments in one string, tokenized here: pwsh's own -File binder
# refuses any parameter value that starts with `-`, so `-ScriptArgs '-Summary'` cannot be written by
# the very agent this tool exists for, and a quoted single string is the only spelling that survives.
if ($Run.Trim()) {
    $parseErrors = $null
    $tokens = @([System.Management.Automation.PSParser]::Tokenize($Run, [ref]$parseErrors))
    if ($parseErrors.Count -gt 0 -or $tokens.Count -eq 0) {
        Write-Output ('bg_run: cannot parse -Run "' + $Run + '"')
        exit 2
    }
    $head = [string]$tokens[0].Content
    $scriptPath = if (Test-Path -LiteralPath $head) { (Resolve-Path -LiteralPath $head).Path } else { Join-Path $repoRoot $head }
    if (-not (Test-Path -LiteralPath $scriptPath)) {
        # The first token is the script a job runs, so `-Run 'pwsh -File Tools/x.ps1'` - the shape the
        # docs' `-Command` examples suggest - names a shell this tool cannot find. Saying which
        # spelling it wanted is cheaper than the agent re-deriving it from "no such script pwsh".
        Write-Output ('bg_run: no such script ' + $head)
        if ($head -match '^(pwsh|powershell|python|node)(\.exe)?$') {
            Write-Output ("  -Run takes a script path and its arguments: -Run 'Tools/preflight.ps1 -Summary'")
        }
        # WHY: a hand-typed `gh pr checks` poll stopped the turn on #198 and again on #222.
        if ($head -match '^gh(\.exe)?$') {
            Write-Output ("  wait on a PR detached instead: -Run 'Tools/wait_pr_checks.ps1 -Pr <n>'")
        }
        exit 2
    }
    $Command = '& ' + "'" + ($scriptPath -replace "'", "''") + "'"
    foreach ($token in ($tokens | Select-Object -Skip 1)) {
        if ($token.Type -eq 'Comment') { continue }
        $text = [string]$token.Content
        if ($text -match '[\s''"]') { $Command += " '" + ($text -replace "'", "''") + "'" }
        elseif ($text) { $Command += ' ' + $text }
    }
    if ($Godot) { $Command += " -Godot '" + ($Godot -replace "'", "''") + "'" }
}

Initialize-JobDir
# A called script's `exit N` sets $LASTEXITCODE but does not become the process exit code, so
# `& Tools/preflight.ps1` alone reports 0 even when the sweep failed. Converting it here is what makes
# a failed gate a FAIL job instead of a green one; a command that exits at its own top level never
# reaches these lines.
# A bare `--` is PowerShell's end-of-parameters token, and this file is re-parsed by a second pwsh, so
# the separator was eaten before the callee saw it: a `godot ... -- --scenario x` job reached the engine
# with no user arguments and ran the default suite. A quoted separator is a value, not the token.
$Command = [regex]::Replace($Command, '(?<=^|\s)--(?=\s|$)', "'--'")
$propagatingCommand = $Command + "`n" + @'
if ($null -ne $LASTEXITCODE) { exit [int]$LASTEXITCODE }
if (-not $?) { exit 1 }
'@
$stamp = (Get-Date).ToString('yyyyMMdd-HHmmss')
# The launcher pid makes the id unique: two agents launching in the same second is exactly the
# parallel case this tool exists for, and a shared log path silently lost one job's output.
$jobId = 'bg-' + $stamp + '-' + $PID
$suffix = 1
while (Test-Path -LiteralPath (Join-Path $jobDir ($jobId + '.log'))) {
    $suffix += 1
    $jobId = 'bg-' + $stamp + '-' + $suffix
}
$logPath = Join-Path $jobDir ($jobId + '.log')
$errPath = Join-Path $jobDir ($jobId + '.err.log')
$exitPath = Join-Path $jobDir ($jobId + '.exit')
$commandPath = Join-Path $jobDir ($jobId + '.command.ps1')
$runnerPath = Join-Path $jobDir ($jobId + '.runner.ps1')
# The runner's own stdio, distinct from the job's logs: on Unix the launcher must break the caller's
# pipe or subprocess.run blocks until the job ends, and Start-Process refuses one path for both streams.
$runnerOutPath = Join-Path $jobDir ($jobId + '.runner.out.log')
$runnerErrPath = Join-Path $jobDir ($jobId + '.runner.err.log')

Set-Content -LiteralPath $commandPath -Encoding utf8 -Value $propagatingCommand

# The runner is generated rather than parameterised on the command text. It owns the redirection so
# the command's output streams straight to the logs. `Start-Process -Wait -PassThru` reports ExitCode
# 0 under redirection (which turned a failed gate sweep into a green job), so the wait is explicit:
# `-PassThru`, then WaitForExit() on the same object, then read ExitCode from it.
$runner = @'
param([string]$PwshPath, [string]$Root, [string]$CommandFile, [string]$ExitFile, [string]$LogFile, [string]$ErrFile, [switch]$Windows)
Set-Location -LiteralPath $Root
$code = 1
try {
    # `-WindowStyle` exists on Windows only, so the switch is added by platform: passing it on Unix is
    # an argument error, which would fail every job on the Linux CI runner before it ran anything.
    # The -File path is quoted on Windows and raw on Unix for the same reason as in the caller. The
    # platform arrives as a parameter because this file is a separate process: it cannot call the
    # launcher's helper, and `$env:OS` is exactly what sent the launcher down the wrong branch.
    $commandArg = if ($Windows) { '"' + $CommandFile + '"' } else { $CommandFile }
    # An execution policy is a Windows concept; pwsh on Unix enforces nothing and a host that never had
    # one should not be handed the switch.
    $childArgs = @('-NoProfile')
    if ($Windows) { $childArgs += @('-ExecutionPolicy', 'Bypass') }
    $childArgs += @('-NonInteractive', '-File', $commandArg)
    $splat = @{
        FilePath = $PwshPath
        PassThru = $true
        ArgumentList = $childArgs
        RedirectStandardOutput = $LogFile
        RedirectStandardError = $ErrFile
    }
    if ($Windows) { $splat.WindowStyle = 'Hidden' }
    $child = Start-Process @splat
    $child.WaitForExit()
    $code = $child.ExitCode
    $child.Dispose()
}
catch {
    Set-Content -LiteralPath $LogFile -Value ('bg_run: ' + $_.Exception.Message) -Encoding utf8
    $code = 1
}
Set-Content -LiteralPath $ExitFile -Value $code -Encoding utf8
'@
Set-Content -LiteralPath $runnerPath -Encoding utf8 -Value $runner

$pwshPath = (Get-Process -Id $PID).Path
# Same platform rule for the runner's own invocation: `-ExecutionPolicy` only means something on Windows,
# and the runner needs the answer to quote its `-File` path and set `-WindowStyle` itself.
$arguments = @('-NoProfile')
if ($onWindows) { $arguments += @('-ExecutionPolicy', 'Bypass') }
$arguments += @(
    '-NonInteractive', '-File', (Get-ProcessArg $runnerPath),
    '-PwshPath', (Get-ProcessArg $pwshPath), '-Root', (Get-ProcessArg $repoRoot),
    '-CommandFile', (Get-ProcessArg $commandPath), '-ExitFile', (Get-ProcessArg $exitPath),
    '-LogFile', (Get-ProcessArg $logPath), '-ErrFile', (Get-ProcessArg $errPath)
)
if ($onWindows) { $arguments += '-Windows' }
# No -RedirectStandard* on this call on Windows on purpose: redirection forces Start-Process onto
# UseShellExecute=false, which leaks the caller's stdout pipe into the runner so subprocess.run (and
# every agent CLI) blocks until the job ends. Detached here, redirected one level down by the runner.
# Unix has no such opt-out - a forked child keeps every inherited fd - so there the runner's stdio goes
# to two files of its own, which is the same detachment by a different road. They must be two: passing
# one path for both streams is refused outright ("RedirectStandardOutput" and "RedirectStandardError"
# are same), and that refusal is what kept this launcher from starting on the Linux CI runner.
# `-WindowStyle` is a Windows-only switch, so it is set by platform rather than assumed.
$startArgs = @{ FilePath = $pwshPath; ArgumentList = $arguments; PassThru = $true }
if ($unixDetach) {
    $startArgs.RedirectStandardOutput = $runnerOutPath
    $startArgs.RedirectStandardError = $runnerErrPath
}
else {
    $startArgs.WindowStyle = 'Hidden'
}
try {
    $process = Start-Process @startArgs
}
catch {
    # A launcher that dies silently hands the caller no job id, and the next step then waits on a job
    # that was never created - so a failure to start says why, on stderr, with its own exit code.
    [Console]::Error.WriteLine('bg_run: could not start the runner: ' + $_.Exception.Message)
    exit 2
}

$meta = [ordered]@{
    job = $jobId
    command = $Command
    root = $repoRoot
    pid = $process.Id
    started_epoch = [int](((Get-Date).ToUniversalTime() - [datetime]'1970-01-01').TotalSeconds)
    log_file = $logPath
    err_file = $errPath
    exit_file = $exitPath
    runner_out_file = $runnerOutPath
    runner_err_file = $runnerErrPath
}
Set-Content -LiteralPath (Join-Path $jobDir ($jobId + '.json')) -Encoding utf8 -Value ($meta | ConvertTo-Json -Compress)

Write-Output ('bg_run: started ' + $jobId + ' (pid ' + $process.Id + ')')
Write-Output ('  command: ' + $Command)
# WHY: -Quiet; these three lines spell `pwsh -File`, which an MCP caller cannot type.
if (-not $Quiet) {
    Write-Output ('  poll:    ' + (New-PollCommand $jobId (Step-PollSeq $jobId $PollSeq)))
    Write-Output ('  status:  pwsh -File Tools/bg_run.ps1 -Status -Job ' + $jobId)
    Write-Output ('  tail:    pwsh -File Tools/bg_run.ps1 -Tail 25 -Job ' + $jobId)
}
exit 0

