#!/usr/bin/env pwsh
# Runs the exact same headless gates CI runs (.github/workflows/validate_game_data.yml).
#
# Usage:
#   pwsh -File Tools/preflight.ps1
#   pwsh -File Tools/preflight.ps1 -Godot 'C:\path\to\godot.exe'
#   pwsh -File Tools/preflight.ps1 -Fast              # inner loop: compile + slop + arch + nav + doc links + ruff
#   pwsh -File Tools/preflight.ps1 -FixIndex          # regenerate Docs/ first
#   pwsh -File Tools/preflight.ps1 -SkipIndexCheck    # leave Docs/ alone
#   pwsh -File Tools/preflight.ps1 -Snapshots         # also render UI snapshots
#   pwsh -File Tools/preflight.ps1 -Playtest          # also play the UI with real input
#   pwsh -File Tools/preflight.ps1 -FontProbe         # also measure text sharpness at 0.9375
#   pwsh -File Tools/preflight.ps1 -Review            # also review the branch vs origin/main
#   pwsh -File Tools/preflight.ps1 -ReviewOnly        # the review alone, when a sweep is already green
#   pwsh -File Tools/preflight.ps1 -Mutation          # also mutate the trunk lines the branch adds
#   pwsh -File Tools/preflight.ps1 -Summary           # one line per gate, failing log head only
#   pwsh -File Tools/preflight.ps1 -Toolchain         # where each external tool resolves, then exit
#   pwsh -File Tools/preflight.ps1 -SequentialPython  # run the Python suites one at a time
#   pwsh -File Tools/preflight.ps1 -Scoped            # report a domain this branch never touched as SKIP
#
# Exits 0 when every gate is green, 1 otherwise.
param(
    [string]$Godot = 'godot',
    [switch]$Fast,
    [switch]$FixIndex,
    [switch]$SkipIndexCheck,
    [switch]$Snapshots,
    [switch]$Playtest,
    [switch]$FontProbe,
    [switch]$Review,
    [switch]$ReviewOnly,
    [switch]$Mutation,
    [switch]$Summary,
    [switch]$Toolchain,
    [switch]$SequentialPython,
    [switch]$Scoped
)

$ErrorActionPreference = 'Continue'

# The host this sweep runs on, asked of the runtime rather than of the inherited environment. An agent
# harness (VS Code's extension host is where this one came from) can export `OS=Linux` on a Windows
# machine, and a child that trusts it - node, deno, a build helper, this repository's own tooling - is
# misled for the whole sweep. `$IsWindows` is the runtime's answer; `PSEdition` covers Windows
# PowerShell 5.1, which has no `$IsWindows`. Writing the variable is safe: nothing in this tree reads
# it, and every child gate launched below inherits the true value instead of what the shell was handed.
$onWindows = ($PSVersionTable.PSEdition -eq 'Desktop') -or [bool]$IsWindows
if ($onWindows) {
    $env:OS = 'Windows_NT'
    # The same stripped launcher that hides a tool from `PATH` also truncates the two variables a gate
    # resolves it *with*: `PATHEXT=.CPL` alone makes every `Get-Command node` below answer "not found"
    # over a machine that runs node, and no `ComSpec` stops a `.cmd` shim before it starts.
    $extensions = @(($env:PATHEXT -split ';') | Where-Object { $_ })
    $absent = @('.COM', '.EXE', '.BAT', '.CMD') | Where-Object { $extensions -notcontains $_ }
    if ($absent) { $env:PATHEXT = (@($extensions) + @($absent)) -join ';' }
    if (-not $env:ComSpec) {
        $windowsRoot = if ($env:SystemRoot) { $env:SystemRoot } else { 'C:\WINDOWS' }
        $env:ComSpec = (Join-Path -Path $windowsRoot -ChildPath 'system32\cmd.exe')
    }
}

# The persisted `PATH` a new terminal would be handed, appended to the inherited one. An agent harness
# (Cline's shell, the Kanban board, a GUI-launched MCP server) exports a stripped `PATH` to its
# children, so node, deno, psql, gitleaks and actionlint installed after that launcher started are on
# the machine and invisible to every gate below - the sweep then reports them missing over a host
# where each one runs, and the only cure was a hand prepend nobody repeats. The two registry keys are
# what a new terminal gets; they go *after* the inherited entries, because an explicit `PATH` is the
# caller's decision and the registry is only what it forgot. `Tools/repo_mcp.py` applies the same rule
# to the children it spawns.
if ($onWindows) {
    $persisted = @()
    foreach ($scope in @('Machine', 'User')) {
        $value = [Environment]::GetEnvironmentVariable('Path', $scope)
        if ($value) { $persisted += $value.Split(';') }
    }
    $seen = @{}
    $merged = @()
    foreach ($part in @($env:PATH.Split(';')) + $persisted) {
        $entry = [Environment]::ExpandEnvironmentVariables($part).Trim()
        if (-not $entry) { continue }
        $key = $entry.ToLowerInvariant()
        if ($seen.ContainsKey($key)) { continue }
        $seen[$key] = $true
        $merged += $entry
    }
    $env:PATH = $merged -join ';'
}

# `-Toolchain` answers the one question this class of failure asks - "is the tool the sweep reports
# missing actually on the host, and which copy would a gate run?" - without running a single gate. It
# exits 1 only when a tool every gate needs is absent; node, deno, psql, actionlint and gitleaks gate
# their own steps, so a missing one is reported here and counted there.
if ($Toolchain) {
    $requiredTools = @('git', 'python', 'pwsh')
    $optionalTools = @('godot', 'node', 'deno', 'psql', 'actionlint', 'gitleaks', 'ruff')
    $missingRequired = @()
    foreach ($tool in @($requiredTools) + @($optionalTools)) {
        $found = Get-Command $tool -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($found) {
            Write-Output ($tool.PadRight(11) + $found.Source)
        }
        else {
            Write-Output ($tool.PadRight(11) + 'MISSING')
            if ($requiredTools -contains $tool) { $missingRequired += $tool }
        }
    }
    if ($missingRequired.Count -gt 0) { exit 1 }
    exit 0
}

# Steam ships godot.exe as a GUI-subsystem binary: PowerShell neither waits for it
# nor sets $LASTEXITCODE, so every gate must be launched with -Wait -PassThru and
# judged on the process exit code.
$godotExe = $Godot
if (-not (Test-Path -LiteralPath $godotExe)) {
    $resolved = Get-Command $Godot -ErrorAction SilentlyContinue
    if ($resolved) { $godotExe = $resolved.Source }
}

if (-not (Test-Path -LiteralPath $godotExe)) {
    Write-Host ('Godot executable not found: ' + $Godot) -ForegroundColor Red
    exit 1
}

Write-Host ('Godot: ' + $godotExe) -ForegroundColor DarkGray

$failed = @()
# Gates that could not run on this machine (a missing optional tool). They are printed
# in the summary, never swallowed: a skipped gate is not a passing gate.
$skipped = @()

# Every gate's verdict, in the order it ran. At the end of the sweep this is written to
# reports/last_gate_summary.txt, which is what Tools/session_context.ps1 reads back: a
# resumed or compacted session then knows which gates actually passed, without a log in
# its context window and without taking the previous session's word for it.
$script:gateResults = @()

function Add-GateResult {
    param([string]$Name, [string]$Status, [string]$Detail = '', [int]$DurationMs = 0)
    $script:gateResults += [pscustomobject]@{ Name = $Name; Status = $Status; Detail = $Detail; Ms = $DurationMs }
}

# A scoped sweep is the edit loop: it reports the domains this branch never touched as SKIP
# instead of re-proving the harness and the server over a one-file change. CI still runs the full
# sweep, and the ledger records the domains this run judged, so Tools/verify_done.ps1 can refuse a
# commit from a domain the sweep skipped.
# SYNC: these prefixes must match Tools/verify_done.ps1's $DOMAIN_PATTERNS.
$script:DOMAIN_PATTERNS = [ordered]@{
    tools  = '^(Tools/|\.githooks/|\.agents/|\.cline/|\.clinerules$|AGENTS\.md$)'
    server = '^(Server/|supabase/)'
    ci     = '^\.github/'
}
$script:skipTools = 'Tools/ unchanged on this branch diff (-Scoped)'
$script:skipServer = 'Server/ unchanged on this branch diff (-Scoped)'
$script:skipCi = '.github/ unchanged on this branch diff (-Scoped)'
$script:scopeDomains = @($script:DOMAIN_PATTERNS.Keys)
$script:scopeBaseLabel = 'origin/main'
# -Fast is a subset in its own right and wins the label: a ledger reading `scoped` over a -Fast run
# would let Tools/verify_done.ps1 -Strict accept a sweep that ran neither the data nor the unit gate.
if ($Scoped -and -not $Fast) {
    $scopeGit = Get-Command git -ErrorAction SilentlyContinue
    if ($scopeGit) {
        # The branch's whole diff, not the working tree alone: a WIP commit that carried a Tools/ edit
        # must not let a later commit claim its domain was never touched.
        $scopePaths = @()
        $scopePaths += @(& $scopeGit.Source 'diff' '--name-only' '--diff-filter=ACMRD' 'HEAD' 2>$null)
        $scopePaths += @(& $scopeGit.Source 'ls-files' '--others' '--exclude-standard' 2>$null)
        # The branch's own remote when it has one: a stacked branch is dozens of commits above main,
        # so a diff against main re-proves every domain and narrows nothing. Pushes run CI over the
        # history behind the remote, which is where a WIP commit's own domains are judged.
        # @{upstream} first, because a branch cut from a parked parent and not yet pushed has no
        # remote of its own: its upstream is that parent, which is the only diff that narrows.
        $scopeBaseRef = 'origin/main'
        $upstreamRef = & $scopeGit.Source 'rev-parse' '--abbrev-ref' '--symbolic-full-name' '@{upstream}' 2>$null
        if ($LASTEXITCODE -eq 0 -and $upstreamRef -and ([string]$upstreamRef).Trim()) {
            $scopeBaseRef = ([string]$upstreamRef).Trim()
        }
        else {
            $scopeBranch = & $scopeGit.Source 'rev-parse' '--abbrev-ref' 'HEAD' 2>$null
            if ($scopeBranch -and ([string]$scopeBranch).Trim() -ne 'HEAD') {
                $remoteRef = 'origin/' + ([string]$scopeBranch).Trim()
                & $scopeGit.Source 'rev-parse' '--verify' '--quiet' $remoteRef 2>$null | Out-Null
                if ($LASTEXITCODE -eq 0) { $scopeBaseRef = $remoteRef }
            }
        }
        $script:scopeBaseLabel = $scopeBaseRef
        $scopeBase = & $scopeGit.Source 'merge-base' $scopeBaseRef 'HEAD' 2>$null
        if ($LASTEXITCODE -eq 0 -and $scopeBase) {
            $scopePaths += @(& $scopeGit.Source 'diff' '--name-only' '--diff-filter=ACMRD' ([string]$scopeBase).Trim() 2>$null)
            $scopePaths = @($scopePaths | ForEach-Object { ([string]$_).Trim() -replace '\\', '/' } | Where-Object { $_ })
            $script:scopeDomains = @()
            foreach ($domain in $script:DOMAIN_PATTERNS.Keys) {
                if (@($scopePaths | Where-Object { $_ -match $script:DOMAIN_PATTERNS[$domain] }).Count -gt 0) {
                    $script:scopeDomains += $domain
                }
            }
        }
        else {
            # No base means no evidence of what the branch leaves untouched, so every domain runs:
            # narrowing on a partial diff is the direction that certifies a tree nobody looked at.
            Write-Host ('Scoped sweep: no merge base with ' + $scopeBaseRef + ', so every domain runs.') -ForegroundColor DarkGray
        }
    }
    $judged = ($script:scopeDomains -join ', ')
    if (-not $judged) { $judged = 'none' }
    Write-Host ('Scoped sweep: judging ' + $judged + ' vs ' + $script:scopeBaseLabel + ' (plus every game gate); the rest reads SKIP.') -ForegroundColor DarkGray
}

