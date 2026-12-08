#!/usr/bin/env pwsh
# Print everything a fresh AI session needs to orient itself, in one call: the
# current branch, the working-tree state, the last five commits and - when one
# exists - the structured handoff the previous session left behind
# (.agents/HANDOFF.md, written by the `handoff` skill and gitignored on purpose,
# because it is ephemeral state rather than source).
#
# The point is to replace five ad-hoc calls (git branch, git status, git log,
# read notes, grep for where I was) with one bounded read, so a new session boots
# from the last one's conclusions instead of re-deriving them.
#
# Usage:
#   pwsh -File Tools/session_context.ps1
#
# Exit codes: 0 when a repository is found, 1 otherwise.
$ErrorActionPreference = 'Stop'

$git = Get-Command git -ErrorAction SilentlyContinue
if (-not $git) {
    Write-Host 'session_context.ps1: git not found on PATH.' -ForegroundColor Red
    exit 1
}

function Write-Section([string]$Title) {
    Write-Host ''
    Write-Host ('=== ' + $Title + ' ===') -ForegroundColor Cyan
}

# Bail out before printing anything if there is no repository: a "branch: HEAD,
# clean tree" report from outside a repo would read as a real, empty session.
$branch = & $git.Source 'rev-parse' '--abbrev-ref' 'HEAD' 2>$null
if ($LASTEXITCODE -ne 0) {
    Write-Host 'session_context.ps1: not inside a git repository.' -ForegroundColor Red
    exit 1
}

Write-Section 'Branch'
Write-Output $branch

Write-Section 'Working tree (git status --short)'
$status = & $git.Source 'status' '--short'
if ($status) { Write-Output $status } else { Write-Host '(clean)' -ForegroundColor DarkGray }

Write-Section 'Recent commits'
# --no-pager so the output is captured here instead of handed to less.
& $git.Source '--no-pager' 'log' '--oneline' '-5'

Write-Section 'Handoff (.agents/HANDOFF.md)'
$handoff = '.agents/HANDOFF.md'
if (Test-Path -LiteralPath $handoff) {
    Get-Content -LiteralPath $handoff
}
else {
    Write-Host 'No handoff yet. End a long session with the `handoff` skill' -ForegroundColor DarkGray
    Write-Host '(write .agents/HANDOFF.md) so the next one resumes instead of re-deriving.' -ForegroundColor DarkGray
}
exit 0
