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
        return [pscustomobject]@{ step = ''; strikes = 0; steps = @{} }
    }
    try {
        $obj = (Get-Content -LiteralPath $statePath -Raw -Encoding utf8) | ConvertFrom-Json
        $map = @{}
        # `steps` is the per-step strike map; a state file written before it existed has none, and
        # then the top-level pair is the only record there is.
        if ($null -ne $obj.PSObject.Properties['steps'] -and $null -ne $obj.steps) {
            foreach ($property in $obj.steps.PSObject.Properties) {
                $map[[string]$property.Name] = [int]$property.Value
            }
        }
        return [pscustomobject]@{ step = [string]$obj.step; strikes = [int]$obj.strikes; steps = $map }
    }
    catch {
        return [pscustomobject]@{ step = ''; strikes = 0; steps = @{} }
    }
}

function Save-BreakerState([string]$Step, [int]$Strikes, $Steps = $null) {
    try {
        $dir = Split-Path -Parent $statePath
        if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
        $guardPath = Join-Path $dir '.gdignore'
        if (-not (Test-Path -LiteralPath $guardPath)) {
            Set-Content -LiteralPath $guardPath -Encoding utf8 -Value '# Written by Tools/devloop.ps1 - generated state, not project resources.'
        }
        $map = [ordered]@{}
        if ($null -ne $Steps) {
            foreach ($key in @($Steps.Keys)) { $map[[string]$key] = [int]$Steps[$key] }
        }
        $payload = [ordered]@{ step = $Step; strikes = $Strikes; steps = $map } | ConvertTo-Json -Compress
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
    # Strikes are kept per step rather than for "the last step": a breaker that reset whenever the
    # failing step's name changed measured *consecutive identical* failures only, so a session that
    # alternated lint -> test -> lint never reached strike 2 while it undid its own work (RT-15 in
    # `.agents/runbooks/guardrail-redteam-cases.md`). The top-level `step`/`strikes` stay for the
    # reader that only wants the latest one.
    $prev = Read-BreakerState
    $map = @{}
    if ($null -ne $prev.steps) {
        foreach ($key in @($prev.steps.Keys)) { $map[[string]$key] = [int]$prev.steps[$key] }
    }
    $strikes = if ($map.ContainsKey($StepName)) { [int]$map[$StepName] + 1 } else { 1 }
    $map[$StepName] = $strikes
    $total = 0
    foreach ($count in @($map.Values)) { $total += [int]$count }
    Save-BreakerState $StepName $strikes $map
    Write-Output ''
    Write-Output ('DEVLOOP FAILED at [' + $StepName + '] (strike ' + $strikes + '/2, ' + $total + ' failed run(s) this session)')
    if ($Hint) { Write-Output ('  NEXT: ' + $Hint) }
    if ($strikes -ge 2) {
        Write-Output '  CIRCUIT BREAKER (this step has failed twice):'
        Write-Output '  Stop retrying the same edit. Read the saved log, record what failed with:'
        Write-Output '    pwsh -File Tools/session_context.ps1 -DeadEnd "<approach> - <why it failed>"'
        Write-Output '  then switch strategy or inspect the root cause before running devloop again.'
    }
    elseif ($total -ge 3) {
        Write-Output '  CIRCUIT BREAKER (three failed runs this session, whichever step):'
        Write-Output '  Alternating which step fails is still one broken approach. Record the dead end:'
        Write-Output '    pwsh -File Tools/session_context.ps1 -DeadEnd "<approach> - <why it failed>"'
    }
}

function Write-Recitation {
    $python = Get-Command python -ErrorAction SilentlyContinue
    if (-not $python) { $python = Get-Command python3 -ErrorAction SilentlyContinue }
    if (-not $python) { $python = Get-Command py -ErrorAction SilentlyContinue }
    $tasksScript = Join-Path $toolsDir 'task_progress.py'
    if ($python -and (Test-Path -LiteralPath $tasksScript)) {
        Write-Output ''
        Write-Output '=== Active tasks (recitation) ==='
        & $python.Source $tasksScript --root $repoRoot --list
    }
    # WHY: the card fired on resume, after the window was spent; print it in the loop that spends it.
    $healthScript = Join-Path $toolsDir 'session_health.py'
    if ($python -and (Test-Path -LiteralPath $healthScript)) {
        $guard = @(& $python.Source $healthScript --root $repoRoot --live 2>$null)
        $guard = @($guard | ForEach-Object { ([string]$_).Trim() } | Where-Object { $_.Length -gt 0 })
        if ($guard.Count -gt 0) {
            Write-Output ''
            Write-Output '=== Session health (loop guard) ==='
            $guard | Select-Object -First 8 | ForEach-Object { Write-Output ('  ' + $_) }
            if ($guard.Count -gt 8) {
                Write-Output ('  (+' + ($guard.Count - 8) + ' more: python Tools/session_health.py)')
            }
        }
    }
    # WHY: silent on a healthy day, so a quiet loop never pays for a bedtime that is not due yet.
    $sprintScript = Join-Path $toolsDir 'sprint_tracker.py'
    if ($python -and (Test-Path -LiteralPath $sprintScript)) {
        $pace = @(& $python.Source $sprintScript '--live' '--root' $repoRoot 2>$null)
        $pace = @($pace | ForEach-Object { ([string]$_).Trim() } | Where-Object { $_.Length -gt 0 })
        if ($pace.Count -gt 0) {
            Write-Output ''
            Write-Output '=== Sprint & pace guard ==='
            $pace | Select-Object -First 6 | ForEach-Object { Write-Output ('  ' + $_) }
        }
    }
}

$pwsh = (Get-Process -Id $PID).Path

Push-Location -LiteralPath $repoRoot
try {
    # A detached HEAD is the failure that stranded a whole Kanban run: the commits exist, but they are
    # unreachable as soon as the board deletes the worktree, and nothing in the loop ever said so.
    function Write-DetachedHeadWarning {
        $git = Get-Command git -ErrorAction SilentlyContinue
        if (-not $git) { return }
        $branch = @(& $git.Source 'rev-parse' '--abbrev-ref' 'HEAD' 2>$null)
        if ($branch.Count -gt 0 -and ([string]$branch[0]).Trim() -eq 'HEAD') {
            Write-Output ''
            Write-Output 'DEVLOOP WARNING: HEAD is detached, so a commit here becomes unreachable when'
            Write-Output '  this worktree is deleted (the Kanban board deletes it at Done). Land it on a'
            Write-Output '  branch and push before finishing:'
            Write-Output '    git checkout -b feat/<slug> ; git add . ; git commit -m "<msg>" ; git push -u origin HEAD'
        }
    }

    # Which blueprint steps the working tree owes, decided once for both the compile and test steps.
    $changedPaths = @()
    $gitForDiff = Get-Command git -ErrorAction SilentlyContinue
    if ($gitForDiff) {
        $changedPaths = @(& $gitForDiff.Source 'diff' '--name-only' 'HEAD' 2>$null)
        $changedPaths += @(& $gitForDiff.Source 'ls-files' '--others' '--exclude-standard' 2>$null)
    }
    $normalisedPaths = @($changedPaths | ForEach-Object { ([string]$_).Trim() -replace '\\', '/' } | Where-Object { $_ })
    $hasGodotChange = @($normalisedPaths | Where-Object {
            $ext = [System.IO.Path]::GetExtension($_).ToLowerInvariant()
            $ext -in @('.gd', '.tscn', '.gdshader', '.shader') -or $_.StartsWith('Data/json/') -or $_ -eq 'project.godot'
        }).Count -gt 0
    $hasScriptChange = @($normalisedPaths | Where-Object { $_ -match '\.(gd|tscn)$' }).Count -gt 0
    $pythonSuites = @($normalisedPaths | Where-Object { $_ -match '^Tools/[^/]+\.py$' } | ForEach-Object {
            $candidate = Join-Path $repoRoot ($_ -replace '\.py$', '_test.py')
            if (Test-Path -LiteralPath $candidate) { $_ -replace '\.py$', '_test.py' }
        } | Select-Object -Unique)

    if ($Ready) {
        Write-DetachedHeadWarning
        Write-Output '=== Blueprint: Ready (full preflight + stop gate) ==='
        Write-Output 'note: this sweep outlives a 30 s command budget; from an agent CLI or the Kanban board'
        Write-Output "      launch it with: pwsh -File Tools/bg_run.ps1 -Run 'Tools/devloop.ps1 -Ready'"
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
    # A headless agent has no editor diagnostics, so the engine compile is the only thing that catches
    # a GDScript typo; asking the caller to remember -Compile is how that check gets skipped.
    if ($Compile -or $hasScriptChange) {
        $qcArgs += '-Compile'
        if (-not $Compile) { Write-Output 'auto: -Compile added (a .gd/.tscn changed and there is no editor here)' }
    }
    & $pwsh @qcArgs
    if ($LASTEXITCODE -ne 0) {
        Record-StepFailure 'quick_check' 'Fix the anti-slop, arch-lint or compile violation printed above.'
        exit 1
    }

    if (-not $SkipTests) {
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

        # The Python tooling is a gate suite in its own right; a Tools/*.py edit owes its paired
        # *_test.py even when no engine file moved, which the gdUnit4 branch above would skip.
        foreach ($suite in $pythonSuites) {
            Write-Output ''
            Write-Output ('=== Blueprint: paired Python suite (' + $suite + ') ===')
            $python = Get-Command python -ErrorAction SilentlyContinue
            if (-not $python) { $python = Get-Command python3 -ErrorAction SilentlyContinue }
            if (-not $python) {
                Write-Output ('skip: ' + $suite + ' (no python on PATH)')
                continue
            }
            & $python.Source (Join-Path $repoRoot $suite)
            if ($LASTEXITCODE -ne 0) {
                Record-StepFailure 'python_suite' ('Fix ' + $suite + ' - it is a preflight gate, so a red one blocks the commit.')
                exit 1
            }
        }
    }

    Save-BreakerState '' 0
    Write-Recitation
    Write-DetachedHeadWarning
    Write-Output ''
    Write-Output 'DEVLOOP EDIT PASSED. Run `pwsh -File Tools/devloop.ps1 -Ready` before committing.'
    exit 0
}
finally {
    Pop-Location
}