# A gate this sweep did not judge is recorded, never dropped: the ledger names every gate, and the
# skip carries its domain reason. `$script:skipped` and the ledger both, because the caller reads
# one and Tools/session_context.ps1 reads the other.
function Skip-Gate {
    param([string]$Name, [string]$Reason)
    Write-Host ('SKIPPED: ' + $Name + ' - ' + $Reason) -ForegroundColor Yellow
    $script:skipped += $Name
    Add-GateResult -Name $Name -Status 'SKIP' -Detail $Reason
}

# `reports/` is gitignored, so this is state, not source: one line per gate plus the first
# line of whatever the failing gate printed. The detail is capped because the point of the
# file is a screen the next session can read in one call, not a transcript.
function Write-GateSummary {
    $directory = Join-Path (Get-Location) 'reports'
    if (-not (Test-Path -LiteralPath $directory)) {
        New-Item -ItemType Directory -Path $directory -Force | Out-Null
    }
    # A gate that reports its own failure inline (the "python not found" branches do)
    # never passes through Invoke-Gate, so the two lists are reconciled here rather than
    # at twenty call sites: the ledger must name every gate this run did not pass.
    $recorded = @{}
    foreach ($result in $script:gateResults) { $recorded[$result.Name] = $true }
    $entries = @($script:gateResults)
    foreach ($name in $script:failed) {
        if (-not $recorded.ContainsKey($name)) {
            $entries += [pscustomobject]@{ Name = $name; Status = 'FAIL'; Detail = ''; Ms = 0 }
        }
    }
    foreach ($name in $script:skipped) {
        if (-not $recorded.ContainsKey($name)) {
            $entries += [pscustomobject]@{ Name = $name; Status = 'SKIP'; Detail = 'missing tool (CI runs it)'; Ms = 0 }
        }
    }
    # The header says which sweep wrote this and what it was run against: a `-Fast` run
    # overwrites a full one, and a ledger recorded before the last commit no longer
    # describes HEAD. Both are the difference between "the gates are green" and "the gates
    # were green when this file did not exist yet" for whoever reads it next.
    $mode = 'full'
    if ($Scoped -and -not $Fast) { $mode = 'scoped' }
    if ($Fast) { $mode = 'fast (subset)' }
    $head = 'unknown'
    $gitExe = Get-Command git -ErrorAction SilentlyContinue
    if ($gitExe) {
        $sha = & $gitExe.Source 'rev-parse' '--short' 'HEAD' 2>$null
        if ($LASTEXITCODE -eq 0 -and $sha) {
            $head = ([string]$sha).Trim()
            # A sweep over a dirty tree is not a verdict on the commit it names, so the
            # ledger says which of the two it is instead of leaving the reader to guess.
            $pending = & $gitExe.Source 'status' '--porcelain' 2>$null
            if ($pending) { $head += ' + uncommitted changes' }
        }
    }
    # SYNC: Tools/verify_done.ps1 reads this line; a deleted file has no mtime to judge.
    $deleted = @()
    if ($gitExe) {
        $deleted = @(
            @(& $gitExe.Source 'diff' '--name-only' '--diff-filter=D' 'HEAD' 2>$null) +
            @(& $gitExe.Source 'diff' '--cached' '--name-only' '--diff-filter=D' 'HEAD' 2>$null)
        ) | ForEach-Object { ([string]$_).Trim() -replace '\\', '/' } |
            Where-Object { $_ } | Sort-Object -Unique
    }
    $path = Join-Path $directory 'last_gate_summary.txt'
    $lines = @(
        ('# Tools/preflight.ps1 - ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + ' - mode: ' + $mode + ' - HEAD ' + $head),
        '# result<TAB>gate<TAB>first line of failure output (read by Tools/session_context.ps1)'
    )
    if ($deleted.Count -gt 0) {
        $lines += ('# deleted: ' + ($deleted -join ', '))
    }
    if ($Scoped -and -not $Fast) {
        $scopeText = ($script:scopeDomains -join ',')
        if (-not $scopeText) { $scopeText = 'none' }
        $lines += ('# scope: ' + $scopeText)
        $lines += ('# scope-vs: ' + $script:scopeBaseLabel + ' - the domains above are what this sweep judged')
    }
    foreach ($entry in $entries) {
        $detail = ([string]$entry.Detail) -replace '\s+', ' '
        if ($detail.Length -gt 300) { $detail = $detail.Substring(0, 300) }
        $lines += ($entry.Status + "`t" + $entry.Name + "`t" + $detail)
    }
    Set-Content -LiteralPath $path -Value $lines -Encoding utf8
    Write-GateHistory -Entries $entries -Mode $mode -Head $head
}

# The ledger above answers "is this tree green *now*". It cannot answer the question a `retro`
# asks - which gate fails most often, which one costs the most wall-clock time, whether the
# inner loop is getting slower - because every sweep overwrites it. So each sweep also appends
# one line to `reports/gate_history.jsonl`: the mode, the commit, and every gate's status plus
# its measured duration. State, not source (`reports/` is gitignored), and bounded to the last
# HISTORY_LIMIT sweeps so the file cannot grow without limit. Best-effort by design: a read-only
# tree must never turn a green sweep red, so a failed write is swallowed.
$script:HISTORY_LIMIT = 500
function Write-GateHistory {
    param($Entries, [string]$Mode, [string]$Head)
    try {
        $directory = Join-Path (Get-Location) 'reports'
        if (-not (Test-Path -LiteralPath $directory)) {
            New-Item -ItemType Directory -Path $directory -Force | Out-Null
        }
        $historyPath = Join-Path $directory 'gate_history.jsonl'
        $record = [ordered]@{
            when  = (Get-Date -Format 'yyyy-MM-ddTHH:mm:ss')
            mode  = $Mode
            head  = $Head
            gates = @($Entries | ForEach-Object {
                [ordered]@{ name = [string]$_.Name; status = [string]$_.Status; ms = [int]$_.Ms }
            })
        }
        ($record | ConvertTo-Json -Compress -Depth 5) | Add-Content -LiteralPath $historyPath -Encoding utf8
        # Bounded growth: keep the newest HISTORY_LIMIT sweep lines and drop the rest.
        $all = @(Get-Content -LiteralPath $historyPath)
        if ($all.Count -gt $script:HISTORY_LIMIT) {
            $all = @($all | Select-Object -Last $script:HISTORY_LIMIT)
            Set-Content -LiteralPath $historyPath -Encoding utf8 -Value $all
        }
    }
    catch { }
}

# Compaction insurance, not a gate: the sweep has just rewritten reports/last_gate_summary.txt,
# so the derived block in HANDOFF.md is refreshed from it before the next turn can be compacted
# away. Best-effort by design - no git, a read-only tree or a note a person is editing must never
# turn a green sweep red - and it runs in this process instead of spawning PowerShell, so the
# checkpoint costs a few git calls rather than a second engine start.
function Update-SessionSnapshot {
    $sessionContext = Join-Path $PSScriptRoot 'session_context.ps1'
    if (-not (Test-Path -LiteralPath $sessionContext)) { return }
    try { & $sessionContext -Snapshot -Quiet | Out-Null } catch { }
}

# A failing gate is read for its failure, not for everything it printed: the first lines
# carry the assertion or the compiler error, and the few hundred PASSED lines above them
# are context the next turn cannot use. The whole output still lands in `reports/gates/`,
# so the line that explains the failure is one read away instead of another run - the same
# contract Tools/run_test.ps1 keeps for a suite. `reports/` is gitignored state, so nothing
# here can be mistaken for source, and the `.gdignore` guard is the one Tools/run_test.ps1
# also writes: an unguarded folder makes the editor import every capture it finds.
function Write-FailureExcerpt {
    param([string]$Name, [string[]]$Blocks)
    $lines = @()
    foreach ($block in $Blocks) {
        if (-not $block) { continue }
        foreach ($line in ([string]$block -split "`r?`n")) {
            if ($lines.Count -eq 0 -and $line.Trim().Length -eq 0) { continue }
            $lines += $line
        }
    }
    while ($lines.Count -gt 0 -and $lines[$lines.Count - 1].Trim().Length -eq 0) {
        $lines = @($lines | Select-Object -SkipLast 1)
    }
    $directory = Join-Path (Get-Location) 'reports/gates'
    if (-not (Test-Path -LiteralPath $directory)) {
        New-Item -ItemType Directory -Path $directory -Force | Out-Null
    }
    $guard = Join-Path (Get-Location) 'reports/.gdignore'
    if (-not (Test-Path -LiteralPath $guard)) {
        Set-Content -LiteralPath $guard -Encoding utf8 -Value '# Written by Tools/preflight.ps1 - generated captures, not project resources.'
    }
    $slug = ($Name -replace '[^A-Za-z0-9]+', '-').Trim('-').ToLowerInvariant()
    $logPath = Join-Path $directory ($slug + '.log')
    Set-Content -LiteralPath $logPath -Encoding utf8 -Value $lines
    $head = 30
    foreach ($line in @($lines | Select-Object -First $head)) { Write-Output $line }
    if ($lines.Count -gt $head) {
        Write-Output ('... (+' + ($lines.Count - $head) + ' more lines: ' + $logPath + ')')
    }
}


# Gate output is evidence, not narration: the same lines are worth reading when the gate
# fails and are noise when it passes. -Summary captures a gate's stdout/stderr in memory
# and replays it only on failure, so a green sweep costs one line per gate - which is what
# keeps an AI session's context window (the expensive resource) out of the engine's logs.
# Without the switch the child streams straight to the console, exactly as it always has,
# so the default remains the live, watch-it-happen run. `$script:failed` because the
# assignment has to land on the run's list, not on a copy local to the helper.
function Invoke-Gate {
    param(
        [string]$Name,
        [string]$FilePath,
        [string[]]$Arguments,
        [string]$PassSuffix = ''
    )
    # The sweep times every gate as well as judging it: `reports/gate_history.jsonl` is what a
    # `retro` or a slow-loop question reads, and a duration measured here costs nothing extra.
    $clock = [System.Diagnostics.Stopwatch]::StartNew()
    if (-not $Summary) {
        if ($Arguments.Count -eq 0) {
            $proc = Start-Process -FilePath $FilePath -NoNewWindow -Wait -PassThru
        }
        else {
            $proc = Start-Process -FilePath $FilePath -ArgumentList $Arguments -NoNewWindow -Wait -PassThru
        }
        $exitCode = $proc.ExitCode
        $captured = @()
    }
    else {
        $psi = [System.Diagnostics.ProcessStartInfo]::new()
        $psi.FileName = $FilePath
        $psi.UseShellExecute = $false
        $psi.CreateNoWindow = $true
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
        $psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8
        foreach ($argument in $Arguments) { $psi.ArgumentList.Add([string]$argument) }
        $child = [System.Diagnostics.Process]::Start($psi)
        # Both pipes are drained concurrently: reading one to the end first deadlocks as
        # soon as the unread pipe's buffer fills.
        $stdoutTask = $child.StandardOutput.ReadToEndAsync()
        $stderrTask = $child.StandardError.ReadToEndAsync()
        $child.WaitForExit()
        $exitCode = $child.ExitCode
        $captured = @($stdoutTask.Result, $stderrTask.Result)
        if ($exitCode -ne 0) {
            Write-FailureExcerpt -Name $Name -Blocks $captured
        }
    }
    $clock.Stop()
    $durationMs = [int]$clock.ElapsedMilliseconds
    if ($exitCode -ne 0) {
        Write-Host ('FAILED (exit ' + $exitCode + '): ' + $Name) -ForegroundColor Red
        $script:failed += $Name
        # The first line the gate printed is the one the ledger keeps: it is enough to
        # recognise the failure on the next run, and short enough to stay a screen.
        $firstLine = ''
        foreach ($block in $captured) {
            foreach ($line in ([string]$block -split "`r?`n")) {
                if ($line.Trim().Length -gt 0) { $firstLine = $line.Trim(); break }
            }
            if ($firstLine.Length -gt 0) { break }
        }
        Add-GateResult -Name $Name -Status 'FAIL' -Detail $firstLine -DurationMs $durationMs
        return
    }
    Write-Host ('PASSED: ' + $Name + $PassSuffix) -ForegroundColor Green
    Add-GateResult -Name $Name -Status 'PASS' -DurationMs $durationMs
}

# The Python tooling suites are independent processes that touch nothing in common - each writes
# its own temp tree - so they run concurrently instead of one after another. Measured on this
# checkout: 8 suites in 63 s where the same 8 took 134 s serially, and the ones that shell out to
# `pwsh` (session_context, devloop, digest, repo_mcp) were re-run three times under full contention
# with no flake. The one exception is a suite that *asserts wall-clock timing* - a launched job
# "returns in under a second", a 7 s sleep finishes before a 3 s poll - which is correct alone and
# flaky under load, so it is marked `Sequential = $true` in the table and runs after the batch,
# alone. A flaky gate is worse than a slow one, which is the whole reason the marker exists instead
# of a blanket throttle. Each run is still judged on its own exit code and still writes its own
# failure excerpt, so a red suite reads exactly as it did in the serial loop.
# `-SequentialPython` restores the old behaviour for every suite.
$script:PARALLEL_THROTTLE = 8
function Invoke-GateParallel {
    param(
        [string]$PythonPath,
        [object[]]$Suites
    )
    $batch = @($Suites | Where-Object { -not $_.Sequential })
    $solo = @($Suites | Where-Object { $_.Sequential })
    if ($batch.Count -gt 0) {
        $root = (Get-Location).Path
        $results = $batch | ForEach-Object -Parallel {
            $suite = $_
            $psi = [System.Diagnostics.ProcessStartInfo]::new()
            $psi.FileName = $using:PythonPath
            $psi.UseShellExecute = $false
            $psi.CreateNoWindow = $true
            $psi.RedirectStandardOutput = $true
            $psi.RedirectStandardError = $true
            $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
            $psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8
            $psi.WorkingDirectory = $using:root
            $psi.ArgumentList.Add([string]$suite.Script)
            # Timed per suite, not per batch: `reports/gate_history.jsonl` is what a retro reads
            # to find the gate the inner loop waits on, and one averaged figure for eight suites
            # would report a 0.3 s check as taking as long as the 40 s one beside it.
            $clock = [System.Diagnostics.Stopwatch]::StartNew()
            $child = [System.Diagnostics.Process]::Start($psi)
            $stdout = $child.StandardOutput.ReadToEndAsync()
            $stderr = $child.StandardError.ReadToEndAsync()
            $child.WaitForExit()
            $clock.Stop()
            [pscustomobject]@{
                Name = [string]$suite.Name
                ExitCode = $child.ExitCode
                Output = @($stdout.Result, $stderr.Result)
                DurationMs = [int]$clock.ElapsedMilliseconds
            }
        } -ThrottleLimit $script:PARALLEL_THROTTLE
        foreach ($result in @($results)) {
            if ($result.ExitCode -ne 0) {
                Write-FailureExcerpt -Name $result.Name -Blocks $result.Output
                Write-Host ('FAILED (exit ' + $result.ExitCode + '): ' + $result.Name) -ForegroundColor Red
                $script:failed += $result.Name
                $firstLine = ''
                foreach ($block in $result.Output) {
                    foreach ($line in ([string]$block -split "`r?`n")) {
                        if ($line.Trim().Length -gt 0) { $firstLine = $line.Trim(); break }
                    }
                    if ($firstLine.Length -gt 0) { break }
                }
                Add-GateResult -Name $result.Name -Status 'FAIL' -Detail $firstLine -DurationMs $result.DurationMs
            }
            else {
                Write-Host ('PASSED: ' + $result.Name) -ForegroundColor Green
                Add-GateResult -Name $result.Name -Status 'PASS' -DurationMs $result.DurationMs
            }
        }
    }
    # The timing-sensitive suites run one at a time with nothing else competing, so their clock
    # assertions measure the machine rather than this sweep's own load.
    foreach ($suite in $solo) {
        Invoke-Gate -Name $suite.Name -FilePath $PythonPath -Arguments @([string]$suite.Script)
    }
}

# The second-pass review's command line, shared by -Review (the whole sweep plus the review) and
# -ReviewOnly (the review on its own). -ReviewOnly exists because of the 30 s command budget: a
# branch was shipped by running the full sweep, then running the full sweep again only to add this
# sub-second report, and the second wait is what a poll loop turns into a stalled turn. It writes no
# ledger and refreshes no snapshot - a one-gate ledger would replace the full one and make the next
# `Tools/verify_done.ps1` verdict describe the wrong sweep.
$reviewArgs = @('--headless', '--path', '.', '--script', 'res://Tools/review_diff.gd', '--', '--base', 'origin/main', '--strict')
if ($ReviewOnly) {
    Write-Host ''
    Write-Host '=== Second-pass review (sweep skipped) ===' -ForegroundColor Cyan
    Invoke-Gate -Name 'Second-pass review' -FilePath $godotExe -Arguments $reviewArgs
    Write-Host ''
    if ($failed.Count -gt 0) {
        Write-Host ('PRE-FLIGHT FAILED: ' + ($failed -join ', ')) -ForegroundColor Red
        exit 1
    }
    Write-Host 'PRE-FLIGHT PASSED: the second-pass review is green; this run wrote no ledger, so the last full sweep is still the verdict of record.' -ForegroundColor Green
    exit 0
}

# -FixIndex regenerates the symbol index before any gate runs, so a stale index
# is repaired in the same invocation instead of costing another round trip. It
# runs first so it also repairs the index that -Fast would otherwise re-check.
if ($FixIndex) {
    Write-Host ''
    Write-Host '=== Regenerate symbol index (-FixIndex) ===' -ForegroundColor Cyan
    $fixArgs = @('--headless', '--path', '.', '--script', 'res://Tools/gen_code_index.gd')
    Invoke-Gate -Name 'Regenerate symbol index' -FilePath $godotExe -Arguments $fixArgs
}

# -Fast is the inner loop: the three cheap checks that catch a broken edit
# (GDScript compile, anti-slop lint, navigation index) plus ruff when present,
# without the data validation, replay, unit tests or the Node/Deno/psql gates.
# It is not a substitute for a full run before a commit - it exists so iteration
# does not wait on the whole suite on every save.
if ($Fast) {
    Write-Host ''
    Write-Host '=== FAST inner loop (run full preflight before committing) ===' -ForegroundColor Cyan
    $fastGates = @(
        @{ Name = 'Compile all scripts'; Args = @('--headless', '--path', '.', '--script', 'res://Tools/check_scripts.gd') }
    )
    if ($SkipIndexCheck) {
        Write-Host 'Skipping the navigation index gate (-SkipIndexCheck).' -ForegroundColor Yellow
    }
    else {
        $fastGates += @{ Name = 'Navigation index checks'; Args = @('--headless', '--path', '.', '--script', 'res://Tools/check_navigation.gd') }
    }
    foreach ($gate in $fastGates) {
        Write-Host ''
        Write-Host ('=== ' + $gate.Name + ' ===') -ForegroundColor Cyan
        Invoke-Gate -Name $gate.Name -FilePath $godotExe -Arguments ([string[]]$gate.Args)
    }
    Write-Host ''
    Write-Host '=== Anti-slop lint ===' -ForegroundColor Cyan
    $fastPython = Get-Command python -ErrorAction SilentlyContinue
    if (-not $fastPython) { $fastPython = Get-Command python3 -ErrorAction SilentlyContinue }
    if (-not $fastPython) { $fastPython = Get-Command py -ErrorAction SilentlyContinue }
    if (-not $fastPython) {
        Write-Host 'FAILED: python not found (required by Tools/line_godot_slop.py)' -ForegroundColor Red
        $failed += 'Anti-slop lint'
    }
    else {
        Invoke-Gate -Name 'Anti-slop lint' -FilePath $fastPython.Source -Arguments @('Tools/line_godot_slop.py', '--strict')
    }
    Write-Host ''
    Write-Host '=== Doc links (steering docs) ===' -ForegroundColor Cyan
    if ($fastPython) {
        Invoke-Gate -Name 'Doc links' -FilePath $fastPython.Source -Arguments @('Tools/doc_links.py')
    }
    else {
        Write-Host 'SKIPPED: python not found (reported by the anti-slop gate above)' -ForegroundColor Red
        $skipped += 'Doc links'
    }
    Write-Host ''
    Write-Host '=== Architecture lint ===' -ForegroundColor Cyan
    if ($fastPython) {
        Invoke-Gate -Name 'Architecture lint' -FilePath $fastPython.Source -Arguments @('Tools/arch_lint.py')
    }
    else {
        Write-Host 'SKIPPED: python not found (reported by the anti-slop gate above)' -ForegroundColor Red
        $skipped += 'Architecture lint'
    }
    Write-Host ''
    Write-Host '=== PowerShell tooling lint ===' -ForegroundColor Cyan
    if ($fastPython) {
        Invoke-Gate -Name 'PowerShell lint' -FilePath $fastPython.Source -Arguments @('Tools/pwsh_lint.py')
    }
    else {
        Write-Host 'SKIPPED: python not found (reported by the anti-slop gate above)' -ForegroundColor Red
        $skipped += 'PowerShell lint'
    }
    Write-Host ''
    Write-Host '=== Python lint (ruff) ===' -ForegroundColor Cyan
    $fastRuff = Get-Command ruff -ErrorAction SilentlyContinue
    if (-not $fastRuff) {
        Write-Host 'SKIPPED: ruff not found. Install with `uv tool install ruff` to run this locally.' -ForegroundColor Yellow
        $skipped += 'Python lint'
    }
    else {
        Invoke-Gate -Name 'Python lint' -FilePath $fastRuff.Source -Arguments @('check', 'Tools/', '--config', 'Tools/ruff.toml')
    }
    Write-Host ''
    Write-GateSummary
    Update-SessionSnapshot
    if ($failed.Count -gt 0) {
        Write-Host ('FAST PRE-FLIGHT FAILED: ' + ($failed -join ', ')) -ForegroundColor Red
        exit 1
    }
    Write-Host 'FAST PRE-FLIGHT PASSED. Run the full Tools/preflight.ps1 before committing.' -ForegroundColor Green
    exit 0
}

$gates = @(
    @{ Name = 'Import project';       Args = @('--headless', '--path', '.', '--import') },
    @{ Name = 'Validate game data';   Args = @('--headless', '--path', '.', 'res://Tools/validator.tscn', '--', '--strict') },
    @{ Name = 'Compile all scripts';  Args = @('--headless', '--path', '.', '--script', 'res://Tools/check_scripts.gd') },
    # The replay CLI is the command a seed from a telemetry report or a bug report is
    # reproduced with, and it shares Tools/BattleSimulator.gd with the determinism suite,
    # so a smoke run of three shipped seeds keeps its argument parsing and the shipped
    # battle honest. Same command the CI `project` job runs.
    @{ Name = 'Replay a seed';        Args = @('--headless', '--path', '.', 'res://Tools/simulate_runs.tscn', '--', '--seeds', '3') },
    @{ Name = 'Unit tests (gdUnit4)'; Args = @('--headless', '--path', '.', '-s', 'res://addons/gdUnit4/bin/GdUnitCmdTool.gd', '-a', 'res://GDTest', '-c', '--ignoreHeadlessMode') }
)

# The generated navigation set (Docs/) must still match the sources, otherwise
# the map the next reader trusts is lying. The harness also checks coverage,
# ranges, links, scenes, signals and data against the sources, exercises the
# generator in a scratch directory, and prints the read-cost benchmark. Same
# command the CI `project` job runs.
if ($SkipIndexCheck) {
    Write-Host 'Skipping the navigation index gate (-SkipIndexCheck).' -ForegroundColor Yellow
}
else {
    $gates += @{ Name = 'Navigation index checks'; Args = @('--headless', '--path', '.', '--script', 'res://Tools/check_navigation.gd') }
}

foreach ($gate in $gates) {
    Write-Host ''
    Write-Host ('=== ' + $gate.Name + ' ===') -ForegroundColor Cyan
    Invoke-Gate -Name $gate.Name -FilePath $godotExe -Arguments ([string[]]$gate.Args)
}

# Anti-slop lint: banned patterns plus the size / branching / get_parent ratchets.
# --strict so a stale ratchet entry fails the run instead of warning, which is what
# keeps the ceiling one-way. Same script the CI `validate` job runs.
Write-Host ''
Write-Host '=== Anti-slop lint ===' -ForegroundColor Cyan
$python = Get-Command python -ErrorAction SilentlyContinue
if (-not $python) { $python = Get-Command python3 -ErrorAction SilentlyContinue }
# `py` is the Windows launcher, and it is the only one of the three that survives a
# detached shell whose PATH has been trimmed (the WindowsApps `python.exe` alias and
# the Store shim both go missing there).
if (-not $python) { $python = Get-Command py -ErrorAction SilentlyContinue }
if (-not $python) {
    Write-Host 'FAILED: python not found (required by Tools/line_godot_slop.py)' -ForegroundColor Red
    $failed += 'Anti-slop lint'
}
else {
    Invoke-Gate -Name 'Anti-slop lint' -FilePath $python.Source -Arguments @('Tools/line_godot_slop.py', '--strict')
}

# The two Python tools are covered by their own dependency-free suites
# (Tools/<module>_test.py, the same shape as rig_combat_actor_test.py): the lint's rules
# and the balance report's maths, which is what a wrong number in a design decision would
# come from. rig_combat_actor_test.py was always in that shape and is run here too - it
# was the only Python tool in the repository with no gate at all. `python` was resolved
# above for the anti-slop gate; if it is missing, that gate has already reported it, so
# this one is skipped rather than failed three times.
# Localization: the catalogs must still match the strings the game draws, and every
# translation must keep the tokens the runtime resolves ([Value], %d/%s, {icon:...}) and
# the BBCode balanced. Each of those failures is silent at runtime - the game keeps
# running and shows the player a blank number or a literal "[color=" - so the gate is the
# only place they are caught. Same two commands the CI `validate` job runs.
Write-Host ''
Write-Host '=== Localization catalogs ===' -ForegroundColor Cyan
if (-not $python) {
    Write-Host 'SKIPPED: python not found (reported by the anti-slop gate above)' -ForegroundColor Red
}
else {
    $localizationGates = @(
        @{ Name = 'Localization catalogs are current'; Script = 'Tools/extract_localization.py'; Extra = @('--check') },
        @{ Name = 'Localization catalogs valid'; Script = 'Tools/validate_localization.py'; Extra = @() }
    )
    foreach ($gate in $localizationGates) {
        Invoke-Gate -Name $gate.Name -FilePath $python.Source -Arguments ([string[]](@($gate.Script) + $gate.Extra))
    }
}

# Shipped assets stay inside their size, texture-edge, authoring-source and total-payload
# budgets. Static and deterministic: no engine needed, and the same command CI runs.
Write-Host ''
Write-Host '=== Asset budgets ===' -ForegroundColor Cyan
if (-not $python) {
    Write-Host 'SKIPPED: python not found (reported by the anti-slop gate above)' -ForegroundColor Red
    $skipped += 'Asset budgets'
}
else {
    Invoke-Gate -Name 'Asset budgets' -FilePath $python.Source -Arguments @('Tools/check_asset_budgets.py')
}

# The steering documents are the only files in the repository that name other files and
# are read by nobody's compiler: the navigation index parses `.gd` and `.tscn` only. A
# rename or a delete therefore leaves `AGENTS.md`, `.clinerules`, `.agents/` or `.cline/`
# pointing at a path that no longer exists, and the next session pays for it by resolving
# a dead reference before it can trust the surrounding sentence. This is the gate that
# keeps those promises honest, spelling included (the CI runner is case-sensitive).
Write-Host ''
Write-Host '=== Doc links (steering docs) ===' -ForegroundColor Cyan
if (-not $python) {
    Write-Host 'SKIPPED: python not found (reported by the anti-slop gate above)' -ForegroundColor Red
    $skipped += 'Doc links'
}
else {
    Invoke-Gate -Name 'Doc links' -FilePath $python.Source -Arguments @('Tools/doc_links.py')
}

# The layer direction and the hardcoded-tree-path ban: the sentences in `AGENTS.md` and
# `.agents/adr/0001-pure-core-logic.md` that nothing else reads. A `Core/` script that
# preloads a scene still compiles, and a `get_node("/root/...")` still passes every test that
# does not reparent the scene, so both only surface as a headless suite that suddenly needs a
# SceneTree - three layers from the line that caused it.
Write-Host ''
Write-Host '=== Architecture lint ===' -ForegroundColor Cyan
if (-not $python) {
    Write-Host 'SKIPPED: python not found (reported by the anti-slop gate above)' -ForegroundColor Red
    $skipped += 'Architecture lint'
}
else {
    Invoke-Gate -Name 'Architecture lint' -FilePath $python.Source -Arguments @('Tools/arch_lint.py')
}

# The other invariant prose states and no compiler sees: a PowerShell script must ask the runtime
# which host it is on, never the `OS` variable it inherited. A harness can export `OS=Linux` on a
# Windows machine, and the line that trusts it is correct on Linux, correct in CI, and wrong only on
# the one desktop it leaked onto - so it survives review and a green sweep, and the sweep is what
# hangs (Tools/bg_run.ps1 held a pipe-capturing caller for 6.2 s on a 5 s job).
Write-Host ''
Write-Host '=== PowerShell tooling lint ===' -ForegroundColor Cyan
if (-not $python) {
    Write-Host 'SKIPPED: python not found (reported by the anti-slop gate above)' -ForegroundColor Red
    $skipped += 'PowerShell lint'
}
else {
    Invoke-Gate -Name 'PowerShell lint' -FilePath $python.Source -Arguments @('Tools/pwsh_lint.py')
}

Write-Host ''
Write-Host '=== Python tooling tests ===' -ForegroundColor Cyan
if (-not $python) {
    Write-Host 'SKIPPED: python not found (reported by the anti-slop gate above)' -ForegroundColor Red
}
else {
    $pythonSuites = @(
        @{ Name = 'Anti-slop lint rules'; Script = 'Tools/line_godot_slop_test.py' },
        # The asset budget gate is the only thing between a 4096 px portrait or an authoring
        # .psd and the pack a player downloads, so both directions are pinned: a budget too
        # lax passes the asset it exists to stop, too eager reddens a legal tree.
        @{ Name = 'Asset budget rules'; Script = 'Tools/check_asset_budgets_test.py' },
        # The copy-paste gate compares a change's added functions and blocks against the tree, so
        # both directions are pinned: a pasted helper is named and an original helper is not - and
        # a legacy duplicate already in the tree must never be re-judged.
        @{ Name = 'Clone check rules'; Script = 'Tools/clone_check_test.py' },
        # The mutation check is only as good as its honesty: a survivor must be reported, a
        # killed mutant silent, and a red baseline / missing suite / timeout named instead of
        # returning a green zero.
        @{ Name = 'Mutation diff rules'; Script = 'Tools/mutate_diff_test.py' },
        # The layer-direction gate is green at zero findings across the whole tree, so its two
        # failure directions are pinned before it is trusted: too eager reddens a legitimate
        # downward reference, too lax passes the `res://Scenes/` path that made a headless
        # suite need a SceneTree.
        @{ Name = 'Architecture lint rules'; Script = 'Tools/arch_lint_test.py' },
        # The PowerShell rule is the one this repository learned the hard way: host detection read
        # `$env:OS`, a harness exported `OS=Linux` on a Windows machine, and the launcher took the
        # Unix branch there. Its two directions are pinned - the write from the runtime must stay
        # legal, and a comment, a single-quoted message or a `<# ... #>` block must not read as one.
        @{ Name = 'PowerShell host rules'; Script = 'Tools/pwsh_lint_test.py' },
        @{ Name = 'Sweep toolchain resolution'; Script = 'Tools/preflight_test.py' },
        @{ Name = 'Telemetry report maths'; Script = 'Tools/analyze_telemetry_test.py' },
        @{ Name = 'Spine rig patcher'; Script = 'Tools/rig_combat_actor_test.py' },
        # The only tool that can see a UI regression, so its decoder is pinned before it is
        # trusted: a comparison whose PNG reader is wrong reports "no change" for two
        # images that differ, which is a green tick over something nobody looked at.
        @{ Name = 'Snapshot comparator'; Script = 'Tools/compare_snapshots_test.py' },
        # The animation record is the only tool that says an animation *broke*, and a finding
        # that is too eager or too lax is silent either way: too eager teaches a reader to skip
        # the list, too lax reports "none" over the 1-frame snap the trace exists to catch. Each
        # finding is pinned in both directions, plus the filmstrip bound that stops a 600-frame
        # record from becoming 200 tiles and the label strip that keeps a tile from being anonymous.
        @{ Name = 'Animation record analysis'; Script = 'Tools/analyze_anim_test.py' },
        # The localization tooling is what a translator's pull request is built on, so it
        # is tested in the same shape: the parser and the merge as units, then the whole
        # extractor and validator end to end against a repository the suite writes itself.
        @{ Name = 'Localization library'; Script = 'Tools/localization_test.py' },
        @{ Name = 'Localization extractor'; Script = 'Tools/extract_localization_test.py' },
        @{ Name = 'Localization validator'; Script = 'Tools/validate_localization_test.py' },
        # The doc-rot gate reads prose, so its two failure modes are silent: too eager
        # turns a green repository red, too lax reports "0 problems" over a document that
        # names a file nobody can open. Both directions are pinned here.
        @{ Name = 'Doc link rules'; Script = 'Tools/doc_links_test.py' },
        # The session ledger's checklist section is what stops a compaction from promoting
        # an open `- [ ]` line to done, so the parser is pinned against handoffs the suite
        # writes itself, fenced example boxes included. It shells out to `pwsh`; on a
        # machine without PowerShell it reports a skip rather than a false pass.
        @{ Name = 'Session ledger checklist'; Script = 'Tools/session_context_test.py' },
        # The output filter is trusted to decide what a session never sees, so the two ways
        # that goes wrong are pinned: an invented verdict (a failing command's exit code
        # dropped) and a lost clue (the excerpt showing nothing while the log holds the only
        # line that explains the failure). Shells out to `pwsh`; skips honestly where absent.
        @{ Name = 'Command output digest'; Script = 'Tools/digest_test.py' },
        # The diff summary stands in for `git diff` in the loop, so a wrong one reads as a complete
        # description while hiding the file that matters: the rename that must not become two
        # entries, the binary count that must not raise, the touched line that must be attributed to
        # the declaration enclosing it, and the root that is only *inside* a repository (git answers
        # for the parent, which is the context flood the tool exists to prevent).
        @{ Name = 'Diff summary'; Script = 'Tools/diff_summary_test.py' },
        # The affected-suite picker decides what the inner loop does *not* run, so both
        # failure directions are pinned: a mapping too eager wastes the sweep it was meant
        # to save, and one too shy reports a green tick over an edit no test exercised.
        @{ Name = 'Affected suites'; Script = 'Tools/affected_tests_test.py' },
        # The review bundle is what a fresh-context review reads instead of four commands, so an
        # empty section is the failure that matters: "no open checklist" would read as "the spec is
        # met". The diff, the suite it reaches, the Check line under a box, the fenced example that
        # is not a task, and the missing ledger that must not imply green are each pinned.
        @{ Name = 'Review bundle'; Script = 'Tools/review_bundle_test.py' },
        # The caller lookup labels each reference with the declaration it sits in, and a wrong
        # label is worse than none: it sends the next turn to the wrong function. The
        # tightest-enclosing rule, the word boundary and the "index absent, hits still found"
        # case are pinned before the labels are trusted.
        @{ Name = 'Symbol reference lookup'; Script = 'Tools/find_refs_test.py' },
        # A data question is answered here instead of by reading `Data/json/`, so a wrong entry or
        # a cut that does not say it was cut is a wrong balance answer nobody has the file beside
        # to catch. The narrow answer, the dotted `--where`, the honest refusal and the truncation
        # note are each pinned in both directions.
        @{ Name = 'Data lookup'; Script = 'Tools/data_lookup_test.py' },
        # The stop gate is the one tool whose false pass is unrecoverable: it is what
        # certifies the other gates are still about this tree, so its four failure modes -
        # a FAIL line, an edit after the sweep, a deletion after it, a subset sweep passed
        # off as full - are pinned here, plus the ignored paths that must not fire.
        @{ Name = 'Stop gate (verify_done)'; Script = 'Tools/verify_done_test.py' },
        # The drift audit reads the flag table and the EventBus for the one thing a
        # file-level gate cannot see: a flag nothing gates, a signal nothing raises. Both
        # directions are pinned before the tool is trusted to answer, and the failure that
        # matters most - a tree with no runtime script left to read - is pinned as a failure.
        @{ Name = 'Entropy audit rules'; Script = 'Tools/audit_entropy_test.py' },
        # The gate report decides where a `retro` spends its next hour, so the three answers a
        # wrong number would corrupt are pinned: a skip is not a pass, a killed sweep's partial
        # line costs one line and not the history, and the slowest gate is the measured one.
        @{ Name = 'Gate history report'; Script = 'Tools/gate_stats_test.py' },
        # The one-call answer a reader gets instead of four lookups (index row, map doc, callers,
        # suites), so the two ways it can mislead are pinned: a symbol the index does not hold
        # must not be invented, and a cut must say how much it left out rather than read as
        # complete.
        @{ Name = 'Context pack'; Script = 'Tools/context_pack_test.py' },
        # A compaction summary is judged after the transcript it described is gone, so its four
        # probes (Recall, Artifact, Continuation, Preservation) are pinned in both directions - the
        # fact that must be kept, and the honest "nothing queued" that must not read as a miss. The
        # git listing is pinned at its worst: a root that is only *inside* a repository must be
        # refused instead of inheriting the parent's thousands of changed paths.
        @{ Name = 'Compaction summary check'; Script = 'Tools/verify_summary_test.py' },
        # The context budget makes an invisible cost visible, so its caps are asserted against the
        # anti-slop lint rather than against a literal: a drifted cap would report `ok` over a
        # steering file the gate already refuses, and a missing document must not read as free.
        @{ Name = 'Context budget'; Script = 'Tools/context_budget_test.py' },
        # The MCP server is the one tool whose output no human reads first: a framing or
        # notification mistake makes the client hang instead of printing a wrong answer, and the
        # result cap is what keeps one tool call from spending the window it exists to protect.
        # The protocol cases drive the real process over stdin/stdout, the way a client does.
        @{ Name = 'Repository MCP server'; Script = 'Tools/repo_mcp_test.py' },
        # The bounded search stands in for a recursive grep, and the failure a grep does not have is
        # the one that matters here: a capped list that does not count itself reads as a complete
        # answer. The cap, the generated-tree skip, the refused pattern and the named-file target are
        # pinned in the direction that misleads.
        @{ Name = 'Bounded search'; Script = 'Tools/search_bounded_test.py' },
        # The handoff is overwritten every session, so these two properties are the whole of what
        # stands between a lesson and oblivion: an archive that is idempotent (a duplicate row
        # turns "this keeps happening" into noise) and a count that treats the same approach
        # failing twice as recurrence, because a repeat is where a rule gets built.
        @{ Name = 'Session lessons'; Script = 'Tools/session_lessons_test.py' },
        # The task list makes "done" a passing command rather than a crossed box, so its two silent
        # failures are pinned: a task flipped done by the add alone, and a `--run` whose red check
        # still leaves it passing - the false proof a compaction summary would otherwise carry.
        @{ Name = 'Verification-gated tasks'; Script = 'Tools/task_progress_test.py' },
        # Pre-edit context hydration joins the feature map, the symbol index, the branch rules and the
        # affected suites, so a wrong join hands the turn the wrong files and it believes it is ready:
        # the empty join that must not read as "nothing to know", and the ADR that must not go unhinted
        # for a reason nobody wrote down, are both pinned.
        @{ Name = 'Task context hydration'; Script = 'Tools/hydrate_test.py' },
        # The inner-loop blueprint is the loop a headless session runs instead of an editor's
        # diagnostics, so its two silent failures are pinned: an edit that skipped the compile gate,
        # and a breaker that never fires - the same wrong edit retried until the turn ends.
        @{ Name = 'Devloop blueprint'; Script = 'Tools/devloop_test.py' },
        # The LSP typecheck is what a session runs instead of the engine between edits, so the way it
        # can mislead is by answering "clean" for a file it never actually looked at: Godot publishes
        # `file:///C%3A/...` where the client sends `file:///C:/...`, and a URI compared as a string
        # matches nothing while reporting success. The match, the unanswered file, the warning-is-an
        # -error policy and the closed port are each pinned in that direction, over a fake server on
        # an ephemeral loopback port so the suite needs no engine and no open project.
        @{ Name = 'LSP typecheck'; Script = 'Tools/godot_lsp_check_test.py' },
        # Detached job runner: the only way an agent with a fixed command budget awaits a sweep that
        # outlives it. A runner that reported a failed command as green would be worse than no runner,
        # so exit-code propagation, the verdict read back out of the log and the LOST job are pinned.
        # `Sequential` because it asserts wall-clock timing - a launch returns in under a second, a
        # 7 s sleep finishes before a 3 s poll - which is correct alone and flaky under the parallel
        # batch's load. Measured: it flaked exactly once that way before the marker existed.
        @{ Name = 'Background job runner'; Script = 'Tools/bg_run_test.py'; Sequential = $true },
        # The same budget on the other side of a commit: `gh pr checks` exits 8 while a check is
        # pending, so a hand-typed poll is a run of failed tool calls and the same command five
        # times in a row is what stopped a turn on a pull request that went green. Its two silent
        # failures are pinned - an empty check list or an answer that is not JSON reading as green.
        @{ Name = 'CI wait wrapper'; Script = 'Tools/wait_pr_checks_test.py' },
        # The pre-compaction transcript is what a summary paraphrases and `/smol` deletes, so the
        # search that recovers one fact from it is pinned in the two directions that mislead: a task
        # belonging to another checkout must not be claimed, and a client that persists no history
        # must say so rather than answer "no matches" - one of those facts is repairable.
        @{ Name = 'Transcript search'; Script = 'Tools/transcript_search_test.py' },
        # The loop guard's whole output is silence on a healthy session, so its dangerous directions
        # are pinned: a line printed for a session that opened each file once, a loop named with no
        # path in it, and a poisoned compaction summary counted as evidence rather than as a claim.
        @{ Name = 'Session health (re-read loop)'; Script = 'Tools/session_health_test.py' },
        # The board writer shares `kanban_tasks_data.kanban` with the Godot plugin, so its silent
        # failures are pinned: a duplicate `#code` (the handle an agent is told to trust), a
        # formatting drift that turns one edit into a whole-file diff, and media the editor would
        # import and the export plugin would ship.
        @{ Name = 'Kanban board CLI'; Script = 'Tools/kanban_board_test.py' },
        # The export scrubber rewrites the finished binary pack players unpack, so its
        # offset maths, metadata scrubbers and both audit directions are pinned: a wrong
        # rebuild corrupts the game, a lax audit passes the leak it exists to stop.
        @{ Name = 'Export pack sanitizer'; Script = 'Tools/sanitize_export_test.py' },
        # The pace ledger asks a human to stop working, so both ways it can be wrong are pinned: an
        # alarm on a healthy day, and a bedtime read off the wrong clock or the agent's own output.
        @{ Name = 'Sprint pace guard'; Script = 'Tools/sprint_tracker_test.py' },
        # The red team is the guardrails' own adversary: 22 realistic AI malfunctions - token
        # overruns, tool-substitution loops, edit oscillation, poisoned summaries, a breaker that
        # alternates steps - each scored against the shipped rule, so a blind spot cannot be
        # forgotten, only fixed. An EVADED row is the current state and passes; the tool's
        # `--strict` is the switch that turns the scorecard into a gate once a gap is closed.
        # `Sequential` because two rows launch real pwsh jobs and poll one of them, which is the
        # same wall-clock shape `bg_run_test.py` is marked for.
        @{ Name = 'Guardrail red team'; Script = 'Tools/redteam_guardrails_test.py'; Sequential = $true },

        # The workflow eval decides whether the *workflow* regressed, so its two dangerous
        # directions are pinned: a runtime change the picker answers with nothing must read as a
        # failure, and a record older than HEAD must be reported without judging this commit -
        # the same rule verify_done.ps1 applies to a sweep that ran before the last edit.
        @{ Name = 'Workflow eval'; Script = 'Tools/eval_workflow_test.py' },
        # The plan linter is the only gate that reads the brief an implementation turn acts on, and
        # both of its failures are silent: too lax and it says `OK` over the `add a fade` plan a fast
        # model then invents, too eager and the planner learns to skip it. Each rule is pinned with
        # one edit that breaks it, and the shipped template is pinned as *refused* - a template that
        # lints clean is a template nobody filled in.
        @{ Name = 'Plan handoff contract'; Script = 'Tools/check_plan_test.py' },
        # The research ingest decides what a Plan model sees of a page it was handed, and every way
        # it can be wrong is silent: a capture that keeps the cookie banner reads as content, a
        # digest that names no file sends the next turn looking, a transcript with invented stamps
        # cites a lie. The strip, the caption pick, the three transcript shapes and the write are
        # pinned offline - the suite fetches nothing, so a red gate is this tool and not the network.
        @{ Name = 'Research ingest'; Script = 'Tools/fetch_research_test.py' },
        # The fresh review is the one gate whose answer comes from a model, so its prompt
        # contract, its parser and its block-only-on-high threshold are pinned offline - the
        # suite never opens a socket, so a red gate here is this tool and not the network.
        @{ Name = 'Fresh review contract'; Script = 'Tools/fresh_review_test.py' }
    )
    if ($script:scopeDomains -contains 'tools') {
        if ($SequentialPython) {
            foreach ($suite in $pythonSuites) {
                Invoke-Gate -Name $suite.Name -FilePath $python.Source -Arguments @([string]$suite.Script)
            }
        }
        else {
            Invoke-GateParallel -PythonPath $python.Source -Suites $pythonSuites
        }
    }
    else {
        # The harness answers a question a game edit never asks, so a scoped sweep reports each
        # suite as skipped with the reason instead of spending ~130 s of wall clock on it.
        foreach ($suite in $pythonSuites) { Skip-Gate -Name $suite.Name -Reason $script:skipTools }
    }
    # The audit itself, once its rules are pinned above: a repository whose flags or
    # signals have drifted fails here instead of on the next reader who trusts them.
    Invoke-Gate -Name 'Entropy audit' -FilePath $python.Source -Arguments @('Tools/audit_entropy.py')
    # The committed plan is hand-edited prose no suite reads: a milestone with no date, a bet with
    # no scope, or a leftover `## Today` only surfaces on the day it costs the sprint. It lints
    # ROADMAP.md rather than Tools/, so -Scoped runs it every time: at 0.1 s it saves nothing and a
    # skipped run would let a ROADMAP.md edit ride a sweep whose scope line never covered it.
    Invoke-Gate -Name 'Roadmap lint' -FilePath $python.Source -Arguments @('Tools/sprint_tracker.py', '--check')
}

# The Python tooling is a gate suite in its own right - its output is read as evidence -
# and until this gate existed nothing checked it statically, so an
# undefined name or a comma that went missing between two string literals only surfaced
# when the tool ran. The rule set is Tools/ruff.toml and is scoped to defects rather
# than taste (the comment there says why the style rules are out of scope). It sits at
# zero findings, so a new one fails the run instead of joining an ignore list.
# Install with: `uv tool install ruff` or `python -m pip install ruff==0.17.6`.
Write-Host ''
Write-Host '=== Python lint (ruff) ===' -ForegroundColor Cyan
$ruff = Get-Command ruff -ErrorAction SilentlyContinue
if (-not $ruff) {
    Write-Host 'SKIPPED: ruff not found. Install with `uv tool install ruff` to run this locally; CI installs the pinned version on every pull request.' -ForegroundColor Yellow
    $skipped += 'Python lint'
}
else {
    Invoke-Gate -Name 'Python lint' -FilePath $ruff.Source -Arguments @('check', 'Tools/', '--config', 'Tools/ruff.toml')
}

# ruff only runs its `EXE` rules on Unix, so on Windows nothing in the gate above sees the
# pair CI fails on: a `Tools/*.py` with `#!` on line 1 that git stores as 100644. The
# promise is real - `./Tools/line_godot_slop.py` is a permission error on any Unix checkout
# - and the fact is in the index, so it is read straight out of `git ls-files -s` with no
# tool of its own. CI needs none of this: ruff checks it there, on the platform where it
# applies.
Write-Host ''
Write-Host '=== Python shebangs (exec bit) ===' -ForegroundColor Cyan
$git = Get-Command git -ErrorAction SilentlyContinue
if (-not $git) {
    Write-Host 'SKIPPED: git not found (the exec bit is recorded in the git index)' -ForegroundColor Yellow
    $skipped += 'Python shebangs (exec bit)'
    Add-GateResult -Name 'Python shebangs (exec bit)' -Status 'SKIP' -Detail 'git not found (the exec bit is recorded in the git index)'
}
else {
    # The arguments go in one literal at a time on purpose: a comma-separated array reaches
    # a native command as a single joined argument, so `& git 'ls-files', '-s'` fails with
    # "not a git command" and prints nothing at all - which would read as "no findings".
    $tracked = & $git.Source 'ls-files' '-s' '--' 'Tools/'
    # A tool written in this session is not in the index yet, and the order this repo mandates is
    # sweep -> `git add`, so an index-only read exempts the one file the sweep exists to judge (a
    # new `diff_summary.py` passed a full sweep while untracked and landed 644). Untracked paths are
    # read from the filesystem instead, where no exec bit exists yet - which is why the fix has to be
    # applied to the index, and why the hint below carries `--add`.
    $untracked = @(& $git.Source 'ls-files' '--others' '--exclude-standard' '--' 'Tools/')
    $checked = 0
    $notExecutable = @()
    foreach ($entry in $tracked) {
        # `<mode> <sha> <stage>\t<path>`, and the path keeps its own spaces in field 4.
        $field = $entry -split '\s+', 4
        if ($field.Count -lt 4) { continue }
        if (-not $field[3].EndsWith('.py')) { continue }
        $checked++
        if ($field[0] -eq '100755') { continue }
        if ((Get-Content -LiteralPath $field[3] -TotalCount 1 -ErrorAction SilentlyContinue) -like '#!*') {
            $notExecutable += $field[3]
        }
    }
    foreach ($path in $untracked) {
        $path = ([string]$path).Trim()
        if (-not $path.EndsWith('.py')) { continue }
        $checked++
        if ((Get-Content -LiteralPath $path -TotalCount 1 -ErrorAction SilentlyContinue) -like '#!*') {
            $notExecutable += $path
        }
    }
    if ($checked -eq 0) {
        Write-Host 'FAILED: no tracked Tools/*.py could be read - the exec bit was never checked.' -ForegroundColor Red
        $failed += 'Python shebangs (exec bit)'
        Add-GateResult -Name 'Python shebangs (exec bit)' -Status 'FAIL' -Detail 'no tracked Tools/*.py could be read'
    }
    elseif ($notExecutable.Count -eq 0) {
        Write-Host ('PASSED: Python shebangs (exec bit) - ' + $checked + ' tool(s) checked') -ForegroundColor Green
        # Recorded, not merely printed: a gate whose verdict never reaches the ledger is a gate the
        # stop gate and the retro cannot see, so a green run reads as one that never happened and a
        # red one as a mystery with no detail behind it.
        Add-GateResult -Name 'Python shebangs (exec bit)' -Status 'PASS' -Detail ($checked.ToString() + ' tool(s) checked')
    }
    else {
        Write-Host ('FAILED: ' + $notExecutable.Count + ' tool(s) carry a shebang that git does not mark executable:') -ForegroundColor Red
        foreach ($path in $notExecutable) { Write-Host ('  ' + $path) -ForegroundColor Red }
        Write-Host '  Fix: git update-index --add --chmod=+x <path>' -ForegroundColor DarkGray
        $failed += 'Python shebangs (exec bit)'
        Add-GateResult -Name 'Python shebangs (exec bit)' -Status 'FAIL' -Detail ($notExecutable[0] + ' is 100644; git update-index --add --chmod=+x it')
    }
}

# The telemetry-ingest Edge Function is TypeScript, and its row shapes, HTTP rules and
# the single ingest RPC call are unit tested with the Node the toolchain already has (no
# Deno, no network, no database). Same command the CI `validate` job runs.
Write-Host ''
Write-Host '=== Telemetry ingest tests (Node) ===' -ForegroundColor Cyan
$node = Get-Command node -ErrorAction SilentlyContinue
if ($script:scopeDomains -notcontains 'server') {
    Skip-Gate -Name 'Telemetry ingest tests' -Reason $script:skipServer
}
elseif (-not $node) {
    Write-Host 'FAILED: node not found (required for the telemetry-ingest suite)' -ForegroundColor Red
    $failed += 'Telemetry ingest tests'
}
else {
    Invoke-Gate -Name 'Telemetry ingest tests' -FilePath $node.Source -Arguments @('--test', 'Server/supabase/functions/telemetry-ingest/*.test.ts')
}

# The edge gateway (Server/gateway/) is the outermost rate-limit layer and is TypeScript
# too, so its request-handling logic is unit tested on the same Node - a fake KV namespace
# and a fake `fetch` stand in for the Cloudflare runtime. Same command the CI `validate`
# job runs.
Write-Host ''
Write-Host '=== Edge gateway tests (Node) ===' -ForegroundColor Cyan
if ($script:scopeDomains -notcontains 'server') {
    Skip-Gate -Name 'Edge gateway tests' -Reason $script:skipServer
}
elseif (-not $node) {
    Write-Host 'FAILED: node not found (required for the edge gateway suite)' -ForegroundColor Red
    $failed += 'Edge gateway tests'
}
else {
    Invoke-Gate -Name 'Edge gateway tests' -FilePath $node.Source -Arguments @('--test', 'Server/gateway/*.test.ts')
}

# index.ts is the one file the Node suite cannot import: it owns the
# `https://esm.sh/@supabase/supabase-js@2` import and the `Deno.serve` call. `deno
# check` typechecks it against the real client types, so the entrypoint is verified
# rather than eyeballed. Server/gateway/worker.ts is checked in the same pass: it is
# the other Deno-runtime entrypoint, and the Node suite can only reach its pure
# helpers, so its `Env` bindings and request-handler types would otherwise never be
# typechecked at all.
#
# The lockfile (functions/telemetry-ingest/deno.lock) pins the whole esm.sh dependency
# graph by integrity hash, and --frozen-lockfile makes a stale one fail here instead of
# resolving to whatever esm.sh serves that day. Regenerate it with:
#   deno cache --lock=Server/supabase/functions/telemetry-ingest/deno.lock Server/supabase/functions/telemetry-ingest/index.ts
# Install deno with:
#   curl.exe -sSL -o deno.zip https://github.com/denoland/deno/releases/latest/download/deno-x86_64-pc-windows-msvc.zip
#   Expand-Archive deno.zip -DestinationPath "$env:USERPROFILE\Tools\bin" -Force
Write-Host ''
Write-Host '=== Deno entrypoint types (deno check) ===' -ForegroundColor Cyan
$deno = Get-Command deno -ErrorAction SilentlyContinue
if ($script:scopeDomains -notcontains 'server') {
    Skip-Gate -Name 'Deno entrypoint types' -Reason $script:skipServer
}
elseif (-not $deno) {
    Write-Host 'FAILED: deno not found (required for `deno check` on the two Deno entrypoints).' -ForegroundColor Red
    Write-Host '       See the install command in the comment above this gate.' -ForegroundColor DarkGray
    $failed += 'Deno entrypoint types'
}
else {
    $denoArgs = @(
        'check',
        '--lock=Server/supabase/functions/telemetry-ingest/deno.lock',
        '--frozen-lockfile',
        'Server/supabase/functions/telemetry-ingest/index.ts',
        'Server/gateway/worker.ts'
    )
    Invoke-Gate -Name 'Deno entrypoint types' -FilePath $deno.Source -Arguments $denoArgs
}

# .github/workflows/ is the pipeline that guards main, and a mistake in it is invisible
# until GitHub refuses to run the job: a `needs.<job>.outputs` that does not exist, an
# expression that never resolves, a `run:` line that is not valid bash. actionlint parses
# the YAML, the expression grammar and the embedded shell, so a broken workflow fails
# here instead of on the pull request that depends on it. It reads .github/workflows/
# from the working directory, so it takes no arguments.
# Install the upstream build CI pins, not `scoop install actionlint` (the scoop manifest
# resolves to the kjanat/actionlint fork, a different binary from the one CI verifies):
#   $v = '1.7.12'
#   curl.exe -sSL -o "$env:TEMP\actionlint.zip" "https://github.com/rhysd/actionlint/releases/download/v$v/actionlint_${v}_windows_amd64.zip"
#   curl.exe -sSL -o "$env:TEMP\actionlint_sums.txt" "https://github.com/rhysd/actionlint/releases/download/v$v/actionlint_${v}_checksums.txt"
#   # check the zip against the published `windows_amd64` line before extracting
#   Expand-Archive "$env:TEMP\actionlint.zip" -DestinationPath "$env:USERPROFILE\Tools\bin" -Force
Write-Host ''
Write-Host '=== Workflow lint (actionlint) ===' -ForegroundColor Cyan
$actionlint = Get-Command actionlint -ErrorAction SilentlyContinue
if ($script:scopeDomains -notcontains 'ci') {
    # Both halves are named even though only one gate ran: a ledger that dropped the shellcheck
    # row would read as "the workflow lint passed" over a scope that never looked at it.
    Skip-Gate -Name 'Workflow lint' -Reason $script:skipCi
    Skip-Gate -Name 'Workflow lint (shellcheck)' -Reason $script:skipCi
}
elseif (-not $actionlint) {
    Write-Host 'SKIPPED: actionlint not found. Use the curl.exe recipe in the comment above to run this locally; CI downloads the pinned release on every pull request.' -ForegroundColor Yellow
    $skipped += 'Workflow lint'
}
else {
    # actionlint hands the shell embedded in a `run:` block to shellcheck, and checks only
    # the YAML and the expression grammar when shellcheck is not on PATH - silently, which
    # is how an `SC2024`-class finding (a redirect that `sudo` never sees) reached CI. The
    # gap is reported as a skip so a trimmed run can never be read as a fully green one.
    #
    # The pair used to have a Windows failure mode with no verdict at all: it stood still on
    # `.github/workflows/deploy_gateway.yml` (the run block that renders wrangler.toml), so the
    # sweep never finished and reported nothing. A hang is worse than either answer, so this gate
    # keeps a clock; when it runs out the shell half is reported as a SKIP and the
    # YAML/expression half is still checked, which is what a person can act on. The hang itself is
    # fixed at its cause - see the note under `$useShellcheck` - so the clock no longer fires here.
    $shellcheck = Get-Command shellcheck -ErrorAction SilentlyContinue
    $shellcheckExe = ''
    if ($shellcheck) { $shellcheckExe = $shellcheck.Source }
    # scoop installs a shim in `shims\` that re-spawns the real binary; handing actionlint
    # the real executable keeps one process between the two gates.
    $shellcheckDir = Split-Path -Parent $shellcheckExe
    if ($shellcheckExe -and (Split-Path -Leaf $shellcheckDir) -eq 'shims') {
        $scoopRoot = Split-Path -Parent $shellcheckDir
        $realShellcheck = Join-Path $scoopRoot 'apps\shellcheck\current\shellcheck.exe'
        if (Test-Path -LiteralPath $realShellcheck) { $shellcheckExe = $realShellcheck }
    }
    if (-not $shellcheckExe) {
        Write-Host 'WARNING: shellcheck not found - the shell embedded in a `run:` block is NOT being checked.' -ForegroundColor Yellow
        Write-Host '         Install with `scoop install shellcheck` to get the answer CI gives.' -ForegroundColor DarkGray
        $skipped += 'Workflow lint (shellcheck)'
    }
    $useShellcheck = [bool]$shellcheckExe
    # This gate used to skip itself on Windows, and the cause was never the tool: a Windows pipe
    # buffer is 4,096 bytes, and actionlint fills the pipe with a whole `run:` block before reading
    # the answer, so one workflow carrying more prose than that deadlocked every sweep. Measured
    # here: 4,095 B answers in 0.05 s, 4,200 B never returns. `deploy_gateway.yml` keeps its
    # explanation above the step and its shell at ~3.5 KB now, so the pair answers in under a second
    # on all eight workflows and the real check runs locally; the clock below is only a backstop.
    # Never launch actionlint bare: with no `-shellcheck=` it looks shellcheck up on PATH by itself and
    # hangs on the same workflow, which is the hang this gate is trying to avoid - measured on this
    # machine, a bare `actionlint` was still running after 300 s while `-shellcheck=` returned at once.
    $lintArguments = @('-shellcheck=')
    if ($useShellcheck) { $lintArguments = @('-shellcheck=' + $shellcheckExe) }
    # A clock is the fallback for a pair this file has not met yet, not the normal path: the
    # known-slow pair is skipped above, so this only has to outlast the YAML and expression pass.
    $lintClockMs = 15000
    $lintStart = [System.Diagnostics.ProcessStartInfo]::new()
    $lintStart.FileName = $actionlint.Source
    $lintStart.UseShellExecute = $false
    $lintStart.CreateNoWindow = $true
    $lintStart.RedirectStandardOutput = $true
    $lintStart.RedirectStandardError = $true
    $lintStart.StandardOutputEncoding = [System.Text.Encoding]::UTF8
    $lintStart.StandardErrorEncoding = [System.Text.Encoding]::UTF8
    foreach ($argument in $lintArguments) { $lintStart.ArgumentList.Add([string]$argument) }
    # This gate runs its own process instead of going through Invoke-Gate, so it has to record its own
    # verdict: an unrecorded pass is simply absent from the ledger, which is the one thing
    # reports/gate_history.jsonl and Tools/verify_done.ps1 read to decide what was actually judged.
    $lintWatch = [System.Diagnostics.Stopwatch]::StartNew()
    $lint = [System.Diagnostics.Process]::Start($lintStart)
    $lintOut = $lint.StandardOutput.ReadToEndAsync()
    $lintErr = $lint.StandardError.ReadToEndAsync()
    $timedOut = -not $lint.WaitForExit($lintClockMs)
    if ($timedOut) {
        $lint.Kill($true)
        $lint.WaitForExit()
    }
    if ($timedOut -and $useShellcheck) {
        Write-Host 'WARNING: actionlint did not finish with shellcheck; the shell in a `run:` block is NOT checked in this run.' -ForegroundColor Yellow
        $skipped += 'Workflow lint (shellcheck)'
        Add-GateResult -Name 'Workflow lint (shellcheck)' -Status 'SKIP' -Detail 'actionlint did not finish with shellcheck inside the clock'
        # The retry replaces the argument instead of adding a second one: this is the list the first
        # attempt ran with, so appending left the slow pair in place and left the retry depending on a
        # flag parser that happens to take the last of two `-shellcheck=` values.
        $lintStart.ArgumentList.Clear()
        $lintStart.ArgumentList.Add('-shellcheck=')
        # WHY: the retry runs without shellcheck, so the PASS below must not claim it did.
        $useShellcheck = $false
        $lint = [System.Diagnostics.Process]::Start($lintStart)
        $lintOut = $lint.StandardOutput.ReadToEndAsync()
        $lintErr = $lint.StandardError.ReadToEndAsync()
        $timedOut = -not $lint.WaitForExit($lintClockMs)
        if ($timedOut) {
            $lint.Kill($true)
            $lint.WaitForExit()
        }
    }
    $lintWatch.Stop()
    $lintDurationMs = [int]$lintWatch.ElapsedMilliseconds
    if ($timedOut) {
        $lintClockText = ('no verdict in ' + [int]($lintClockMs / 1000) + 's')
        Write-Host ('FAILED: Workflow lint (' + $lintClockText + ')') -ForegroundColor Red
        $failed += 'Workflow lint'
        Add-GateResult -Name 'Workflow lint' -Status 'FAIL' -Detail $lintClockText -DurationMs $lintDurationMs
    }
    else {
        $lintCode = $lint.ExitCode
        $lintFirstLine = ''
        foreach ($block in @($lintOut.Result, $lintErr.Result)) {
            if (-not $block -or $block.Trim().Length -eq 0) { continue }
            if ($lintCode -ne 0) { Write-Output $block.TrimEnd() }
            foreach ($line in ([string]$block -split "`r?`n")) {
                if ($line.Trim().Length -gt 0) { $lintFirstLine = $line.Trim(); break }
            }
            if ($lintFirstLine) { break }
        }
        if ($lintCode -ne 0) {
            Write-Host ('FAILED (exit ' + $lintCode + '): Workflow lint') -ForegroundColor Red
            $failed += 'Workflow lint'
            Add-GateResult -Name 'Workflow lint' -Status 'FAIL' -Detail $lintFirstLine -DurationMs $lintDurationMs
        }
        else {
            Write-Host 'PASSED: Workflow lint' -ForegroundColor Green
            Add-GateResult -Name 'Workflow lint' -Status 'PASS' -DurationMs $lintDurationMs
            # Recorded, not merely implied by the gate above: the ledger is what a retro reads to
            # tell "shellcheck checked the shell" from "shellcheck was never on PATH".
            if ($useShellcheck) {
                Add-GateResult -Name 'Workflow lint (shellcheck)' -Status 'PASS' -Detail 'shellcheck read the shell in every `run:` block' -DurationMs $lintDurationMs
            }
        }
    }
}

# Nothing scanned for committed secrets before this gate. The repository carries a
# Supabase service-role key, a Cloudflare Worker secret and a telemetry endpoint, and a
# key pasted into a config or a test fixture is a live credential the moment it lands -
# a review reads a diff for intent, not for a 40-character string. `git` mode walks the
# whole history, so a secret deleted in a later commit is still caught. `--redact` keeps
# the value itself out of the log.
# Install with: `scoop install gitleaks`.
Write-Host ''
Write-Host '=== Secret scan (gitleaks) ===' -ForegroundColor Cyan
$gitleaks = Get-Command gitleaks -ErrorAction SilentlyContinue
if (-not $gitleaks) {
    Write-Host 'SKIPPED: gitleaks not found. Install with `scoop install gitleaks` to run this locally; CI downloads the pinned release on every pull request.' -ForegroundColor Yellow
    $skipped += 'Secret scan'
}
else {
    Invoke-Gate -Name 'Secret scan' -FilePath $gitleaks.Source -Arguments @('git', '.', '--no-banner', '--redact')
}

# HANG: `pg_ctl start` returns as soon as the server it forked is up, but on Windows that server
# inherits the write end of the pipe a `& pg_ctl ... 2>&1 | Out-Null` waits to see closed, so the
# pipeline never ends. Wait on the pg_ctl *process*: the daemon keeps the pipe, not the handle.
function Invoke-ClusterControl {
    param(
        [string]$FilePath,
        [string[]]$Arguments,
        [int]$ClockMs = 45000
    )
    $info = [System.Diagnostics.ProcessStartInfo]::new()
    $info.FileName = $FilePath
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    $info.StandardOutputEncoding = [System.Text.Encoding]::UTF8
    $info.StandardErrorEncoding = [System.Text.Encoding]::UTF8
    foreach ($argument in $Arguments) { $info.ArgumentList.Add([string]$argument) }
    $control = [System.Diagnostics.Process]::Start($info)
    $outTask = $control.StandardOutput.ReadToEndAsync()
    $errTask = $control.StandardError.ReadToEndAsync()
    $timedOut = -not $control.WaitForExit($ClockMs)
    if ($timedOut) {
        $control.Kill($true)
        $control.WaitForExit()
    }
    # AFTER: a drained pipe only exists once the command ended, so a daemon still holding the write
    # end would be a read that never returns - the wait this function exists to avoid.
    $output = ''
    if ($outTask.IsCompleted) { $output = $outTask.Result }
    if ($errTask.IsCompleted) { $output = ($output + "`n" + $errTask.Result).Trim() }
    $exitCode = if ($timedOut) { -1 } else { $control.ExitCode }
    return [pscustomobject]@{ ExitCode = $exitCode; TimedOut = $timedOut; Output = $output.Trim() }
}

# The migrations were, until this gate existed, only ever *read*: `create or replace
# view` cannot add a column in the middle of a view, so
# Server/supabase/migrations/004_flag_cohorts_by_balance.sql never applied to a fresh
# database at all - `supabase db push` stopped there, before 005 or 006 ran. This
# applies 001-019 in order to a real PostgreSQL server and then asserts what the views
# answer, that the ingest RPC writes each half of a record once, in one transaction, that
# the rate-limit counter (010, 017) counts and resets, and that the API roles are actually
# held out of the tables, views and RPCs while `service_role` is actually let in - using the
# fixtures Tools/analyze_telemetry_test.py already covers. Same gate the CI `validate` job
# runs.
#
# `psql` is not part of the toolchain this repo installs, and the assertion file runs in
# CI on every pull request, so a machine without it reports a SKIP rather than a failure
# - but the skip is always printed. Connection settings come from libpq's own
# environment (PGHOST / PGUSER / PGPASSWORD); the scratch database is dropped and
# recreated, so nothing else on the server is touched.
#
# libpq defaults PGUSER to the operating-system account, which is usually not a role on a
# stock local PostgreSQL - the installer creates `postgres` - so an unset PGUSER fails with
# `role "<you>" does not exist` rather than anything that names the real problem. An
# explicit PGUSER still wins; otherwise the calls pass `-U postgres` and say so.
Write-Host ''
Write-Host '=== Migration parity (PostgreSQL) ===' -ForegroundColor Cyan
$psql = Get-Command psql -ErrorAction SilentlyContinue
if ($script:scopeDomains -notcontains 'server') {
    Skip-Gate -Name 'Migration parity' -Reason $script:skipServer
}
elseif (-not $psql) {
    Write-Host 'SKIPPED: psql not found. Install PostgreSQL 13+ and set PGHOST/PGUSER/PGPASSWORD to run this locally; CI runs it on every pull request.' -ForegroundColor Yellow
    $skipped += 'Migration parity'
}
else {
    $scratchDb = 'telemetry_test'
    # `-w` never prompts: a password the environment does not supply must fail the gate, not wait
    # on a terminal the sweep does not own - which is a hung sweep instead of a red gate.
    $psqlArgs = @('-v', 'ON_ERROR_STOP=1', '-w')
    if ([string]::IsNullOrWhiteSpace($env:PGUSER)) {
        $psqlArgs += @('-U', 'postgres')
        Write-Host '  PGUSER is not set, so psql connects as `postgres`. Set PGUSER to use another role.' -ForegroundColor DarkGray
    }
    # A stopped local server is an environment gap exactly like a missing `psql`, and CI runs
    # this gate on every pull request. Probing first means the summary says SKIPPED - loudly,
    # with libpq's own reason - instead of painting the whole sweep red for a service the
    # machine simply is not running, which is how a real migration break gets ignored.
    $probeOutput = & $psql.Source @psqlArgs '-d' 'postgres' '-q' '-c' 'select 1' 2>&1 | Out-String
    $startedServer = $false
    $serverLog = Join-Path ([System.IO.Path]::GetTempPath()) ('preflight-pg-' + [guid]::NewGuid().ToString('N') + '.log')
    $pgCtl = $null
    $pgData = ''
    if ($LASTEXITCODE -ne 0) {
        # The commonest gap on a Scoop checkout is a cluster that is installed and initialized but
        # idle, so the gate starts it for its own duration and stops it in the `finally` below. That
        # turns a permanent SKIP into a real answer without leaving a service running that the
        # machine's owner did not ask for - and a server somebody else started is never touched.
        $pgCtl = Get-Command pg_ctl -ErrorAction SilentlyContinue
        if (-not [string]::IsNullOrWhiteSpace($env:PGDATA) -and (Test-Path -LiteralPath (Join-Path $env:PGDATA 'PG_VERSION'))) {
            $pgData = $env:PGDATA
        }
        else {
            # Scoop keeps the cluster beside the versioned install: apps\postgresql\current\bin -> persist\postgresql\data.
            $appDir = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $psql.Source))
            $scoopRoot = Split-Path -Parent (Split-Path -Parent $appDir)
            $candidate = Join-Path $scoopRoot 'persist\postgresql\data'
            if (Test-Path -LiteralPath (Join-Path $candidate 'PG_VERSION')) { $pgData = $candidate }
        }
        if ($pgCtl -and $pgData) {
            Write-Host ('  no server answered; starting the local cluster at ' + $pgData + ' for this gate') -ForegroundColor DarkGray
            $pgStart = Invoke-ClusterControl -FilePath $pgCtl.Source -Arguments @('-D', $pgData, '-l', $serverLog, '-t', '30', '-w', 'start')
            if ($pgStart.ExitCode -eq 0) {
                $startedServer = $true
                $probeOutput = & $psql.Source @psqlArgs '-d' 'postgres' '-q' '-c' 'select 1' 2>&1 | Out-String
            }
            else {
                # The skip below prints this, so a cluster that refuses to come up names its own
                # reason instead of leaving the reader with a bare "no server answered".
                $startFailure = if ($pgStart.TimedOut) { 'pg_ctl start gave no verdict inside 45s' } else { $pgStart.Output }
                $probeOutput = ($probeOutput.TrimEnd() + "`n" + $startFailure).Trim()
            }
        }
    }
    try {
        if ($LASTEXITCODE -ne 0) {
            Write-Host 'SKIPPED: no PostgreSQL server answered; CI runs this gate on every pull request.' -ForegroundColor Yellow
            foreach ($probeLine in ($probeOutput.Trim() -split "\r?\n")) {
                if ($probeLine.Trim().Length -gt 0) { Write-Host ('  ' + $probeLine.Trim()) -ForegroundColor DarkGray }
            }
            $skipped += 'Migration parity'
            # Recorded with its own reason: the reconciliation at the end labels an unrecorded skip
            # `missing tool`, and here the tool is installed - it is the server that did not answer.
            Add-GateResult -Name 'Migration parity' -Status 'SKIP' -Detail 'no PostgreSQL server answered (CI runs it on every pull request)'
        }
        else {
            $migrationOk = $true
            $applied = 0
            & $psql.Source @psqlArgs '-d' 'postgres' '-q' '-c' ("drop database if exists $scratchDb with (force)")
            if ($LASTEXITCODE -ne 0) { $migrationOk = $false }
            if ($migrationOk) {
                & $psql.Source @psqlArgs '-d' 'postgres' '-q' '-c' ("create database $scratchDb")
                if ($LASTEXITCODE -ne 0) { $migrationOk = $false }
            }
            # The three API roles a hosted project already has; Server/supabase/tests/supabase_roles.sql
            # says why they have to exist *before* the chain. Migrations 008-022 state their privilege
            # boundary behind `if exists (select 1 from pg_roles ...)` guards, so without these the whole
            # boundary is a no-op here and this gate could never see it - which is how 018's missing
            # `service_role` grant reached production. Idempotent: an existing role (a local
            # `supabase start` cluster, say) is noticed and left exactly as it is, and nothing is dropped.
            if ($migrationOk) {
                & $psql.Source @psqlArgs '-d' $scratchDb '-q' '-f' 'Server/supabase/tests/supabase_roles.sql'
                if ($LASTEXITCODE -ne 0) { $migrationOk = $false }
            }

            if ($migrationOk) {
                foreach ($migration in (Get-ChildItem -LiteralPath 'Server/supabase/migrations' -Filter '*.sql' | Sort-Object Name)) {
                    Write-Host ('  applying ' + $migration.Name) -ForegroundColor DarkGray
                    & $psql.Source @psqlArgs '-d' $scratchDb '-q' '-f' $migration.FullName
                    if ($LASTEXITCODE -ne 0) { $migrationOk = $false; break }
                    $applied++
                }
            }
            if ($migrationOk) {
                & $psql.Source @psqlArgs '-d' $scratchDb '-f' 'Server/supabase/tests/migrations_test.sql'
                if ($LASTEXITCODE -ne 0) { $migrationOk = $false }
            }
            if ($migrationOk) {
                Write-Host 'PASSED: Migration parity' -ForegroundColor Green
                # Printed and recorded: a verdict that never reaches the ledger is one the stop
                # gate and the retro cannot see, so this gate would read as never having run.
                Add-GateResult -Name 'Migration parity' -Status 'PASS' -Detail ([string]$applied + ' migration(s) applied in order to a scratch database')
            }
            else {
                Write-Host 'FAILED: Migration parity' -ForegroundColor Red
                Add-GateResult -Name 'Migration parity' -Status 'FAIL' -Detail ('stopped at migration ' + [string]($applied + 1) + ' - see the psql output above')
                $failed += 'Migration parity'
            }
        }
    }
    finally {
        if ($startedServer) {
            $pgStop = Invoke-ClusterControl -FilePath $pgCtl.Source -Arguments @('-D', $pgData, '-m', 'fast', '-t', '30', '-w', 'stop')
            if ($pgStop.ExitCode -eq 0) {
                Write-Host '  stopped the local PostgreSQL cluster this gate started.' -ForegroundColor DarkGray
            }
            else {
                Write-Host ('WARNING: the cluster this gate started may still be up - `pg_ctl -D ' + $pgData + ' -m fast -w stop`') -ForegroundColor Yellow
            }
        }
        if (Test-Path -LiteralPath $serverLog) {
            Remove-Item -LiteralPath $serverLog -Force -ErrorAction SilentlyContinue
        }
    }
}

