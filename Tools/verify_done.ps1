#!/usr/bin/env pwsh
# Answer one question with a deterministic verdict: is the last recorded gate sweep
# still a valid proof of the tree in front of us?
#
# Why a separate tool instead of a rule: "run the gates before you call it done" is
# an instruction the model has to *remember*, and the failure mode it prevents is
# exactly the one a long or compacted session cannot see - the ledger says PASS but
# the source changed afterwards, so the verdict is about a commit nobody has. This
# turns the instruction into a check any agent, hook or human can run for a boolean:
# the sweep must exist, it must have no FAIL line, and nothing it judged may have
# moved since it ran. `git status` cannot tell you that and neither can memory.
# A recorded verification-gated task whose Check has not passed is the same claim one
# level down, so it is refused here too (RT-13 in the guardrail red team).
#
# It reads `reports/last_gate_summary.txt` - the tab-separated ledger Tools/preflight.ps1
# writes and Tools/session_context.ps1 reads back - so the three tools can never
# disagree about what the last sweep said.
#
# -Staged judges only the index (what a commit would contain) instead of the whole
# working tree; `.githooks/pre-commit` uses it, because a scratch file left in the
# tree must not block a commit it is not part of.
#
# -Strict also requires that the sweep covered whole domains (`full`, or `scoped` with the
# branch's own domains in its `# scope:` line) and that the four load-bearing gates are named
# in the ledger. The list is deliberate: a stop gate that quietly accepts a subset is the same
# bug it exists to catch, so a gate rename must be reflected here rather than silently dropping
# out. A scoped ledger is checked the other way round as well: see the domain loop below.
#
# -Proof prints a paste-ready block for the "Proof" section of
# .github/PULL_REQUEST_TEMPLATE.md, so the reviewer reads evidence instead of a claim.
#
# Usage:
#   pwsh -File Tools/verify_done.ps1
#   pwsh -File Tools/verify_done.ps1 -Staged -Strict
#   pwsh -File Tools/verify_done.ps1 -Proof
#
# Exit codes: 0 the sweep still proves this tree, 1 it does not, 2 it cannot tell
# (no repository, or no ledger at all - which is "unverified", never "verified").

param(
    [switch]$Staged,
    [switch]$Strict,
    [switch]$Proof
)

$ErrorActionPreference = 'Stop'

# `-Fast` leaves these four in place, so a subset run can never satisfy -Strict:
# the data gate, the compile gate, the unit tests and the anti-slop ratchet are what
# the cheap loop is allowed to skip and the commit is not.
$requiredGates = @('Validate game data', 'Compile all scripts', 'Unit tests (gdUnit4)', 'Anti-slop lint')

# State that lives beside the sources but is not a source change: the sweep writes
# reports/ and Docs/ itself, the editor caches .godot/, and the rest is scratch. A
# file under one of these cannot invalidate a verdict it did not inform.
$ignoredPaths = @(
    '^reports/',
    '^Docs/',
    '^\.godot/',
    '^Trash/',
    '^Playground/',
    '(^|/)__pycache__/',
    '^\.ruff_cache/',
    '^\.venv/',
    '^supabase/\.temp/',
    '^supabase/\.branches/'
)
$ignoredNames = @('HANDOFF.md', '.gdignore')

# One predicate for both consumers: the freshness loop and the scope loop judge the same path list,
# and a filter applied in one but not the other reads a scratch file as a changed source in one
# direction and as a committed domain in the other.
function Test-IgnoredPath {
    param([string]$Normalised)
    foreach ($pattern in $ignoredPaths) {
        if ($Normalised -match $pattern) { return $true }
    }
    $leaf = Split-Path -Leaf $Normalised
    foreach ($ignoredName in $ignoredNames) {
        if ($leaf -eq $ignoredName) { return $true }
    }
    return $false
}

# The domains a `-Scoped` sweep may report as SKIP. A path in one of these may only ride a ledger
# whose `# scope:` line names that domain, so a narrowed local sweep cannot certify a commit from a
# domain it skipped.
# SYNC: these prefixes must match Tools/preflight.ps1's $script:DOMAIN_PATTERNS.
$DOMAIN_PATTERNS = [ordered]@{
    tools  = '^(Tools/|\.githooks/|\.agents/|\.cline/|\.clinerules$|AGENTS\.md$)'
    server = '^(Server/|supabase/)'
    ci     = '^\.github/'
}

