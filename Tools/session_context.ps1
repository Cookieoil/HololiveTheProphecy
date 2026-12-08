#!/usr/bin/env pwsh
# Print everything a fresh AI session needs to orient itself, in one call: the
# current branch, the working-tree state, the last five commits and - when one
# exists - the structured handoff the previous session left behind
# (HANDOFF.md at the repo root, written by the `handoff` skill and gitignored on purpose,
# because it is ephemeral state rather than source).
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

Write-Section 'Recent commits'
# --no-pager so the output is captured here instead of handed to less.
& $git.Source '--no-pager' 'log' '--oneline' '-5'

Write-Section 'Handoff (HANDOFF.md)'
$handoffPath = Join-Path $root 'HANDOFF.md'
if (Test-Path -LiteralPath $handoffPath) {
    Get-Content -LiteralPath $handoffPath
}
else {
    Write-Output 'No handoff yet. End a long session with the `handoff` skill'
    Write-Output '(write HANDOFF.md at the repo root) so the next one resumes instead of re-deriving.'
}
exit 0