# -Snapshots renders the canonical UI screens with the real OpenGL renderer (the
# headless gates cannot see pixels) and sanity-checks the PNGs. Off by default:
# it opens a window and is slower than every other gate together. `--fixed-fps 60` is
# deliberate: with a wall-clock delta the shots are not reproducible, so they cannot be
# compared against a baseline with `python Tools/compare_snapshots.py`.
if ($Snapshots) {
    Write-Host ''
    Write-Host '=== UI snapshots (rendered) ===' -ForegroundColor Cyan
    $snapArgs = @('--audio-driver', 'Dummy', '--position', '-4000,-4000', '--fixed-fps', '60', '--path', '.', 'res://Tools/snapshot_runner.tscn')
    Invoke-Gate -Name 'UI snapshots' -FilePath $godotExe -Arguments $snapArgs -PassSuffix ' (reports/ui-snapshots/)'
}

# -Playtest is the one gate that can see an *interaction* bug: it opens the real battle
# scene and drives it with real mouse and keyboard input (Tools/playtest_runner.tscn),
# asserting what each event actually reached - the consent gate blocks the top bar and
# releases it, the Settings slider is dragged, F1 opens the tester palette, a cancelled
# drag hands its card back and a dropped card merges. A headless gate and the pixel
# snapshots cannot see any of that, which is how a backdrop left over the buttons reaches
# a screenshot-perfect build. Off by default like -Snapshots, because it opens a window;
# the CI `project` job runs it on every pull request.
if ($Playtest) {
    Write-Host ''
    Write-Host '=== UI playtest (real input) ===' -ForegroundColor Cyan
    $playArgs = @('--audio-driver', 'Dummy', '--position', '-4000,-4000', '--fixed-fps', '60', '--path', '.', 'res://Tools/playtest_runner.tscn')
    Invoke-Gate -Name 'UI playtest' -FilePath $godotExe -Arguments $playArgs -PassSuffix ' (reports/ui-playtest/)'
}