$git = Get-Command git -ErrorAction SilentlyContinue
if (-not $git) {
    Write-Output 'verify_done: git not found on PATH, so the sweep cannot be tied to a tree.'
    exit 2
}

$root = & $git.Source 'rev-parse' '--show-toplevel' 2>$null
if ($LASTEXITCODE -ne 0 -or -not $root) {
    Write-Output 'verify_done: not inside a git repository.'
    exit 2
}
$root = ([string]$root).Trim()

$ledgerPath = Join-Path $root 'reports/last_gate_summary.txt'
if (-not (Test-Path -LiteralPath $ledgerPath)) {
    Write-Output 'NOT VERIFIED: no gate sweep recorded.'
    Write-Output '  run: pwsh -File Tools/preflight.ps1 -Summary'
    Write-Output '  a missing ledger is unverified, never a pass.'
    exit 2
}

# The header is the sweep's own account of itself; the `#` lines are not verdicts.
$sweepWhen = ''
$sweepMode = ''
$sweepHead = ''
$sweepScope = ''
# SYNC: Tools/preflight.ps1 records the paths already gone when the sweep ran; a deletion has no mtime.
$sweepDeleted = @{}
$verdicts = @()
foreach ($line in (Get-Content -LiteralPath $ledgerPath)) {
    if ($line.StartsWith('#')) {
        if ($line -match '^#\s*Tools/preflight\.ps1\s*-\s*(?<when>.+?)\s*-\s*mode:\s*(?<mode>.+?)\s*-\s*HEAD\s*(?<head>.*)$') {
            $sweepWhen = $Matches['when']
            $sweepMode = $Matches['mode']
            $sweepHead = $Matches['head']
        }
        if ($line -match '^#\s*scope:\s*(?<scope>[^-\r\n]*?)\s*(-.*)?$') {
            $sweepScope = ([string]$Matches['scope']).Trim()
        }
        if ($line -match '^#\s*deleted:\s*(?<paths>.*)$') {
            foreach ($entry in ($Matches['paths'] -split '\s*,\s*')) {
                $normalised = ([string]$entry).Trim() -replace '\\', '/'
                if ($normalised) { $sweepDeleted[$normalised] = $true }
            }
        }
        continue
    }
    $fields = $line -split "`t"
    if ($fields.Count -lt 2) { continue }
    $detail = ''
    if ($fields.Count -ge 3) { $detail = ($fields[2..($fields.Count - 1)] -join "`t") }
    $verdicts += [pscustomobject]@{ Status = $fields[0]; Name = $fields[1]; Detail = $detail }
}

$sweepTimeUtc = (Get-Item -LiteralPath $ledgerPath).LastWriteTimeUtc
$passed = @($verdicts | Where-Object { $_.Status -eq 'PASS' }).Count
$failed = @($verdicts | Where-Object { $_.Status -eq 'FAIL' })
$skipped = @($verdicts | Where-Object { $_.Status -eq 'SKIP' })

$problems = @()

# 1. A recorded failure is the whole answer: nothing about the tree can make it green.
foreach ($verdict in $failed) {
    $line = '  FAIL ' + $verdict.Name
    if ($verdict.Detail) { $line += ' - ' + $verdict.Detail }
    $problems += $line
}

# 2. A subset sweep is not a proof of a commit. Only -Strict asks, because the inner
# loop is allowed to be a subset and the caller knows which one it wants.
if ($Strict) {
    if ($sweepMode -notmatch '^(full|scoped)') {
        $problems += ('  the sweep was a subset (mode: ' + $sweepMode + '), so the gates it skipped are unproven')
    }
    foreach ($required in $requiredGates) {
        $recorded = @($verdicts | Where-Object { $_.Name -eq $required })
        if ($recorded.Count -eq 0) {
            $problems += ('  the ledger never names the gate "' + $required + '"; a full sweep always does')
        }
    }
}

