#!/usr/bin/env pwsh
# Runs the exact same headless gates CI runs (.github/workflows/validate_game_data.yml).
#
# Usage:
#   pwsh -File Tools/preflight.ps1
#   pwsh -File Tools/preflight.ps1 -Godot 'C:\path\to\godot.exe'
#   pwsh -File Tools/preflight.ps1 -Fast              # inner loop: compile + slop + nav + ruff
#   pwsh -File Tools/preflight.ps1 -FixIndex          # regenerate Docs/ first
#   pwsh -File Tools/preflight.ps1 -SkipIndexCheck    # leave Docs/ alone
#   pwsh -File Tools/preflight.ps1 -Snapshots         # also render UI snapshots
#   pwsh -File Tools/preflight.ps1 -Playtest          # also play the UI with real input
#   pwsh -File Tools/preflight.ps1 -FontProbe         # also measure text sharpness at 0.9375
#   pwsh -File Tools/preflight.ps1 -Review            # also review the branch vs origin/main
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
    [switch]$Review
)

$ErrorActionPreference = 'Continue'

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

# -FixIndex regenerates the symbol index before any gate runs, so a stale index
# is repaired in the same invocation instead of costing another round trip. It
# runs first so it also repairs the index that -Fast would otherwise re-check.
if ($FixIndex) {
    Write-Host ''
    Write-Host '=== Regenerate symbol index (-FixIndex) ===' -ForegroundColor Cyan
    $fixArgs = @('--headless', '--path', '.', '--script', 'res://Tools/gen_code_index.gd')
    $fix = Start-Process -FilePath $godotExe -ArgumentList $fixArgs -NoNewWindow -Wait -PassThru
    if ($fix.ExitCode -ne 0) {
        Write-Host ('FAILED (exit ' + $fix.ExitCode + '): Regenerate symbol index') -ForegroundColor Red
        $failed += 'Regenerate symbol index'
    }
    else {
        Write-Host 'PASSED: Regenerate symbol index' -ForegroundColor Green
    }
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
        $a = [string[]]$gate.Args
        $proc = Start-Process -FilePath $godotExe -ArgumentList $a -NoNewWindow -Wait -PassThru
        if ($proc.ExitCode -ne 0) {
            Write-Host ('FAILED (exit ' + $proc.ExitCode + '): ' + $gate.Name) -ForegroundColor Red
            $failed += $gate.Name
        }
        else {
            Write-Host ('PASSED: ' + $gate.Name) -ForegroundColor Green
        }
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
        $fastLint = Start-Process -FilePath $fastPython.Source -ArgumentList 'Tools/line_godot_slop.py', '--strict' -NoNewWindow -Wait -PassThru
        if ($fastLint.ExitCode -ne 0) {
            Write-Host ('FAILED (exit ' + $fastLint.ExitCode + '): Anti-slop lint') -ForegroundColor Red
            $failed += 'Anti-slop lint'
        }
        else {
            Write-Host 'PASSED: Anti-slop lint' -ForegroundColor Green
        }
    }
    Write-Host ''
    Write-Host '=== Python lint (ruff) ===' -ForegroundColor Cyan
    $fastRuff = Get-Command ruff -ErrorAction SilentlyContinue
    if (-not $fastRuff) {
        Write-Host 'SKIPPED: ruff not found. Install with `uv tool install ruff` to run this locally.' -ForegroundColor Yellow
        $skipped += 'Python lint'
    }
    else {
        $fastRuffArgs = @('check', 'Tools/', '--config', 'Tools/ruff.toml')
        $fastRuffRun = Start-Process -FilePath $fastRuff.Source -ArgumentList $fastRuffArgs -NoNewWindow -Wait -PassThru
        if ($fastRuffRun.ExitCode -ne 0) {
            Write-Host ('FAILED (exit ' + $fastRuffRun.ExitCode + '): Python lint') -ForegroundColor Red
            $failed += 'Python lint'
        }
        else {
            Write-Host 'PASSED: Python lint' -ForegroundColor Green
        }
    }
    Write-Host ''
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
    $a = [string[]]$gate.Args
    $proc = Start-Process -FilePath $godotExe -ArgumentList $a -NoNewWindow -Wait -PassThru
    $code = $proc.ExitCode
    if ($code -ne 0) {
        Write-Host ('FAILED (exit ' + $code + '): ' + $gate.Name) -ForegroundColor Red
        $failed += $gate.Name
    }
    else {
        Write-Host ('PASSED: ' + $gate.Name) -ForegroundColor Green
    }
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
    $lint = Start-Process -FilePath $python.Source -ArgumentList 'Tools/line_godot_slop.py', '--strict' -NoNewWindow -Wait -PassThru
    if ($lint.ExitCode -ne 0) {
        Write-Host ('FAILED (exit ' + $lint.ExitCode + '): Anti-slop lint') -ForegroundColor Red
        $failed += 'Anti-slop lint'
    }
    else {
        Write-Host 'PASSED: Anti-slop lint' -ForegroundColor Green
    }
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
        $a = [string[]](@($gate.Script) + $gate.Extra)
        $proc = Start-Process -FilePath $python.Source -ArgumentList $a -NoNewWindow -Wait -PassThru
        if ($proc.ExitCode -ne 0) {
            Write-Host ('FAILED (exit ' + $proc.ExitCode + '): ' + $gate.Name) -ForegroundColor Red
            $failed += ('Localization (' + $gate.Name + ')')
        }
        else {
            Write-Host ('PASSED: ' + $gate.Name) -ForegroundColor Green
        }
    }
}

