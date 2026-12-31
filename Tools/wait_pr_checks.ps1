#!/usr/bin/env pwsh
# Wait for a pull request's checks without stopping the turn that is waiting for them.
#
# `gh pr checks <n>` exits 8 while any check is still pending, and a coding agent's harness renders
# every non-zero exit as a failed tool call - so a hand-typed poll loop reads as a column of errors
# over a pull request that is fine, and the identical command typed five times in a row is what
# stopped a real turn on one that went green in six minutes. The wait therefore belongs in a
# detached job (`.agents/runbooks/windows-terminal.md`), and this script is that job's payload: it
# polls the machine-readable answer, prints one verdict line in the shape Tools/bg_run.ps1 already
# scans its log for, and exits with a code that tells "green", "red" and "cannot tell" apart.
#
#   pwsh -File Tools/wait_pr_checks.ps1 -Pr 198 -Once      # classify once, no waiting
#   pwsh -File Tools/bg_run.ps1 -Run 'Tools/wait_pr_checks.ps1 -Pr 198 -AllowWait'
#
# Options:
#   -Pr <n>              the pull request to watch (required)
#   -Interval <seconds>  time between polls (default 20; `gh --watch` uses 10)
#   -TimeoutSeconds <n>  give up after this long (default 1800): a stuck runner is a failure, and
#                        `gh pr checks --watch` would otherwise wait for it forever
#   -Once                one classification pass and exit - the inner step, for the work done
#                        between two polls
#   -AllowWait           permit the blocking poll loop, for a detached watch only: without it the
#                        script refuses to wait (exit 2), because an agent turn arms auto-merge
#   -GhPath <path>       the `gh` to run, so the suite can drive a stand-in without a network
#
# Exit codes: 0 every check passed, 1 a check failed (or the wait timed out), 2 the pull request
# could not be read (no `gh`, an answer that is not JSON, an unknown PR) or a wait was refused for
# want of -AllowWait, 3 `-Once` found checks still pending. A pull request with no checks reported
# yet is *pending*: calling that green is the false certificate this whole tool exists to refuse.
param(
    [int]$Pr = 0,
    [int]$Interval = 20,
    [int]$TimeoutSeconds = 1800,
    [switch]$Once,
    [switch]$AllowWait,
    [string]$GhPath = ''
)

$ErrorActionPreference = 'Stop'

# `bucket` is the field the verdict is read from - `gh` categorises every `state` into pass, fail,
# pending, skipping or cancel - while `name` and `link` are what makes a failure actionable.
$JsonFields = 'name,state,bucket,link'

function Write-Usage {
    Write-Output 'wait_pr_checks.ps1: no pull request given.'
    Write-Output 'Usage: pwsh -File Tools/wait_pr_checks.ps1 -Pr <number> [-Once] [-AllowWait] [-Interval <seconds>] [-TimeoutSeconds <n>]'
    Write-Output '  e.g. pwsh -File Tools/wait_pr_checks.ps1 -Pr 198 -Once'
    Write-Output '  a detached watch: pwsh -File Tools/bg_run.ps1 -Run ''Tools/wait_pr_checks.ps1 -Pr 198 -AllowWait'''
}

function Resolve-Gh([string]$Explicit) {
    if ($Explicit) {
        if (-not (Test-Path -LiteralPath $Explicit)) { return '' }
        return (Resolve-Path -LiteralPath $Explicit).Path
    }
    $found = Get-Command gh -ErrorAction SilentlyContinue
    if ($found) { return $found.Source }
    return ''
}

# A pure function over the answer's text, so every direction is pinned by the suite without a
# network: a green set, a failed or cancelled check (both red - a cancelled job proves nothing), a
# pending one, an empty list (a pull request whose workflow has not registered yet), and text that
# is not JSON at all (a missing PR or an expired token, which is neither red nor green).
function Read-CheckAnswer([string]$Text) {
    $verdict = [pscustomobject]@{ State = 'UNREADABLE'; Passing = @(); Pending = @(); Failing = @(); Problem = '' }
    try {
        $parsed = $Text | ConvertFrom-Json -ErrorAction Stop
    }
    catch {
        $verdict.Problem = (@($Text -split "`r?`n" | Where-Object { $_.Trim() }) | Select-Object -First 1)
        if (-not $verdict.Problem) { $verdict.Problem = 'the answer was empty' }
        return $verdict
    }
    $checks = @($parsed | Where-Object { $null -ne $_ })
    if ($checks.Count -eq 0) {
        $verdict.State = 'EMPTY'
        return $verdict
    }
    $verdict.Failing = @($checks | Where-Object { $_.bucket -eq 'fail' -or $_.bucket -eq 'cancel' })
    $verdict.Pending = @($checks | Where-Object { $_.bucket -eq 'pending' })
    $verdict.Passing = @($checks | Where-Object { $_.bucket -eq 'pass' -or $_.bucket -eq 'skipping' })
    $verdict.State = if ($verdict.Failing.Count -gt 0) {
        'FAIL'
    }
    elseif ($verdict.Pending.Count -gt 0) {
        'PENDING'
    }
    else {
        'PASS'
    }
    return $verdict
}

# One `gh pr checks --json` call. The exit code is carried back rather than treated as a failure,
# because `gh` answers a pending set with 8 and that is the state this tool exists to wait through.
function Invoke-CheckQuery([string]$GhExe, [int]$Number) {
    $lines = & $GhExe 'pr' 'checks' ([string]$Number) '--json' $JsonFields 2>&1
    # A native `gh` always sets this; a `.ps1` stand-in in the suite sets it with `exit N`, and a
    # command that touches neither must not inherit the previous call's code.
    $code = $LASTEXITCODE
    if ($null -eq $code) { $code = 0 }
    $text = (@($lines | ForEach-Object { [string]$_ }) -join "`n")
    return [pscustomobject]@{ Text = $text; Code = [int]$code }
}

