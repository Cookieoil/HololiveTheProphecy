#!/usr/bin/env pwsh
# Run one gdUnit4 suite, because the whole sweep is the wrong loop for a single edit:
# res://GDTest is dozens of suites and hundreds of PASSED lines, and in an agent session
# that output is the scarce resource - it buys nothing and costs context.
#
# Usage:
#   pwsh -File Tools/run_test.ps1 -List
#   pwsh -File Tools/run_test.ps1 -Suite CardTest
#   pwsh -File Tools/run_test.ps1 -Suite res://GDTest/CardTest.gd -Full
#   pwsh -File Tools/run_test.ps1 -Changed                 # only the suites the diff reaches
#   pwsh -File Tools/run_test.ps1 -Changed -Digest          # ...and one line for a green run
#   pwsh -File Tools/run_test.ps1 -All                     # the same sweep as gate 4
#   pwsh -File Tools/run_test.ps1 -Suite CardTest -Godot 'C:\path\to\godot.exe'
#
# A green run prints only the statistics block; a failing run prints from the first failure
# marker to the end, so the assertion and its stack survive without replaying the hundreds of
# PASSED lines above it. -Digest sums a green run's per-suite statistics into one line, which is
# what a `-Changed` run on a trunk edit needs: 28 suite blocks and their sum say the same thing,
# and only one of them fits a context window. The whole log is written to reports/test-logs/
# either way and named on the last line, so a clue outside the excerpt is one read away instead
# of a re-run. A failing run keeps the failure excerpt under -Digest too - there the per-suite
# detail is the answer.
#
# Exit codes: 0 all green, 1 a test failed, 2 the suite name did not resolve.
param(
    [string]$Suite = '',
    [string]$Godot = 'godot',
    [switch]$All,
    [switch]$List,
    [switch]$Changed,
    [switch]$Full,
    [switch]$Digest
)

$ErrorActionPreference = 'Continue'

if ($Full -and $Digest) {
    Write-Host 'run_test.ps1: -Full and -Digest answer opposite questions; pick one.' -ForegroundColor Red
    exit 2
}

$repoRoot = Split-Path -Parent $PSScriptRoot
$testDir = Join-Path $repoRoot 'GDTest'

function Get-SuiteNames {
    Get-ChildItem -LiteralPath $testDir -Filter '*.gd' | ForEach-Object { $_.BaseName } | Sort-Object
}

# A green suite run is the moment a session is most likely to be compacted (the loop is closed,
# the next task is picked), so the note is refreshed here from the tree the run proved. It is
# not a check: a failure inside the snapshot is swallowed, and it runs in this process so a
# single-suite loop does not pay a second PowerShell start.
function Update-SessionSnapshot {
    $sessionContext = Join-Path $PSScriptRoot 'session_context.ps1'
    if (-not (Test-Path -LiteralPath $sessionContext)) { return }
    try { & $sessionContext -Snapshot -Quiet | Out-Null } catch { }
}

if ($List) {
    Get-SuiteNames
    exit 0
}

# `CardTest`, `CardTest.gd`, `GDTest/CardTest.gd` and `res://GDTest/CardTest.gd` name the
# same suite: a bare name is what a failure banner or a review comment hands you.
function Resolve-Suite([string]$requestedPath) {
    $path = $requestedPath.Trim()
    if ($path.StartsWith('res://')) { $path = $path.Substring(6) }
    if (-not $path.EndsWith('.gd')) { $path = $path + '.gd' }
    if (-not $path.Contains('/')) { $path = 'GDTest/' + $path }
    $onDisk = Join-Path $repoRoot ($path -replace '/', [System.IO.Path]::DirectorySeparatorChar)
    if (-not (Test-Path -LiteralPath $onDisk)) { return '' }
    return 'res://' + ($path -replace '\\', '/')
}