Write-Host ''
Write-Host '=== Python tooling tests ===' -ForegroundColor Cyan
if (-not $python) {
    Write-Host 'SKIPPED: python not found (reported by the anti-slop gate above)' -ForegroundColor Red
}
else {
    $pythonSuites = @(
        @{ Name = 'Anti-slop lint rules'; Script = 'Tools/line_godot_slop_test.py' },
        @{ Name = 'Telemetry report maths'; Script = 'Tools/analyze_telemetry_test.py' },
        @{ Name = 'Spine rig patcher'; Script = 'Tools/rig_combat_actor_test.py' },
        # The only tool that can see a UI regression, so its decoder is pinned before it is
        # trusted: a comparison whose PNG reader is wrong reports "no change" for two
        # images that differ, which is a green tick over something nobody looked at.
        @{ Name = 'Snapshot comparator'; Script = 'Tools/compare_snapshots_test.py' },
        # The localization tooling is what a translator's pull request is built on, so it
        # is tested in the same shape: the parser and the merge as units, then the whole
        # extractor and validator end to end against a repository the suite writes itself.
        @{ Name = 'Localization library'; Script = 'Tools/localization_test.py' },
        @{ Name = 'Localization extractor'; Script = 'Tools/extract_localization_test.py' },
        @{ Name = 'Localization validator'; Script = 'Tools/validate_localization_test.py' }
    )
    foreach ($suite in $pythonSuites) {
        $suites = Start-Process -FilePath $python.Source -ArgumentList $suite.Script -NoNewWindow -Wait -PassThru
        if ($suites.ExitCode -ne 0) {
            Write-Host ('FAILED (exit ' + $suites.ExitCode + '): ' + $suite.Name) -ForegroundColor Red
            $failed += ('Python tooling tests (' + $suite.Name + ')')
        }
        else {
            Write-Host ('PASSED: ' + $suite.Name) -ForegroundColor Green
        }
    }
}

# The Python tooling is a gate suite in its own right - 15 scripts whose output is read
# as evidence - and until this gate existed nothing checked them statically, so an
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
    $ruffArgs = @('check', 'Tools/', '--config', 'Tools/ruff.toml')
    $ruffRun = Start-Process -FilePath $ruff.Source -ArgumentList $ruffArgs -NoNewWindow -Wait -PassThru
    if ($ruffRun.ExitCode -ne 0) {
        Write-Host ('FAILED (exit ' + $ruffRun.ExitCode + '): Python lint') -ForegroundColor Red
        $failed += 'Python lint'
    }
    else {
        Write-Host 'PASSED: Python lint' -ForegroundColor Green
    }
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
    $skipped += 'Python shebangs'
}
else {
    # The arguments go in one literal at a time on purpose: a comma-separated array reaches
    # a native command as a single joined argument, so `& git 'ls-files', '-s'` fails with
    # "not a git command" and prints nothing at all - which would read as "no findings".
    $tracked = & $git.Source 'ls-files' '-s' '--' 'Tools/'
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
    if ($checked -eq 0) {
        Write-Host 'FAILED: no tracked Tools/*.py could be read - the exec bit was never checked.' -ForegroundColor Red
        $failed += 'Python shebangs (exec bit)'
    }
    elseif ($notExecutable.Count -eq 0) {
        Write-Host ('PASSED: Python shebangs (exec bit) - ' + $checked + ' tool(s) checked') -ForegroundColor Green
    }
    else {
        Write-Host ('FAILED: ' + $notExecutable.Count + ' tool(s) carry a shebang that git does not mark executable:') -ForegroundColor Red
        foreach ($path in $notExecutable) { Write-Host ('  ' + $path) -ForegroundColor Red }
        Write-Host '  Fix: git update-index --chmod=+x <path>' -ForegroundColor DarkGray
        $failed += 'Python shebangs (exec bit)'
    }
}