# The verdict lines are shaped for Tools/bg_run.ps1, which surfaces a log's `PASS`/`FAIL`/`SKIP`
# lines instead of its tail: a detached job's answer is then one line naming the gate that is red,
# not a table nobody reads back.
function Get-VerdictLines($Verdict, [int]$Number) {
    $lines = @()
    switch ($Verdict.State) {
        'PASS' {
            $total = $Verdict.Passing.Count
            $lines += 'PASSED: PR #' + $Number + ' - ' + $total + '/' + $total + ' checks green'
            foreach ($check in $Verdict.Passing) { $lines += '  ok       ' + [string]$check.name }
        }
        'FAIL' {
            $lines += 'FAILED: PR #' + $Number + ' - ' + $Verdict.Failing.Count + ' check(s) not green'
            foreach ($check in $Verdict.Failing) {
                $lines += '  ' + ([string]$check.state).PadRight(9) + [string]$check.name + '  ' + [string]$check.link
            }
            $lines += '  a red check is a root cause: fix it on the branch, never weaken the gate'
        }
        'PENDING' {
            $lines += 'PENDING: PR #' + $Number + ' - ' + $Verdict.Pending.Count + ' check(s) running, ' +
                $Verdict.Passing.Count + ' green'
            foreach ($check in $Verdict.Pending) { $lines += '  ...      ' + [string]$check.name }
        }
        'EMPTY' {
            $lines += 'PENDING: PR #' + $Number + ' - no checks reported yet, so nothing has passed'
        }
        'TIMEOUT' {
            $lines += 'FAILED: PR #' + $Number + ' - the checks never finished, which is not a pass'
            if ($Verdict.Problem) { $lines += '  ' + [string]$Verdict.Problem }
        }
        default {
            $lines += 'FAILED: PR #' + $Number + ' - the checks could not be read, which is not a pass'
            if ($Verdict.Problem) { $lines += '  ' + [string]$Verdict.Problem }
        }
    }
    return $lines
}

function Get-VerdictCode($Verdict) {
    switch ($Verdict.State) {
        'PASS' { return 0 }
        'FAIL' { return 1 }
        'TIMEOUT' { return 1 }
        { $_ -eq 'PENDING' -or $_ -eq 'EMPTY' } { return 3 }
        default { return 2 }
    }
}

if ($Pr -le 0) {
    Write-Usage
    exit 2
}

# WHY: a blocking wait held an agent turn for hours; GitHub lands the PR once auto-merge is armed.
if (-not $Once -and -not $AllowWait) {
    Write-Output 'wait_pr_checks.ps1: a blocking CI wait needs -AllowWait, and an agent turn never waits:'
    Write-Output ('  arm it and end the turn: gh pr merge ' + $Pr + ' --auto --merge')
    Write-Output ('  one status read:         pwsh -File Tools/wait_pr_checks.ps1 -Pr ' + $Pr + ' -Once')
    Write-Output ('  a detached watch:        pwsh -File Tools/bg_run.ps1 -Run ''Tools/wait_pr_checks.ps1 -Pr ' + $Pr + ' -AllowWait''')
    exit 2
}

$gh = Resolve-Gh $GhPath
if (-not $gh) {
    Write-Output 'wait_pr_checks.ps1: no gh on PATH (install the GitHub CLI, or pass -GhPath).'
    exit 2
}

$started = Get-Date
$deadline = $started.AddSeconds([Math]::Max(1, $TimeoutSeconds))
$waiting = $AllowWait -and (-not $Once)
$pollCount = 0
$verdict = $null
while ($true) {
    $pollCount++
    $answer = Invoke-CheckQuery $gh $Pr
    $verdict = Read-CheckAnswer $answer.Text
    if ($verdict.State -eq 'PASS' -or $verdict.State -eq 'FAIL' -or $verdict.State -eq 'UNREADABLE') { break }
    # EMPTY and PENDING both wait: a workflow that has not registered a job yet has nothing that
    # passed, and the timeout below reports that as the failure it is rather than as a green.
    if (-not $waiting -or (Get-Date) -ge $deadline) { break }
    $waited = [int]((Get-Date) - $started).TotalSeconds
    Write-Output ('  poll ' + $pollCount + ' at ' + $waited + 's: ' + $verdict.Pending.Count + ' pending, ' +
        $verdict.Passing.Count + ' green')
    Start-Sleep -Seconds ([Math]::Max(1, $Interval))
}

$elapsed = [int]((Get-Date) - $started).TotalSeconds
if ($waiting -and ($verdict.State -eq 'PENDING' -or $verdict.State -eq 'EMPTY') -and $elapsed -ge $TimeoutSeconds) {
    # A timeout is a failure, not a longer wait: a runner stuck for half an hour is what a reviewer
    # has to act on, and reporting it as "still pending" forever is how a branch sits unmerged.
    $verdict = [pscustomobject]@{
        State = 'TIMEOUT'
        Passing = $verdict.Passing
        Pending = $verdict.Pending
        Failing = @()
        Problem = 'still pending after ' + $elapsed + 's (timeout ' + $TimeoutSeconds + 's): a stuck runner is a failure to act on'
    }
}

foreach ($line in (Get-VerdictLines $verdict $Pr)) { Write-Output $line }
if ($pollCount -gt 1) { Write-Output ('  ' + $pollCount + ' poll(s) in ' + $elapsed + 's') }
Write-Output ('  see: gh pr checks ' + $Pr)

exit (Get-VerdictCode $verdict)