# -Changed asks Tools/affected_tests.py, which reads the diff and names the suites that can
# see it: the convention `<Stem>Test`, a suite whose text names the script or scene, and a
# changed suite itself. It answers ALL when the change reaches every suite (the data files,
# project.godot) and nothing at all when no suite can see it - which is an answer, not a
# failure, because the edit belongs to Tools/quick_check.ps1's loop instead.
$targets = @()
if ($All -and ($Changed -or -not [string]::IsNullOrWhiteSpace($Suite))) {
    Write-Host 'run_test.ps1: -All, -Suite and -Changed answer different questions; pick one.' -ForegroundColor Red
    exit 2
}
if ($All) {
    $targets = @('res://GDTest')
}
elseif ($Changed) {
    if (-not [string]::IsNullOrWhiteSpace($Suite)) {
        Write-Host 'run_test.ps1: -Changed and -Suite answer different questions; pick one.' -ForegroundColor Red
        exit 2
    }
    $python = Get-Command python -ErrorAction SilentlyContinue
    if (-not $python) { $python = Get-Command python3 -ErrorAction SilentlyContinue }
    if (-not $python) { $python = Get-Command py -ErrorAction SilentlyContinue }
    if (-not $python) {
        Write-Host 'run_test.ps1: python not found, and Tools/affected_tests.py is what reads the diff.' -ForegroundColor Red
        exit 2
    }
    $picked = @(& $python.Source (Join-Path $PSScriptRoot 'affected_tests.py') '--root' $repoRoot 2>&1)
    if ($LASTEXITCODE -ne 0) {
        Write-Host ('run_test.ps1: Tools/affected_tests.py could not read the diff: ' + ($picked -join ' ')) -ForegroundColor Red
        exit 2
    }
    # affected_tests.py explains an escalated ALL on stderr; that note is not a suite name,
    # so it is dropped here rather than handed to Resolve-Suite as one.
    $picked = @($picked | ForEach-Object { ([string]$_).Trim() } | Where-Object { $_ -ne '' })
    $notes = @($picked | Where-Object { $_.StartsWith('affected_tests:') })
    $picked = @($picked | Where-Object { -not $_.StartsWith('affected_tests:') })
    foreach ($note in $notes) { Write-Host $note -ForegroundColor DarkGray }
    if ($picked -contains 'ALL') {
        Write-Host 'Changed: the diff reaches every suite (shared data, project settings, or shared code).' -ForegroundColor DarkGray
        $targets = @('res://GDTest')
    }
    elseif ($picked.Count -eq 0) {
        Write-Host 'run_test.ps1: no suite sees this diff - Tools/quick_check.ps1 is the loop for it.' -ForegroundColor DarkGray
        exit 0
    }
    else {
        foreach ($name in $picked) {
            $resolved = Resolve-Suite $name
            if ($resolved -eq '') {
                Write-Host ('run_test.ps1: affected_tests.py named "' + $name + '", which is not a suite.') -ForegroundColor Red
                exit 2
            }
            $targets += $resolved
        }
    }
}
else {
    if ([string]::IsNullOrWhiteSpace($Suite)) {
        Write-Host 'run_test.ps1: name a suite with -Suite <name>, take the ones the diff reaches' -ForegroundColor Red
        Write-Host '  with -Changed, or sweep them all with -All.' -ForegroundColor Red
        Write-Host ('  suites: ' + ((Get-SuiteNames) -join ', ')) -ForegroundColor DarkGray
        exit 2
    }
    $resolved = Resolve-Suite $Suite
    if ($resolved -eq '') {
        Write-Host ('run_test.ps1: no suite matches "' + $Suite + '". Run -List to see them.') -ForegroundColor Red
        exit 2
    }
    $targets = @($resolved)
}

# run_godot.ps1 owns the launch dance for a GUI-subsystem godot.exe; it is spawned as a
# child process because it ends in `exit`, which would otherwise end this script too.
$runGodot = Join-Path $PSScriptRoot 'run_godot.ps1'
if (-not (Test-Path -LiteralPath $runGodot)) {
    Write-Host 'run_test.ps1: Tools/run_godot.ps1 is missing; it owns the launch dance.' -ForegroundColor Red
    exit 2
}

# The whole log lands on disk whatever the outcome: a failure is read for its failure, but the
# line that explains it stays reachable by one read instead of another run (and another context).
$logDir = Join-Path $repoRoot 'reports/test-logs'
New-Item -ItemType Directory -Path $logDir -Force | Out-Null
$guardPath = Join-Path $repoRoot 'reports/.gdignore'
if (-not (Test-Path -LiteralPath $guardPath)) {
    # The guard Tools/ReportsDir.gd writes for the Godot-side captures: reports/ holds no
    # project resources, and an unguarded tree makes the editor import every capture it finds.
    Set-Content -LiteralPath $guardPath -Encoding utf8 -Value '# Written by Tools/run_test.ps1 - generated captures, not project resources.'
}

# -Digest folds a green run down to one line: every suite prints its own statistics block, and
# on a `-Changed` run that reaches a trunk edit the blocks are 28 copies of the same verdict.
# The sums are read from those blocks, not counted again, so a suite that reported zero and a
# suite that failed to report cannot be confused for one another - and when nothing matches the
# statistics shape the tail is printed instead, because a changed gdUnit4 banner has to be
# visible rather than silently called a pass.
function Write-Digest([string[]]$lines, [string]$Label) {
    $statistics = '^\s*Statistics:\s*(\d+)\s+test cases\s*\|\s*(\d+)\s+errors\s*\|\s*(\d+)\s+failures.*?\b(PASSED|FAILED)\s+(\d+)ms'
    $cases = 0
    $errors = 0
    $failures = 0
    $millis = 0
    $suites = 0
    foreach ($line in $lines) {
        if ($line -cmatch $statistics) {
            $suites++
            $cases += [int]$Matches[1]
            $errors += [int]$Matches[2]
            $failures += [int]$Matches[3]
            $millis += [int]$Matches[5]
        }
    }
    if ($suites -eq 0) {
        $lines | Select-Object -Last 12 | ForEach-Object { Write-Output $_ }
        return
    }
    Write-Output ('Statistics: ' + $cases + ' test cases | ' + $errors + ' errors | ' + $failures + ' failures | ' + $suites + ' suite(s): ' + $Label + ' | PASSED ' + $millis + 'ms')
}

