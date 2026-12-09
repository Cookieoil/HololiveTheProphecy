#!/usr/bin/env pwsh
# Run a single Godot invocation the way Tools/preflight.ps1 does, so an agent or a
# person can drive one gate without re-deriving the GUI-subsystem dance and without
# leaving a trail of scratch *.log / *.err / *.txt files in the repo root.
#
# Steam's godot.exe is a GUI-subsystem binary: the `&` call operator neither waits
# for it nor sets $LASTEXITCODE. This launches it through .NET
# System.Diagnostics.Process with RedirectStandardOutput/Error (captured in memory,
# nothing written to the working tree) and blocks on WaitForExit(), so the exit code
# is the real one. ArgumentList is used instead of Start-Process -ArgumentList
# because the latter joins array elements with spaces and silently splits an
# argument that contains a space (`res://a b.gd` reaches Godot as two tokens).
#
# There is deliberately NO `param()` block: Godot's `--` separates engine flags
# from user flags (e.g. `validator.tscn -- --strict`), and `--` is PowerShell's
# end-of-parameters token - any `param()` block makes the binder reject it as an
# empty, ambiguous parameter name. Reading the automatic $args leaves `--` intact;
# the optional Godot binary override (`-Godot <path>`) is parsed by hand and only
# before the first `--`.
#
# Usage:
#   pwsh -File Tools/run_godot.ps1 --headless --version
#   pwsh -File Tools/run_godot.ps1 --headless --path . --script res://Tools/check_scripts.gd
#   pwsh -File Tools/run_godot.ps1 --headless --path . res://Tools/validator.tscn -- --strict
#   pwsh -File Tools/run_godot.ps1 -Godot 'C:\path\to\godot.exe' --headless --import
#   pwsh -File Tools/run_godot.ps1 -Digest --headless --path . --script res://Tools/check_scripts.gd
#
# -Digest keeps the failure-shaped lines and the count instead of the engine's whole log,
# which is what an agent session wants: the import banner and the per-file parse chatter buy
# nothing and cost context, while the one line naming the broken script is the answer. The
# untruncated log is still written to reports/gate-logs/ and named on the last line, so a
# detail outside the excerpt is one read away instead of another run. Without -Digest the
# output is passed through untouched, which is what Tools/preflight.ps1 needs.
#
# Exit code is Godot's own, so `if ($LASTEXITCODE -eq 0) { ... }` reads the gate.
# Usage errors (no arguments, or `-Godot` with no path) exit 2 without launching.
$ErrorActionPreference = 'Continue'

function Write-Usage {
    Write-Host 'run_godot.ps1: no Godot arguments given.' -ForegroundColor Red
    Write-Host 'Usage: pwsh -File Tools/run_godot.ps1 [-Godot <path>] <godot args>...' -ForegroundColor DarkGray
    Write-Host '  e.g. pwsh -File Tools/run_godot.ps1 --headless --path . --script res://Tools/check_scripts.gd' -ForegroundColor DarkGray
}

$godot = 'godot'
$godotArgs = @()
$digest = $false
$beforeSeparator = $true
for ($i = 0; $i -lt $args.Count; $i++) {
    $token = [string]$args[$i]
    if ($beforeSeparator -and $token -eq '--') {
        $beforeSeparator = $false
        $godotArgs += $token
        continue
    }
    if ($beforeSeparator -and $token -eq '-Digest') {
        $digest = $true
        continue
    }
    if ($beforeSeparator -and $token -eq '-Godot') {
        if (($i + 1) -ge $args.Count) {
            Write-Host 'run_godot.ps1: -Godot requires a path argument.' -ForegroundColor Red
            exit 2
        }
        $godot = [string]$args[$i + 1]
        $i++
        continue
    }
    $godotArgs += $token
}

if ($godotArgs.Count -eq 0) {
    Write-Usage
    exit 2
}