# -FontProbe measures text sharpness where it goes wrong: a 1280-wide design canvas on a
# 1200 px panel is drawn at 0.9375, and the engine's automatic font oversampling follows that
# scale down, so a 12 px caption is rasterised below one physical pixel per stem. The probe
# renders that shape twice - automatic density, then the shipped FontOversampling policy -
# and fails unless the policy is clearly crisper. Off by default like -Snapshots, because it
# opens a window; the CI `project` job runs `-- --gate` on every pull request.
if ($FontProbe) {
    Write-Host ''
    Write-Host '=== Font sharpness (rendered) ===' -ForegroundColor Cyan
    $probeArgs = @('--audio-driver', 'Dummy', '--position', '-4000,-4000', '--fixed-fps', '60', '--path', '.', 'res://Tools/font_probe.tscn', '--', '--gate')
    Invoke-Gate -Name 'Font sharpness' -FilePath $godotExe -Arguments $probeArgs -PassSuffix ' (reports/font-probe/)'
}

# -Review is the optional second-pass diff review. It is deliberately not one of the
# CI gates: CI posts the same report as a pull-request comment, while -Review (with
# --strict) fails locally on the high-signal rules so a branch can be fixed first.
if ($Review) {
    Write-Host ''
    Write-Host '=== Second-pass review (-Review) ===' -ForegroundColor Cyan
    Invoke-Gate -Name 'Second-pass review' -FilePath $godotExe -Arguments $reviewArgs
}

