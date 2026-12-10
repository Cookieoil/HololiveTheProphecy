#!/usr/bin/env pwsh
# Deterministic inner-loop and pre-commit blueprint runner (Stripe Minions Blueprint pattern
# + Anthropic 2-strike circuit breaker + Manus attention recitation).
#
# Chains quick_check -> affected tests (or preflight -> verify_done -Strict) in one bounded call,
# stops at the first failure with a remediation pointer, and triggers a CIRCUIT BREAKER warning
# after 2 consecutive identical failures so the agent records a DeadEnd and changes approach.
#
# Usage:
#   pwsh -File Tools/devloop.ps1                     # -Edit mode: quick_check -Changed + affected tests + recitation
#   pwsh -File Tools/devloop.ps1 -Edit -Compile      # add headless GDScript compile check to the edit loop
#   pwsh -File Tools/devloop.ps1 -Ready              # pre-commit blueprint: preflight -Summary + verify_done -Strict
#   pwsh -File Tools/devloop.ps1 -Ready -Review      # also run branch diff review (--strict)
#   pwsh -File Tools/devloop.ps1 -ResetBreaker       # clear consecutive-failure counter manually
#   pwsh -File Tools/devloop.ps1 -Root <path>        # target repository root (default: parent of Tools/)
#
# Exit codes: 0 all blueprint steps green, 1 a step failed, 2 invalid arguments.
param(
    [switch]$Edit,
    [switch]$Ready,
    [switch]$Compile,
    [switch]$Review,
    [switch]$SkipTests,
    [switch]$ResetBreaker,
    [string]$Godot = 'godot',
    [string]$Root = ''
)

$ErrorActionPreference = 'Continue'

if ($Edit -and $Ready) {
    Write-Output 'devloop.ps1: -Edit and -Ready are separate blueprints; pick one.'
    exit 2
}

$repoRoot = if ($Root) { (Resolve-Path -LiteralPath $Root).Path } else { Split-Path -Parent $PSScriptRoot }
$toolsDir = Join-Path $repoRoot 'Tools'
$statePath = Join-Path $repoRoot 'reports/devloop_state.json'

function Read-BreakerState {
    if (-not (Test-Path -LiteralPath $statePath)) {
        return [pscustomobject]@{ step = ''; strikes = 0 }
    }
    try {
        $obj = (Get-Content -LiteralPath $statePath -Raw -Encoding utf8) | ConvertFrom-Json
        return [pscustomobject]@{ step = [string]$obj.step; strikes = [int]$obj.strikes }
    }
    catch {
        return [pscustomobject]@{ step = ''; strikes = 0 }
    }
}

function Save-BreakerState([string]$Step, [int]$Strikes) {
    try {
        $dir = Split-Path -Parent $statePath
        if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
        $guardPath = Join-Path $dir '.gdignore'
        if (-not (Test-Path -LiteralPath $guardPath)) {
            Set-Content -LiteralPath $guardPath -Encoding utf8 -Value '# Written by Tools/devloop.ps1 - generated state, not project resources.'
        }
        $payload = [ordered]@{ step = $Step; strikes = $Strikes } | ConvertTo-Json -Compress
        Set-Content -LiteralPath $statePath -Encoding utf8 -Value $payload
    }
    catch { }
}

if ($ResetBreaker) {
    Save-BreakerState '' 0
    Write-Output 'devloop: circuit breaker reset (0 strikes).'
    exit 0
}

function Record-StepFailure([string]$StepName, [string]$Hint) {
    $prev = Read-BreakerState
    $strikes = if ($prev.step -eq $StepName) { $prev.strikes + 1 } else { 1 }
    Save-BreakerState $StepName $strikes
    Write-Output ''
    Write-Output ('DEVLOOP FAILED at [' + $StepName + '] (strike ' + $strikes + '/2)')
    if ($Hint) { Write-Output ('  NEXT: ' + $Hint) }
    if ($strikes -ge 2) {
        Write-Output '  CIRCUIT BREAKER (2+ consecutive failures on the same step):'
        Write-Output '  Stop retrying the same edit. Read the saved log, record what failed with:'
        Write-Output '    pwsh -File Tools/session_context.ps1 -DeadEnd "<approach> - <why it failed>"'
        Write-Output '  then switch strategy or inspect the root cause before running devloop again.'
    }
}