$godotExe = $godot
if (-not (Test-Path -LiteralPath $godotExe)) {
    $resolved = Get-Command $godot -ErrorAction SilentlyContinue
    if ($resolved) { $godotExe = $resolved.Source }
}
if (-not (Test-Path -LiteralPath $godotExe)) {
    Write-Host ('Godot executable not found: ' + $godot) -ForegroundColor Red
    exit 1
}

# ArgumentList quotes each element itself, so a value with a space survives intact;
# CreateNoWindow keeps a stray non-headless run from stealing focus.
$psi = [System.Diagnostics.ProcessStartInfo]::new()
$psi.FileName = $godotExe
$psi.UseShellExecute = $false
$psi.CreateNoWindow = $true
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError = $true
$psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
$psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8
foreach ($a in $godotArgs) { $psi.ArgumentList.Add([string]$a) }

$proc = [System.Diagnostics.Process]::Start($psi)
# Read both pipes concurrently: reading one to completion before the other can
# deadlock once the unread pipe's buffer fills.
$outTask = $proc.StandardOutput.ReadToEndAsync()
$errTask = $proc.StandardError.ReadToEndAsync()
$proc.WaitForExit()
$stdout = $outTask.Result
$stderr = $errTask.Result

# One word covers the shapes a failure arrives in: `SCRIPT ERROR:`, the validator's own
# `ERROR:`/`WARNING:` lines, a parse error, a missing resource. The last two alternatives
# carry the *address* rather than the words: engine detail lines are indented
# `at: SomeCall (res://path.gd:N)` and a failed-file list is a bare `  - res://path.gd`,
# and neither says "error" - dropping them would keep the message and lose the line number
# that makes it fixable.
$digestMarker = '(?i)\b(errors?|failed|failure|fatal|invalid|warnings?|expected|cannot|could not|not found|missing)\b|^\s*at:.*res://[^\s:]+\.gd:\d+|^\s*-\s+res://\S+\.gd\s*$'

function Write-Digest([string]$Text, [int]$Code) {
    $repoRoot = Split-Path -Parent $PSScriptRoot
    $logDir = Join-Path $repoRoot 'reports/gate-logs'
    New-Item -ItemType Directory -Path $logDir -Force | Out-Null
    $guardPath = Join-Path $repoRoot 'reports/.gdignore'
    if (-not (Test-Path -LiteralPath $guardPath)) {
        # The guard Tools/ReportsDir.gd writes for the Godot-side captures: reports/ holds
        # no project resources, and an unguarded tree imports every capture it finds.
        Set-Content -LiteralPath $guardPath -Encoding utf8 -Value '# Written by Tools/run_godot.ps1 - generated captures, not project resources.'
    }
    $logPath = Join-Path $logDir ('run-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.log')
    Set-Content -LiteralPath $logPath -Encoding utf8 -Value $Text

    $lines = @($Text -split "`r?`n" | ForEach-Object { $_ -replace "`e\[[0-9;]*m", '' })
    $keep = @($lines | Where-Object { $_ -match $digestMarker })
    if ($keep.Count -eq 0 -and $Code -ne 0) {
        # A silent failure is still a failure, and the tail is the only evidence there is.
        $keep = @($lines | Select-Object -Last 12)
    }
    if ($keep.Count -gt 40) {
        $dropped = $keep.Count - 40
        $keep = @($keep[0..39]) + @('... ' + $dropped + ' more matching line(s) in the full log')
    }
    foreach ($line in $keep) { Write-Output $line }
    if ($keep.Count -eq 0) {
        Write-Output ('OK: ' + $lines.Count + ' line(s) of engine output, none failure-shaped.')
    }
    Write-Host ('Full log: ' + $logPath) -ForegroundColor DarkGray
}

if ($digest) {
    $combined = @(($stdout, $stderr) | Where-Object { $_ -and $_.Trim().Length -gt 0 }) -join "`n"
    Write-Digest -Text $combined -Code $proc.ExitCode
}
else {
    if ($stdout -and $stdout.Trim().Length -gt 0) { Write-Output $stdout.TrimEnd() }
    if ($stderr -and $stderr.Trim().Length -gt 0) { Write-Output $stderr.TrimEnd() }
}

exit $proc.ExitCode