# -Mutation flips the comparison each trunk line the branch adds guards and names the suites
# that still pass - the one mechanical way to see an assertion that proves nothing. Off by
# default like -Snapshots: one headless launch per mutant is the slowest gate here.
if ($Mutation) {
    Write-Host ''
    Write-Host '=== Diff mutation check (-Mutation) ===' -ForegroundColor Cyan
    Invoke-Gate -Name 'Diff mutation check' -FilePath $PythonPath -Arguments @('Tools/mutate_diff.py', '--base', 'origin/main')
}

Write-Host ''
if ($skipped.Count -gt 0) {
    Write-Host ('PRE-FLIGHT SKIPPED (missing tool, or a domain -Scoped left out; CI runs them): ' + ($skipped -join ', ')) -ForegroundColor Yellow
}
Write-Host ''
Write-GateSummary
Update-SessionSnapshot
if ($failed.Count -gt 0) {
    Write-Host ('PRE-FLIGHT FAILED: ' + ($failed -join ', ')) -ForegroundColor Red
    exit 1
}

if ($skipped.Count -gt 0) {
    Write-Host ('PRE-FLIGHT PASSED: every gate that could run is green (' + $skipped.Count + ' skipped).') -ForegroundColor Green
    exit 0
}

Write-Host 'PRE-FLIGHT PASSED: every gate is green.' -ForegroundColor Green
exit 0
