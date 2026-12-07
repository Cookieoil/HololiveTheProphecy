#!/usr/bin/env pwsh
# Run a single Godot invocation the way Tools/preflight.ps1 does, so an agent or a
# person can drive one gate without re-deriving the GUI-subsystem dance and without
# leaving a trail of scratch *.log / *.err / *.txt files in the repo root.
#
# Steam's godot.exe is a GUI-subsystem binary: PowerShell neither waits for it
# through `&` nor sets $LASTEXITCODE, so every call is launched with
# `Start-Process -Wait -PassThru` and judged on `.ExitCode`. stdout/stderr are
# captured into the OS temp directory and echoed back, then deleted - the repo
# stays clean even for a verbose run.
#
# There is deliberately NO `param()` block: Godot's `--` separates engine flags
# from user flags (e.g. `validator.tscn -- --strict`), and `--` is PowerShell's
# end-of-parameters token - any `param()` block makes the binder reject it as an
# empty, ambiguous parameter name. Reading the automatic $args leaves `--` intact;
# the optional Godot binary override is parsed by hand (`-Godot <path>`).
#
# Usage:
#   pwsh -File Tools/run_godot.ps1 --headless --version
#   pwsh -File Tools/run_godot.ps1 --headless --path . --script res://Tools/check_scripts.gd
#   pwsh -File Tools/run_godot.ps1 --headless --path . res://Tools/validator.tscn -- --strict
#   pwsh -File Tools/run_godot.ps1 -Godot 'C:\path\to\godot.exe' --headless --import
#
# Exit code is Godot's own, so `if ($LASTEXITCODE -eq 0) { ... }` reads the gate.
$ErrorActionPreference = 'Continue'

$godot = 'godot'
$godotArgs = @()
for ($i = 0; $i -lt $args.Count; $i++) {
    $token = [string]$args[$i]
    if ($token -eq '-Godot' -and ($i + 1) -lt $args.Count) {
        $godot = [string]$args[$i + 1]
        $i++
        continue
    }
    $godotArgs += $token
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

# Start-Process needs real files for redirection; the OS temp dir is outside the
# repository, so nothing here can be mistaken for a committed or ignored artefact.
$outFile = [System.IO.Path]::GetTempFileName()
$errFile = [System.IO.Path]::GetTempFileName()
try {
    $proc = Start-Process -FilePath $godotExe -ArgumentList ([string[]]$godotArgs) `
        -NoNewWindow -Wait -PassThru `
        -RedirectStandardOutput $outFile -RedirectStandardError $errFile
    $stdout = Get-Content -LiteralPath $outFile -Raw -ErrorAction SilentlyContinue
    $stderr = Get-Content -LiteralPath $errFile -Raw -ErrorAction SilentlyContinue
    if ($stdout) { Write-Output $stdout.TrimEnd() }
    if ($stderr) { Write-Output $stderr.TrimEnd() }
    $code = $proc.ExitCode
}
finally {
    Remove-Item -LiteralPath $outFile, $errFile -ErrorAction SilentlyContinue
}

exit $code

