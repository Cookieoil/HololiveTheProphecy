#!/usr/bin/env pwsh
# Print everything a fresh AI session needs to orient itself, in one call: the
# current branch, the working-tree state, the tracked files the tree has changed,
# the last five commits, the verdicts of the last gate sweep (reports/last_gate_summary.txt,
# written by Tools/preflight.ps1) and - when one exists - the structured handoff the
# previous session left behind (HANDOFF.md at the repo root, written by the `handoff`
# skill and gitignored on purpose, because it is ephemeral state rather than source),
# plus the feature-checklist progress parsed out of that handoff: an open `- [ ]` line
# is work the next turn still owes, and a summary must not promote it to done.
#
# The point is to replace five ad-hoc calls (git branch, git status, git log,
# read notes, grep for where I was) with one bounded read, so a new session boots
# from the last one's conclusions instead of re-deriving them.
#
# Every line goes to the success stream (never Write-Host), so `> file` or a pipe
# - including the AI agent reading stdout - keeps every section intact; colour
# would be noise to a machine reader, so none is emitted.
#
# Usage:
#   pwsh -File Tools/session_context.ps1
#
# Exit codes: 0 when a repository is found, 1 otherwise.
$ErrorActionPreference = 'Stop'

$git = Get-Command git -ErrorAction SilentlyContinue
if (-not $git) {
    Write-Output 'session_context.ps1: git not found on PATH.'
    exit 1
}

function Write-Section([string]$Title) {
    Write-Output ''
    Write-Output ('=== ' + $Title + ' ===')
}

# Bail out before printing anything if there is no repository: a "branch: HEAD,
# clean tree" report from outside a repo would read as a real, empty session.
$branch = & $git.Source 'rev-parse' '--abbrev-ref' 'HEAD' 2>$null
if ($LASTEXITCODE -ne 0) {
    Write-Output 'session_context.ps1: not inside a git repository.'
    exit 1
}

# The handoff lives at the repository root, not the caller's cwd, so the script
# works the same from any subdirectory (`Tools/`, `Server/`, ...).
$root = & $git.Source 'rev-parse' '--show-toplevel' 2>$null

Write-Section 'Branch'
Write-Output $branch

Write-Section 'Working tree (git status --short)'
$status = & $git.Source 'status' '--short'
if ($status) { Write-Output $status } else { Write-Output '(clean)' }

Write-Section 'Changed files (git diff --stat HEAD)'
# Untracked files are already named by the section above, so this one is the tracked
# delta: which files a half-finished edit touches, in one line each, without the diff.
$diffStat = & $git.Source '--no-pager' 'diff' '--stat' 'HEAD' 2>$null
if ($LASTEXITCODE -ne 0) {
    Write-Output 'No commit on this branch yet, so there is nothing to diff against.'
}
elseif ($diffStat) { Write-Output $diffStat }
else { Write-Output '(no changes against HEAD)' }

Write-Section 'Recent commits'
# --no-pager so the output is captured here instead of handed to less.
& $git.Source '--no-pager' 'log' '--oneline' '-5'

Write-Section 'Last gate run (reports/last_gate_summary.txt)'
# The ledger Tools/preflight.ps1 writes: one line per gate, PASS/FAIL/SKIP, plus the first
# line a failing gate printed. It is the one part of a verification run worth carrying into
# a new session - the log itself is noise, the verdict is the fact.
$gateSummaryPath = Join-Path $root 'reports/last_gate_summary.txt'
if (Test-Path -LiteralPath $gateSummaryPath) {
    Get-Content -LiteralPath $gateSummaryPath -TotalCount 40
}
else {
    Write-Output 'No gate run recorded yet. Run `pwsh -File Tools/preflight.ps1 -Summary` and'
    Write-Output 'the verdicts appear here, so the next session reads them instead of re-running.'
}

$handoffPath = Join-Path $root 'HANDOFF.md'

Write-Section 'Task progress (checklist in HANDOFF.md)'
# The feature checklist (`.agents/templates/feature_checklist.md`) is the one part of the note a
# summary must never promote: a `- [ ]` line is work the next turn still owes. Printing the open
# count and the first open item ahead of the note itself lets a resumed session start at the next
# unchecked line, and lets a compaction see that "done" is measured one criterion at a time.
if (Test-Path -LiteralPath $handoffPath) {
    $open = @()
    $done = 0
    $inFence = $false
    foreach ($line in (Get-Content -LiteralPath $handoffPath)) {
        # A fenced block is a snippet to copy, not a record of work: a `- [ ]` inside one is an
        # example, so adopting it as the next step would invent a task nobody agreed to.
        if ($line.Trim().StartsWith('```')) { $inFence = -not $inFence; continue }
        if ($inFence) { continue }
        if ($line -match '^\s*-\s*\[\s\]\s*(.+)$') { $open += $Matches[1].Trim() }
        elseif ($line -match '^\s*-\s*\[[xX]\]\s*(.+)$') { $done++ }
    }
    $total = $done + $open.Count
    if ($total -eq 0) {
        Write-Output 'No checklist in HANDOFF.md. A multi-session feature adds the block from'
        Write-Output '.agents/templates/feature_checklist.md so "done" is one line at a time.'
    }
    else {
        Write-Output ('{0}/{1} criteria met, {2} open.' -f $done, $total, $open.Count)
        if ($open.Count -gt 0) {
            Write-Output ('Next unchecked: ' + $open[0])
        }
        else {
            Write-Output 'Every criterion is checked; re-run each Check command before calling it done.'
        }
    }
}
else {
    Write-Output 'No handoff yet, so no checklist. See the handoff skill before a long session.'
}

Write-Section 'Handoff (HANDOFF.md)'
if (Test-Path -LiteralPath $handoffPath) {
    Get-Content -LiteralPath $handoffPath
}
else {
    Write-Output 'No handoff yet. End a long session with the `handoff` skill'
    Write-Output '(write HANDOFF.md at the repo root) so the next one resumes instead of re-deriving.'
}
exit 0
