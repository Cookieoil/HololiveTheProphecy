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
$beforeSeparator = $true
for ($i = 0; $i -lt $args.Count; $i++) {
    $token = [string]$args[$i]
    if ($beforeSeparator -and $token -eq '--') {
        $beforeSeparator = $false
        $godotArgs += $token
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

if ($stdout -and $stdout.Trim().Length -gt 0) { Write-Output $stdout.TrimEnd() }
if ($stderr -and $stderr.Trim().Length -gt 0) { Write-Output $stderr.TrimEnd() }

exit $proc.ExitCode


