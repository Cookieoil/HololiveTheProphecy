#!/usr/bin/env pwsh
# The shortest check worth running after one edit, so a broken change is caught on the
# next turn instead of at the full sweep. It is deliberately not a substitute for
# Tools/preflight.ps1: the data gate, the replay, the unit tests and the real-input
# playtest are what "green" means before a commit, and none of them run here.
#
# Default (roughly a second): the anti-slop lint, the architecture lint and the doc-link check.
# All three read files only, so they need no engine start - which
# is exactly why they are cheap enough to run on every edit.
#
# -Compile adds the GDScript compile gate (a few seconds: it starts Godot headless, which
# is the only way to typecheck GDScript) and -Index adds the generated-index check.
#
# -Files runs the anti-slop lint over just the scripts it is handed, which is the check an
# agent wants on the turn after an edit: the same rules, one file, well under a second, so
# the loop closes before the next tool call instead of at the next sweep. It is not the
# gate - the whole-tree run is - and the lint says so on its own first line.
#
# Usage:
#   pwsh -File Tools/quick_check.ps1
#   pwsh -File Tools/quick_check.ps1 -Compile
#   pwsh -File Tools/quick_check.ps1 -Compile -Index
#   pwsh -File Tools/quick_check.ps1 -Files Core/Card.gd,Scenes/HUD/Bar.gd
#   pwsh -File Tools/quick_check.ps1 -Godot 'C:\path\to\godot.exe'
#
# Exits 0 when every check selected is green, 1 otherwise.
param(
    [string]$Godot = 'godot',
    [switch]$Compile,
    [switch]$Index,
    [string[]]$Files = @()
)

$ErrorActionPreference = 'Continue'

$failed = @()

function Invoke-Check {
    param([string]$Name, [string]$FilePath, [string[]]$Arguments)
    if ($Arguments.Count -eq 0) {
        & $FilePath
    }
    else {
        & $FilePath @Arguments
    }
    $code = $LASTEXITCODE
    if ($code -ne 0) {
        Write-Host ('FAILED: ' + $Name) -ForegroundColor Red
        $script:failed += $Name
    }
    else {
        Write-Host ('ok: ' + $Name) -ForegroundColor Green
    }
}

# The note's derived block is refreshed from the working tree as a side effect of the check, so
# a compaction that arrives mid-edit finds HANDOFF.md describing the tree it is looking at.
# Best-effort: the snapshot is not a check, so a failure inside it cannot fail the loop - and it
# runs in this process (no PowerShell start) to keep the one-edit loop at about a second.
function Update-SessionSnapshot {
    $sessionContext = Join-Path $PSScriptRoot 'session_context.ps1'
    if (-not (Test-Path -LiteralPath $sessionContext)) { return }
    try { & $sessionContext -Snapshot -Quiet | Out-Null } catch { }
}

$python = Get-Command python -ErrorAction SilentlyContinue
if (-not $python) { $python = Get-Command python3 -ErrorAction SilentlyContinue }
if (-not $python) { $python = Get-Command py -ErrorAction SilentlyContinue }
if (-not $python) {
    Write-Host 'FAILED: python not found (required by the anti-slop and doc-link checks)' -ForegroundColor Red
    $failed += 'python'
}
elseif ($Files.Count -gt 0) {
    # A scoped run answers one question - did the edit I just made break the rules - and it
    # skips the doc-link check on purpose: a .gd edit cannot move a path the steering docs name.
    Invoke-Check -Name ('Anti-slop lint (scoped: ' + $Files.Count + ' file(s))') `
        -FilePath $python.Source -Arguments (@('Tools/line_godot_slop.py', '--files') + $Files)
    # The layer-direction rules have no --files scope and no baseline: the whole tree is
    # cheap to read, and a new upward reference anywhere is worth catching on this edit.
    Invoke-Check -Name 'Architecture lint' -FilePath $python.Source -Arguments @('Tools/arch_lint.py')
}
else {
    Invoke-Check -Name 'Anti-slop lint' -FilePath $python.Source -Arguments @('Tools/line_godot_slop.py', '--strict')
    Invoke-Check -Name 'Architecture lint' -FilePath $python.Source -Arguments @('Tools/arch_lint.py')
    Invoke-Check -Name 'Doc links' -FilePath $python.Source -Arguments @('Tools/doc_links.py')
}

# The engine is the only thing that can typecheck GDScript, so both engine checks go
# through Tools/run_godot.ps1: Steam's godot.exe is a GUI-subsystem binary and a bare
# `godot` call returns before the engine exits, which would read as a pass.
$pwsh = (Get-Process -Id $PID).Path
if ($Compile) {
    Invoke-Check -Name 'Compile all scripts' -FilePath $pwsh `
        -Arguments @('-File', 'Tools/run_godot.ps1', '-Godot', $Godot, '--headless', '--path', '.', '--script', 'res://Tools/check_scripts.gd')
}
if ($Index) {
    Invoke-Check -Name 'Navigation index' -FilePath $pwsh `
        -Arguments @('-File', 'Tools/run_godot.ps1', '-Godot', $Godot, '--headless', '--path', '.', '--script', 'res://Tools/check_navigation.gd')
}

Update-SessionSnapshot

Write-Host ''
if ($failed.Count -gt 0) {
    Write-Host ('QUICK CHECK FAILED: ' + ($failed -join ', ')) -ForegroundColor Red
    Write-Host 'Fix it here, then run the full Tools/preflight.ps1 before committing.' -ForegroundColor DarkGray
    exit 1
}
Write-Host 'QUICK CHECK PASSED. The full Tools/preflight.ps1 is still the gate before a commit.' -ForegroundColor Green
exit 0