# 3. A task the session recorded as verification-gated is done only when its own Check exits 0
# (`Tools/task_progress.py` owns the file). A summary that claims completion over a pending task is
# the false-completion failure RT-13 names, and the last moment to notice is the stop gate - so the
# comparison is made here instead of being left to a reader's memory. No file is a session that kept
# no task list, which proves nothing either way and is not failed.
$progressPath = Join-Path $root 'reports/task_progress.json'
if (Test-Path -LiteralPath $progressPath) {
    try {
        $state = Get-Content -LiteralPath $progressPath -Raw | ConvertFrom-Json
        $items = @()
        if ($null -ne $state -and $null -ne $state.items) {
            $items = @($state.items | Where-Object { $null -ne $_.id })
        }
        foreach ($item in @($items | Where-Object { $_.passes -ne $true })) {
            $line = '  task not met: ' + ([string]$item.description).Trim()
            if ($item.check) { $line += ' (Check: ' + ([string]$item.check).Trim() + ')' }
            $problems += $line
        }
    }
    catch {
        $problems += '  reports/task_progress.json is unreadable, so the tasks it records are unproven'
    }
}

# RT-13: the handoff and snapshot prose may not claim a green completion over a FAIL ledger.
$pythonCommand = Get-Command python -ErrorAction SilentlyContinue
if ($null -eq $pythonCommand) { $pythonCommand = Get-Command python3 -ErrorAction SilentlyContinue }
$completionScript = Join-Path $root 'Tools/verify_summary.py'
$claimFiles = @()
foreach ($claimName in @('HANDOFF.md', 'reports/session_snapshot.md')) {
    $claimPath = Join-Path $root $claimName
    if (Test-Path -LiteralPath $claimPath) {
        $claimFiles += [pscustomobject]@{ Name = $claimName; Path = $claimPath }
    }
}
if ($null -ne $pythonCommand -and (Test-Path -LiteralPath $completionScript)) {
    foreach ($claim in $claimFiles) {
        $checkerRaw = & $pythonCommand.Source $completionScript --root $root --completion-file $claim.Path --json 2>&1
        $checkerExit = $LASTEXITCODE
        $checkerText = ($checkerRaw | Out-String).Trim()
        $verdict = $null
        try { $verdict = $checkerText | ConvertFrom-Json } catch { $verdict = $null }
        if ($null -ne $verdict -and $verdict.passed -eq $true) { continue }
        if ($null -ne $verdict -and $verdict.passed -eq $false) {
            $problems += ('  completion claim in ' + $claim.Name + ' contradicts the gate ledger (Tools/verify_summary.py --completion-file ' + $claim.Name + ')')
        }
        else {
            $firstLine = ($checkerText -split "`n" | Select-Object -First 1)
            $problems += ('  completion claim check for ' + $claim.Name + ' failed (exit ' + $checkerExit + '): ' + $firstLine)
        }
    }
}
elseif ($claimFiles.Count -gt 0) {
    $problems += '  completion claim could not be checked: python or Tools/verify_summary.py is missing'
}

# 4. Freshness: a verdict is about the bytes it read. Anything that changed after the
# ledger was written - staged or not, added or deleted - makes it a verdict about a
# previous tree.
$changedPaths = @()
if ($Staged) {
    $changedPaths = @(& $git.Source 'diff' '--cached' '--name-only' '--diff-filter=ACMRD' 2>$null)
    if ($LASTEXITCODE -ne 0) {
        $problems += '  could not list the staged paths, so freshness is unproven'
    }
}
else {
    $changedPaths = @(& $git.Source 'diff' '--name-only' 'HEAD' 2>$null)
    if ($LASTEXITCODE -ne 0) {
        # No commit yet, or a repository git cannot diff: say so rather than pass.
        $problems += '  could not list changes against HEAD, so freshness is unproven'
    }
    $untracked = @(& $git.Source 'ls-files' '--others' '--exclude-standard' 2>$null)
    if ($untracked) { $changedPaths += $untracked }

    # A commit landed after a full sweep leaves `git diff HEAD` empty, so without this a sweep of
    # A certifies B - measured: `main` fast-forwarded 791c9b4b -> 8a7d2e6c and this gate still
    # said VERIFIED over a tree the sweep never saw. The commit wrote those paths, so they carry a
    # newer mtime than the ledger and the loop below is what judges them; a file the sweep already
    # read as dirty is older than the ledger and rides. The scoped branch does this in its domain
    # loop, and a subset sweep was never a proof of a commit.
    if ($sweepMode -match '^full') {
        $landedFrom = ''
        if ($sweepHead -match '^(?<sha>[0-9a-f]{7,40})\b') { $landedFrom = $Matches['sha'] }
        if ($landedFrom) {
            & $git.Source 'rev-parse' '--verify' '--quiet' ($landedFrom + '^{commit}') 2>$null | Out-Null
            if ($LASTEXITCODE -ne 0) {
                $problems += ('  the ledger names HEAD ' + $sweepHead + ', which git cannot diff against this tree, so what landed after that sweep is unproven')
            }
            else {
                $landedSince = @(& $git.Source 'diff' '--name-only' '--diff-filter=ACMRD' $landedFrom 'HEAD' 2>$null)
                if ($landedSince) { $changedPaths += $landedSince }
            }
        }
    }
}

