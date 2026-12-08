#!/usr/bin/env pwsh
# Run one gdUnit4 suite, because the whole sweep is the wrong loop for a single edit:
# res://GDTest is dozens of suites and hundreds of PASSED lines, and in an agent session
# that output is the scarce resource - it buys nothing and costs context.
#
# Usage:
#   pwsh -File Tools/run_test.ps1 -List
#   pwsh -File Tools/run_test.ps1 -Suite CardTest
#   pwsh -File Tools/run_test.ps1 -Suite res://GDTest/CardTest.gd -Full
#   pwsh -File Tools/run_test.ps1 -All                     # the same sweep as gate 4
#   pwsh -File Tools/run_test.ps1 -Suite CardTest -Godot 'C:\path\to\godot.exe'
#
# A green run prints only the statistics block; a failing run prints from the first failure
# marker to the end, so the assertion and its stack survive without replaying the hundreds of
# PASSED lines above it. The whole log is written to reports/test-logs/ either way and named on
# the last line, so a clue outside the excerpt is one read away instead of a re-run.
#
# Exit codes: 0 all green, 1 a test failed, 2 the suite name did not resolve.
param(
    [string]$Suite = '',
    [string]$Godot = 'godot',
    [switch]$All,
    [switch]$List,
    [switch]$Full
)

$ErrorActionPreference = 'Continue'

$repoRoot = Split-Path -Parent $PSScriptRoot
$testDir = Join-Path $repoRoot 'GDTest'

function Get-SuiteNames {
    Get-ChildItem -LiteralPath $testDir -Filter '*.gd' | ForEach-Object { $_.BaseName } | Sort-Object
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

$target = 'res://GDTest'
if (-not $All) {
    if ([string]::IsNullOrWhiteSpace($Suite)) {
        Write-Host 'run_test.ps1: name a suite with -Suite <name>, or sweep them all with -All.' -ForegroundColor Red
        Write-Host ('  suites: ' + ((Get-SuiteNames) -join ', ')) -ForegroundColor DarkGray
        exit 2
    }
    $target = Resolve-Suite $Suite
    if ($target -eq '') {
        Write-Host ('run_test.ps1: no suite matches "' + $Suite + '". Run -List to see them.') -ForegroundColor Red
        exit 2
    }
}

# run_godot.ps1 owns the launch dance for a GUI-subsystem godot.exe; it is spawned as a
# child process because it ends in `exit`, which would otherwise end this script too.
$runGodot = Join-Path $PSScriptRoot 'run_godot.ps1'
if (-not (Test-Path -LiteralPath $runGodot)) {
    Write-Host 'run_test.ps1: Tools/run_godot.ps1 is missing; it owns the launch dance.' -ForegroundColor Red
    exit 2
}

$godotArgs = @('--headless', '--path', '.', '-s', 'res://addons/gdUnit4/bin/GdUnitCmdTool.gd', '-a', $target, '-c', '--ignoreHeadlessMode')
if ($Godot -ne 'godot') { $godotArgs = @('-Godot', $Godot) + $godotArgs }

Write-Host ('Suite: ' + $target) -ForegroundColor Cyan
# run_godot.ps1 hands its child's log back as one string, so it is split into lines here
# before anything can filter it per line. gdUnit4 colours its console output with SGR
# escapes even through a pipe, and those bytes defeat both the filter below and a reader,
# so they are stripped once, here.
$log = & pwsh -NoProfile -File $runGodot @godotArgs 2>&1 | Out-String
$code = $LASTEXITCODE
$lines = @($log -split "\r?\n" | ForEach-Object { $_ -replace "`e\[[0-9;]*m", '' })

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
$logPath = Join-Path $logDir ((($target -replace '^res://', '') -replace '[/\\]', '-') + '.log')
Set-Content -LiteralPath $logPath -Encoding utf8 -Value $lines

if ($Full) {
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
    # A failing run is read for the failure, not for the few hundred PASSED lines above it:
    # the excerpt starts at the first failure marker, so the assertion, its stack and the
    # statistics block all survive, and the saved log carries anything before that point.
    # Case-sensitive on purpose: gdUnit4 writes FAILED/ERROR in upper case, so a *passing*
    # `test_error_handling` line no longer looks like the failure and truncates the excerpt
    # above the one that actually failed. The `(\s|$)` keeps `test_ERROR_case` from matching.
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
Write-Host ('Full log: ' + $logPath) -ForegroundColor DarkGray

if ($code -ne 0) {
    Write-Host ('FAILED (exit ' + $code + '): ' + $target) -ForegroundColor Red
    exit 1
}
Write-Host ('PASSED: ' + $target) -ForegroundColor Green
exit 0