# One excerpt rule for every suite, so a multi-suite -Changed run reads exactly like the
# single-suite run it replaces and neither can drift from the other.
function Write-Excerpt([string[]]$lines, [int]$code, [bool]$everyLine) {
    if ($everyLine) {
        $lines | ForEach-Object { Write-Output $_ }
    }
    elseif ($code -eq 0) {
        $summaryPattern = '^\s*(Statistics:|Overall Summary|Executed test suites|Executed test cases|Total execution time|Exit code:|\s*res://\S+ > \S+ (FAILED|ERROR))'
        $summary = @($lines | Where-Object { $_ -match $summaryPattern })
        if ($summary.Count -eq 0) {
            # Nothing matched the summary shape: print the tail rather than call a log we
            # could not read a pass. A changed gdUnit4 banner has to be visible, not hidden.
            $lines | Select-Object -Last 12 | ForEach-Object { Write-Output $_ }
        }
        else {
            $summary | ForEach-Object { Write-Output $_ }
        }
    }
    else {
        # A failing run is read for the failure, not for the few hundred PASSED lines above
        # it: the excerpt starts at the first failure marker, so the assertion, its stack and
        # the statistics block all survive, and the saved log carries anything before that.
        # Case-sensitive on purpose: gdUnit4 writes FAILED/ERROR in upper case, so a *passing*
        # `test_error_handling` line no longer looks like the failure and truncates the
        # excerpt above the one that failed. The `(\s|$)` keeps `test_ERROR_case` out too.
        $failureMarkers = '(FAILED|ERROR)(\s|$)|Assertion|Statistics:|Overall Summary'
        $firstFailure = -1
        for ($i = 0; $i -lt $lines.Count; $i++) {
            if ($lines[$i] -cmatch $failureMarkers) { $firstFailure = $i; break }
        }
        if ($firstFailure -ge 0) {
            @($lines[$firstFailure..($lines.Count - 1)]) | ForEach-Object { Write-Output $_ }
        }
        else {
            $lines | Select-Object -Last 40 | ForEach-Object { Write-Output $_ }
        }
    }
}

# run_godot.ps1 hands its child's log back as one string, so it is split into lines here
# before anything can filter it per line. gdUnit4 colours its console output with SGR
# escapes even through a pipe, and those bytes defeat both the filter above and a reader,
# so they are stripped once, per run.
# One engine launch carries every target: gdUnit4 accumulates a repeated `-a`, and a launch
# per suite pays the ~4 s startup again for a test that then runs in milliseconds. Launched
# separately, the 28 suites a trunk edit reaches took longer than the whole sweep.
$godotArgs = @('--headless', '--path', '.', '-s', 'res://addons/gdUnit4/bin/GdUnitCmdTool.gd')
foreach ($target in $targets) { $godotArgs += @('-a', $target) }
$godotArgs += @('-c', '--ignoreHeadlessMode')
if ($Godot -ne 'godot') { $godotArgs = @('-Godot', $Godot) + $godotArgs }

# `res://GDTest` is the directory, not a suite: naming it as one would read as a single
# suite passing when the whole sweep just ran.
$sweep = $targets.Count -eq 1 -and $targets[0] -eq 'res://GDTest'
$label = if ($sweep) { 'all of res://GDTest' } else { (($targets | ForEach-Object { $_ -replace '^res://GDTest/?', '' }) -join ', ') }
Write-Host ('Suites: ' + $label) -ForegroundColor Cyan
$log = & pwsh -NoProfile -File $runGodot @godotArgs 2>&1 | Out-String
$code = $LASTEXITCODE
$lines = @($log -split "\r?\n" | ForEach-Object { $_ -replace "`e\[[0-9;]*m", '' })

$logName = if ($targets.Count -eq 1) {
    (($targets[0] -replace '^res://', '') -replace '[/\\]', '-') + '.log'
}
else {
    'GDTest-changed-' + $targets.Count + '.log'
}
$logPath = Join-Path $logDir $logName
Set-Content -LiteralPath $logPath -Encoding utf8 -Value $lines
if ($Digest -and $code -eq 0) {
    Write-Digest -lines $lines -Label $label
}
else {
    Write-Excerpt -lines $lines -code $code -everyLine $Full.IsPresent
}
Write-Host ('Full log: ' + $logPath) -ForegroundColor DarkGray
Update-SessionSnapshot

if ($code -ne 0) {
    Write-Host ('FAILED (exit ' + $code + '): ' + $label + ' ran, not all green.') -ForegroundColor Red
    exit 1
}
Write-Host ('PASSED: ' + $label + '.') -ForegroundColor Green
exit 0