function Write-Recitation {
    $python = Get-Command python -ErrorAction SilentlyContinue
    if (-not $python) { $python = Get-Command python3 -ErrorAction SilentlyContinue }
    if (-not $python) { $python = Get-Command py -ErrorAction SilentlyContinue }
    $criteriaScript = Join-Path $toolsDir 'verify_criteria.py'
    if ($python -and (Test-Path -LiteralPath $criteriaScript)) {
        $hasPlan = (Test-Path -LiteralPath (Join-Path $repoRoot 'PLAN.md')) -or (Test-Path -LiteralPath (Join-Path $repoRoot 'HANDOFF.md'))
        if ($hasPlan) {
            Write-Output ''
            Write-Output '=== Active criteria (recitation) ==='
            & $python.Source $criteriaScript --root $repoRoot --list
        }
    }
}

$pwsh = (Get-Process -Id $PID).Path

Push-Location -LiteralPath $repoRoot
try {
    if ($Ready) {
        Write-Output '=== Blueprint: Ready (full preflight + stop gate) ==='
        $preflightArgs = @('-NoProfile', '-File', (Join-Path $toolsDir 'preflight.ps1'), '-Summary', '-Godot', $Godot)
        if ($Review) { $preflightArgs += '-Review' }
        & $pwsh @preflightArgs
        if ($LASTEXITCODE -ne 0) {
            Record-StepFailure 'preflight' 'Fix the failing gate in reports/last_gate_summary.txt, then re-run `pwsh -File Tools/devloop.ps1 -Ready`.'
            exit 1
        }

        Write-Output ''
        Write-Output '=== Blueprint: Stop gate (verify_done -Strict) ==='
        & $pwsh -NoProfile -File (Join-Path $toolsDir 'verify_done.ps1') -Strict
        if ($LASTEXITCODE -ne 0) {
            Record-StepFailure 'verify_done' 'The tree changed after the sweep or a required gate is missing; re-run `pwsh -File Tools/devloop.ps1 -Ready`.'
            exit 1
        }

        Save-BreakerState '' 0
        Write-Recitation
        Write-Output ''
        Write-Output 'DEVLOOP READY: all gates green and VERIFIED.'
        exit 0
    }

    # Default: -Edit inner-loop blueprint.
    Write-Output '=== Blueprint: Edit (quick_check -Changed) ==='
    $qcArgs = @('-NoProfile', '-File', (Join-Path $toolsDir 'quick_check.ps1'), '-Changed', '-Godot', $Godot)
    if ($Compile) { $qcArgs += '-Compile' }
    & $pwsh @qcArgs
    if ($LASTEXITCODE -ne 0) {
        Record-StepFailure 'quick_check' 'Fix the anti-slop, arch-lint or compile violation printed above.'
        exit 1
    }

    if (-not $SkipTests) {
        $git = Get-Command git -ErrorAction SilentlyContinue
        $hasGodotChange = $false
        if ($git) {
            $changed = @(& $git.Source 'diff' '--name-only' 'HEAD' 2>$null)
            $changed += @(& $git.Source 'ls-files' '--others' '--exclude-standard' 2>$null)
            foreach ($p in $changed) {
                $norm = ([string]$p).Trim() -replace '\\', '/'
                $ext = [System.IO.Path]::GetExtension($norm).ToLowerInvariant()
                if ($ext -in @('.gd', '.tscn', '.gdshader', '.shader') -or $norm.StartsWith('Data/json/') -or $norm -eq 'project.godot') {
                    $hasGodotChange = $true
                    break
                }
            }
        }
        if ($hasGodotChange) {
            Write-Output ''
            Write-Output '=== Blueprint: Affected suites (run_test -Changed -Digest) ==='
            & $pwsh -NoProfile -File (Join-Path $toolsDir 'run_test.ps1') -Changed -Digest -Godot $Godot
            if ($LASTEXITCODE -ne 0) {
                Record-StepFailure 'affected_tests' 'Inspect the failure excerpt or saved log in reports/test-logs/.'
                exit 1
            }
        }
        else {
            Write-Output 'skip: affected gdUnit4 suites (no .gd/.tscn/shader/Data/json change in working tree)'
        }
    }

    Save-BreakerState '' 0
    Write-Recitation
    Write-Output ''
    Write-Output 'DEVLOOP EDIT PASSED. Run `pwsh -File Tools/devloop.ps1 -Ready` before committing.'
    exit 0
}
finally {
    Pop-Location
}