$stale = @()
foreach ($entry in $changedPaths) {
    $relative = ([string]$entry).Trim()
    if ($relative -eq '') { continue }
    $normalised = $relative -replace '\\', '/'

    if (Test-IgnoredPath -Normalised $normalised) { continue }

    $onDisk = Join-Path $root ($normalised -replace '/', [System.IO.Path]::DirectorySeparatorChar)
    if (-not (Test-Path -LiteralPath $onDisk)) {
        # A recorded deletion was judged by the sweep, so staging it is not a later edit.
        if ($sweepDeleted.ContainsKey($normalised)) { continue }
        # A deleted script or scene invalidates the sweep at once: a deletion has no
        # mtime, and there is no timestamp that could prove it was already gone.
        $stale += ($normalised + ' (deleted since the sweep)')
        continue
    }
    # Two seconds of grace for filesystem timestamp granularity: gate logs and copies
    # land inside the same second as the ledger and must not read as later edits.
    if ((Get-Item -LiteralPath $onDisk).LastWriteTimeUtc -gt $sweepTimeUtc.AddSeconds(2)) {
        $stale += $normalised
    }
}
foreach ($path in $stale) {
    $problems += ('  changed after the sweep: ' + $path)
}
if ($stale.Count -gt 0) {
    $problems += '  re-run: pwsh -File Tools/preflight.ps1 -Summary'
}

# A path the scope line omits may not ride the ledger; a full sweep writes no scope line, and a
# `mode: scoped` ledger without one proves nothing about domains - so it is refused rather than
# read as "no scope, no constraint".
if ($sweepMode -match '^scoped') {
    if (-not $sweepScope) {
        $problems += '  the ledger says mode: scoped but records no # scope: line, so the domains it judged are unproven'
    }
    else {
        $judgedDomains = @()
        if ($sweepScope -ne 'none') {
            $judgedDomains = @($sweepScope -split '\s*,\s*' | Where-Object { $_ })
        }
        # SYNC: a commit after the sweep leaves no mtime for `git diff HEAD` to see, so its paths join this check.
        $sweepHeadSha = ''
        if ($sweepHead -match '^(?<sha>[0-9a-f]{7,40})\b') { $sweepHeadSha = $Matches['sha'] }
        $committedSince = @{}
        $sweepBaseRead = $false
        if ($sweepHeadSha) {
            & $git.Source 'rev-parse' '--verify' '--quiet' ($sweepHeadSha + '^{commit}') 2>$null | Out-Null
            if ($LASTEXITCODE -eq 0) {
                $sweepBaseRead = $true
                foreach ($entry in @(& $git.Source 'diff' '--name-only' '--diff-filter=ACMRD' $sweepHeadSha 'HEAD' 2>$null)) {
                    $path = ([string]$entry).Trim() -replace '\\', '/'
                    if ($path) { $committedSince[$path] = $true }
                }
            }
        }
        # A rebase, an amend or a `git gc` can leave the ledger's commit undiffable, and an empty
        # path list would then read as "nothing landed since": the sweep is refused, not narrowed.
        if (-not $sweepBaseRead) {
            $problems += ('  the ledger names HEAD ' + $sweepHead + ', which git cannot diff against this tree, so what landed after that sweep is unproven')
        }
        $judgedPaths = @()
        foreach ($entry in $changedPaths) {
            $relative = ([string]$entry).Trim()
            if ($relative -eq '') { continue }
            $judgedPaths += ($relative -replace '\\', '/')
        }
        foreach ($path in $committedSince.Keys) { $judgedPaths += $path }
        # One path can be both committed after the sweep and dirty again: two lines would read as
        # two findings, and the second says nothing the first did not.
        $judgedPaths = @($judgedPaths | Select-Object -Unique)
        foreach ($normalised in $judgedPaths) {
            if (Test-IgnoredPath -Normalised $normalised) { continue }
            foreach ($domain in $DOMAIN_PATTERNS.Keys) {
                if ($normalised -notmatch $DOMAIN_PATTERNS[$domain]) { continue }
                if ($judgedDomains -notcontains $domain) {
                    $when = 'is in'
                    if ($committedSince.ContainsKey($normalised)) { $when = 'was committed after the sweep and is in' }
                    $problems += ('  ' + $normalised + ' ' + $when + ' the ' + $domain + ' domain, which that scoped sweep did not judge')
                }
                break
            }
        }
    }
}