# The telemetry-ingest Edge Function is TypeScript, and its row shapes, HTTP rules and
# the single ingest RPC call are unit tested with the Node the toolchain already has (no
# Deno, no network, no database). Same command the CI `validate` job runs.
Write-Host ''
Write-Host '=== Telemetry ingest tests (Node) ===' -ForegroundColor Cyan
$node = Get-Command node -ErrorAction SilentlyContinue
if (-not $node) {
    Write-Host 'FAILED: node not found (required for the telemetry-ingest suite)' -ForegroundColor Red
    $failed += 'Telemetry ingest tests'
}
else {
    $nodeArgs = @('--test', 'Server/supabase/functions/telemetry-ingest/*.test.ts')
    $nodeTests = Start-Process -FilePath $node.Source -ArgumentList $nodeArgs -NoNewWindow -Wait -PassThru
    if ($nodeTests.ExitCode -ne 0) {
        Write-Host ('FAILED (exit ' + $nodeTests.ExitCode + '): Telemetry ingest tests') -ForegroundColor Red
        $failed += 'Telemetry ingest tests'
    }
    else {
        Write-Host 'PASSED: Telemetry ingest tests' -ForegroundColor Green
    }
}

# The edge gateway (Server/gateway/) is the outermost rate-limit layer and is TypeScript
# too, so its request-handling logic is unit tested on the same Node - a fake KV namespace
# and a fake `fetch` stand in for the Cloudflare runtime. Same command the CI `validate`
# job runs.
Write-Host ''
Write-Host '=== Edge gateway tests (Node) ===' -ForegroundColor Cyan
if (-not $node) {
    Write-Host 'FAILED: node not found (required for the edge gateway suite)' -ForegroundColor Red
    $failed += 'Edge gateway tests'
}
else {
    $gatewayArgs = @('--test', 'Server/gateway/*.test.ts')
    $gatewayTests = Start-Process -FilePath $node.Source -ArgumentList $gatewayArgs -NoNewWindow -Wait -PassThru
    if ($gatewayTests.ExitCode -ne 0) {
        Write-Host ('FAILED (exit ' + $gatewayTests.ExitCode + '): Edge gateway tests') -ForegroundColor Red
        $failed += 'Edge gateway tests'
    }
    else {
        Write-Host 'PASSED: Edge gateway tests' -ForegroundColor Green
    }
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
if (-not $deno) {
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
    $denoCheck = Start-Process -FilePath $deno.Source -ArgumentList $denoArgs -NoNewWindow -Wait -PassThru
    if ($denoCheck.ExitCode -ne 0) {
        Write-Host ('FAILED (exit ' + $denoCheck.ExitCode + '): Deno entrypoint types') -ForegroundColor Red
        $failed += 'Deno entrypoint types'
    }
    else {
        Write-Host 'PASSED: Deno entrypoint types' -ForegroundColor Green
    }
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
if (-not $actionlint) {
    Write-Host 'SKIPPED: actionlint not found. Use the curl.exe recipe in the comment above to run this locally; CI downloads the pinned release on every pull request.' -ForegroundColor Yellow
    $skipped += 'Workflow lint'
}
else {
    # actionlint hands the shell embedded in a `run:` block to shellcheck, and checks only
    # the YAML and the expression grammar when shellcheck is not on PATH - silently, which
    # is how an `SC2024`-class finding (a redirect that `sudo` never sees) reached CI. The
    # gap is reported as a skip so a trimmed run can never be read as a fully green one.
    $shellcheck = Get-Command shellcheck -ErrorAction SilentlyContinue
    if (-not $shellcheck) {
        Write-Host 'WARNING: shellcheck not found - the shell embedded in a `run:` block is NOT being checked.' -ForegroundColor Yellow
        Write-Host '         Install with `scoop install shellcheck` to get the answer CI gives.' -ForegroundColor DarkGray
        $skipped += 'Workflow lint (shellcheck)'
    }
    $actionlintRun = Start-Process -FilePath $actionlint.Source -NoNewWindow -Wait -PassThru
    if ($actionlintRun.ExitCode -ne 0) {
        Write-Host ('FAILED (exit ' + $actionlintRun.ExitCode + '): Workflow lint') -ForegroundColor Red
        $failed += 'Workflow lint'
    }
    else {
        Write-Host 'PASSED: Workflow lint' -ForegroundColor Green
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
    $gitleaksArgs = @('git', '.', '--no-banner', '--redact')
    $gitleaksRun = Start-Process -FilePath $gitleaks.Source -ArgumentList $gitleaksArgs -NoNewWindow -Wait -PassThru
    if ($gitleaksRun.ExitCode -ne 0) {
        Write-Host ('FAILED (exit ' + $gitleaksRun.ExitCode + '): Secret scan') -ForegroundColor Red
        $failed += 'Secret scan'
    }
    else {
        Write-Host 'PASSED: Secret scan' -ForegroundColor Green
    }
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
if (-not $psql) {
    Write-Host 'SKIPPED: psql not found. Install PostgreSQL 13+ and set PGHOST/PGUSER/PGPASSWORD to run this locally; CI runs it on every pull request.' -ForegroundColor Yellow
    $skipped += 'Migration parity'
}
else {
    $scratchDb = 'telemetry_test'
    $psqlArgs = @('-v', 'ON_ERROR_STOP=1')
    if ([string]::IsNullOrWhiteSpace($env:PGUSER)) {
        $psqlArgs += @('-U', 'postgres')
        Write-Host '  PGUSER is not set, so psql connects as `postgres`. Set PGUSER to use another role.' -ForegroundColor DarkGray
    }
    $migrationOk = $true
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
        }
    }
    if ($migrationOk) {
        & $psql.Source @psqlArgs '-d' $scratchDb '-f' 'Server/supabase/tests/migrations_test.sql'
        if ($LASTEXITCODE -ne 0) { $migrationOk = $false }
    }
    if ($migrationOk) {
        Write-Host 'PASSED: Migration parity' -ForegroundColor Green
    }
    else {
        Write-Host 'FAILED: Migration parity' -ForegroundColor Red
        $failed += 'Migration parity'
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
    $snap = Start-Process -FilePath $godotExe -ArgumentList $snapArgs -NoNewWindow -Wait -PassThru
    if ($snap.ExitCode -ne 0) {
        Write-Host ('FAILED (exit ' + $snap.ExitCode + '): UI snapshots') -ForegroundColor Red
        $failed += 'UI snapshots'
    }
    else {
        Write-Host 'PASSED: UI snapshots (reports/ui-snapshots/)' -ForegroundColor Green
    }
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
    $play = Start-Process -FilePath $godotExe -ArgumentList $playArgs -NoNewWindow -Wait -PassThru
    if ($play.ExitCode -ne 0) {
        Write-Host ('FAILED (exit ' + $play.ExitCode + '): UI playtest') -ForegroundColor Red
        $failed += 'UI playtest'
    }
    else {
        Write-Host 'PASSED: UI playtest (reports/ui-playtest/)' -ForegroundColor Green
    }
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
    $probe = Start-Process -FilePath $godotExe -ArgumentList $probeArgs -NoNewWindow -Wait -PassThru
    if ($probe.ExitCode -ne 0) {
        Write-Host ('FAILED (exit ' + $probe.ExitCode + '): Font sharpness') -ForegroundColor Red
        $failed += 'Font sharpness'
    }
    else {
        Write-Host 'PASSED: Font sharpness (reports/font-probe/)' -ForegroundColor Green
    }
}

# -Review is the optional second-pass diff review. It is deliberately not one of the
# CI gates: CI posts the same report as a pull-request comment, while -Review (with
# --strict) fails locally on the high-signal rules so a branch can be fixed first.
if ($Review) {
    Write-Host ''
    Write-Host '=== Second-pass review (-Review) ===' -ForegroundColor Cyan
    $reviewArgs = @('--headless', '--path', '.', '--script', 'res://Tools/review_diff.gd', '--', '--base', 'origin/main', '--strict')
    # The process handle must not be named `$review`: PowerShell variables are
    # case-insensitive, so `$review` is the `-Review` switch itself, and assigning a
    # Process to a SwitchParameter throws before the exit code can be read.
    $reviewRun = Start-Process -FilePath $godotExe -ArgumentList $reviewArgs -NoNewWindow -Wait -PassThru
    if ($reviewRun.ExitCode -ne 0) {
        Write-Host ('FAILED (exit ' + $reviewRun.ExitCode + '): Second-pass review') -ForegroundColor Red
        $failed += 'Second-pass review'
    }
    else {
        Write-Host 'PASSED: Second-pass review' -ForegroundColor Green
    }
}

Write-Host ''
if ($skipped.Count -gt 0) {
    Write-Host ('PRE-FLIGHT SKIPPED (missing tool, CI runs them): ' + ($skipped -join ', ')) -ForegroundColor Yellow
}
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