$sweepLabel = 'mode: ' + $sweepMode
if ($sweepWhen) { $sweepLabel += ', ' + $sweepWhen }
if ($sweepHead) { $sweepLabel += ', HEAD ' + $sweepHead }

# The session's one-line goal, recorded by `Tools/session_context.ps1 -Intent`. It rides with the
# verdict because goal drift is the failure a long session cannot see: every gate can be green over
# work that is not the work the session set out to do, and the last moment to notice is here.
# Informational only - no recorded intent is a session that never stated one, not a failure.
$intent = ''
$intentPath = Join-Path $root 'reports/session_intent.txt'
if (Test-Path -LiteralPath $intentPath) {
    try {
        $firstLine = @(Get-Content -LiteralPath $intentPath -ErrorAction SilentlyContinue)
        if ($firstLine.Count -gt 0) { $intent = ([string]$firstLine[0]).Trim() }
    }
    catch { $intent = '' }
}

if ($problems.Count -gt 0) {
    Write-Output ('NOT VERIFIED: the last sweep (' + $sweepLabel + ') does not prove this tree.')
    foreach ($problem in $problems) { Write-Output $problem }
    if ($intent) { Write-Output ('  intent on record: ' + $intent) }
    exit 1
}

if ($Proof) {
    Write-Output '## Proof (Tools/verify_done.ps1)'
    Write-Output ('- Sweep: ' + $sweepLabel + ' - ' + $verdicts.Count + ' gates, ' + $passed + ' PASS, ' + $skipped.Count + ' SKIP')
    if ($sweepScope) { Write-Output ('- Scope: ' + $sweepScope + ' - every other domain read SKIP, and CI judges it') }
    if ($intent) { Write-Output ('- Intent: ' + $intent) }
    # A scoped sweep skips whole domains, so one line per gate would bury the PR body it is pasted into.
    foreach ($verdict in @($skipped | Where-Object { $_.Detail -notlike '*(-Scoped)' })) {
        $line = '- SKIP: ' + $verdict.Name
        if ($verdict.Detail) { $line += ' - ' + $verdict.Detail }
        Write-Output $line
    }
    foreach ($group in @($skipped | Where-Object { $_.Detail -like '*(-Scoped)' } | Group-Object -Property Detail)) {
        $groupCount = @($group.Group).Count
        $noun = ' gates'
        if ($groupCount -eq 1) { $noun = ' gate' }
        Write-Output ('- SKIP (' + $groupCount + $noun + '): ' + $group.Name)
    }
    Write-Output '- Nothing the sweep judged has changed since it ran.'
    exit 0
}

Write-Output ('VERIFIED: the last sweep (' + $sweepLabel + ') still covers this tree - ' + $passed + '/' + $verdicts.Count + ' gates PASS, ' + $skipped.Count + ' SKIP.')
if ($intent) { Write-Output ('  intent on record: ' + $intent) }
exit 0
