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
# -Snapshot writes the derived half of HANDOFF.md instead of printing it: the five
# facts an automatic compaction destroys (the branch, the gate verdicts, the symbols
# the working tree changed, the artifact trail of every file it created, modified or
# deleted, and the open checklist boxes) land on disk before the summary
# replaces the transcript, so the note is current even when nobody ran /checkpoint in
# time. It is the deterministic stand-in for a Cline PreCompact hook, which ADR 0007 keeps
# out of this Windows checkout (`.agents/adr/0007-session-state-is-a-tool-not-a-hook.md`).
# Only the block between the two snapshot markers is rewritten; every hand-written
# line is carried through untouched, because that is the half no tool can reconstruct.
# It also records a baseline (`reports/snapshot_state.txt`: commit, tree fingerprint,
# gate verdicts), which is what lets the second and third compaction in one long
# session be told only the delta instead of re-summarising settled work. And it
# enforces the note's one-screen budget: past `$handoffCap` (the same 6,000 B
# `Tools/context_budget.py` holds HANDOFF.md to) the older Dead ends and Decisions
# bullets are archived into `reports/session_lessons.jsonl` and dropped from the note,
# because the checkpoint is refreshed by commands nobody aimed at it and an automatic
# compaction fires without asking.
#
# -ForCompaction prints the same facts cut down to what a summary must keep and
# nothing else: the branch at its commit, whether the tree is dirty, the gate
# verdicts as counts plus only the failing and skipped lines, the first open
# checklist item, the symbols the working tree has changed (read from the diff, so
# it survives a session that never wrote a note), the artifact trail of the files
# the diff and the untracked set name, what moved since the last -Snapshot, and the
# six handoff sections a compaction destroys first (Verified, Decisions, In progress,
# Next step, Dead ends, Open questions). It is what
# `.cline/workflows/compress.md` hands to `/smol`, so the summary that replaces a
# long transcript is anchored to recorded evidence instead of narrated into being.
#
# -SmolPrompt prints the instruction to paste into Cline's /smol when it asks what to keep: the
# deterministic facts inlined (branch, gate counts plus only the failing lines, the working set,
# the artifact trail, the open box, the note sections already carrying bullets) and a fixed section
# skeleton to answer in (`## Session intent`, `## State`, `## Next step`, `## Verified`, `## Dead
# ends`, `## Decisions`, `## Open questions`), so a summary cannot promote a FAIL, drop a file it
# was never asked about, or narrate instead of naming the next edit. `## Session intent` leads the
# skeleton because Factory's compression research puts intent first among the things a summary must
# preserve: a note that keeps every path but forgets what the session was for is a note the next
# turn resumes in the wrong direction. -ForCompaction is the anchor to *read*; this is the text
# to *send*, which is why it is a separate mode rather than one more line in that report.
#
# It also writes `reports/smol_keep.txt`: the paths and the decision/dead-end bullets it handed
# over, one tab-separated row each. `Tools/verify_summary.py` probes that record instead of asking
# for every file in `git status` and every bullet in the note - a summary cannot keep evidence it
# was never shown, and a note that outgrew a screen is the normal state after a long task. Each
# section is capped at the newest bullets for the same reason: the ones this task can still retry
# are the recent ones, and the rest stay in HANDOFF.md for the next turn to read.
#
# -DeadEnd "<approach> - <why it failed>", -Decision "<choice> - <why>", -Verify
# "<command> - <what it proved>" and -Finding "<path> - <what the file answered>" append one
# bullet each instead of rewriting the note. They exist for the facts a compaction destroys first -
# the exact failing command, the approach already ruled out, the reason a design went the way it
# did - recorded in the turn that learned them rather than remembered until a checkpoint, and all
# four are idempotent: a retried command is not a second proof, so re-running the same append adds
# nothing. A section is found by its short name, so a hand-written `## Verified` and the seeded
# `## Verified (ran and passed)` are one section. `-Finding` is the one of the four that does not
# touch the note: it annotates the read trail (`reports/session_findings.txt`, read beside
# `reports/session_reads.txt`), because a summary keeps the files the tree changed and drops the
# ones the turn read - and a path without its takeaway sends the next turn back to the file to
# remember one sentence.
#
# -Intent "<the one-line goal>" records what the session exists to reach, once, in
# `reports/session_intent.txt` (gitignored, tool-owned, rewritten rather than appended so a second
# goal replaces the first). Every later -Resume, -ForCompaction, -SmolPrompt and -Snapshot states
# it, because the goal is the first thing a compaction drops and the one field a note full of
# correct paths cannot recover: Factory's compression benchmark ranks intent above the rest.
#
# -Resume prints a boot card instead of the full ledger: the branch at its commit, the gate
# verdicts with only the failing lines, the next open checklist box with the Check command that
# closes it, the note's Next step, and how many dead ends are recorded - about six lines, plus a
# line only when something has already repeated (a dead end archived twice in
# `reports/session_lessons.jsonl`, or a summary probe that keeps failing in
# `reports/summary_history.jsonl`), so the rule gets built instead of the lesson re-learned. It is
# what a resumed (or just-compacted) session reads first, so re-orienting costs a screen rather
# than a file sweep, and the full ledger stays one command away when the card raises a question.
#
# -Reanchor prints the continuation card to paste immediately *after* `/smol` has replaced the
# transcript: the recorded goal, the branch at its commit, the gate verdicts, the next open box with
# the Check that closes it, the note's Next step, the dead ends still on the list, and the
# do-not-re-read trail. It is deliberately not `-Resume`: that card is the six-line first screen of a
# fresh turn, while this one is pasted into a conversation that has already read the note - and the
# read trail exists only here, because a summary keeps the files the tree *changed* and drops the ones
# the turn *read*. `-SmolPrompt` is what the summary is asked to keep; this is what the turn resuming
# from it acts on, which is why the two are separate modes.
#
# -ResetSession starts the next task from a clean note instead of a used one. The handoff skill says
# to overwrite HANDOFF.md, and that overwrite is what deletes the two sections a retro needs - so this
# mode archives them into `reports/session_lessons.jsonl` first (the store `Tools/session_lessons.py`
# ranks), clears the per-task trails under `reports/` (intent, read trail, findings, context pressure
# and the snapshot baseline) and rewrites the note as the seeded skeleton. It refuses while the note
# still owes an unchecked `- [ ]` box or the archive itself failed, because that rewrite would delete
# the work or the record; `-Force` is for the session that has decided the boxes are stale, and a
# durable plan belongs in PLAN.md, which this mode never touches. A fresh goal is then one `-Intent`
# away.
#
# -Quiet drops the success line of a write mode, so Tools/preflight.ps1, Tools/quick_check.ps1
# and Tools/run_test.ps1 can refresh the note as a side effect of a run without adding a line
# to the output a gate is judged on.
#
# Usage:
#   pwsh -File Tools/session_context.ps1
#   pwsh -File Tools/session_context.ps1 -Resume
#   pwsh -File Tools/session_context.ps1 -Reanchor
#   pwsh -File Tools/session_context.ps1 -ForCompaction
#   pwsh -File Tools/session_context.ps1 -SmolPrompt
#   pwsh -File Tools/session_context.ps1 -Snapshot
#   pwsh -File Tools/session_context.ps1 -Verify "pwsh -File Tools/preflight.ps1 - all gates green"
#   pwsh -File Tools/session_context.ps1 -DeadEnd "guessing the ledger format - it is tab separated"
#   pwsh -File Tools/session_context.ps1 -Decision "a tool, not a hook - the hook path is unproven on Windows"
#   pwsh -File Tools/session_context.ps1 -Finding "Tools/repo_mcp.py - the cap spills to reports/mcp/<tool>.log"
#   pwsh -File Tools/session_context.ps1 -Intent "ship the suffix rename - done when preflight is green"
#   pwsh -File Tools/session_context.ps1 -Snapshot -Quiet
#   pwsh -File Tools/session_context.ps1 -ResetSession
#   pwsh -File Tools/session_context.ps1 -ResetSession -Force
#   pwsh -File Tools/session_context.ps1 -TrimHandoff
#   pwsh -File Tools/session_context.ps1 -TrimHandoff -Keep 4
#
# An entry is taken literally. Backticks cannot be used to mark a command, because PowerShell
# consumes them as escapes before the value reaches the script; write the command plainly.
#
# Exit codes: 0 when a repository is found and the mode succeeded, 1 outside a repository or
# when the call is refused (two modes in one call, or an entry that is empty once trimmed).
param(
    [switch]$Resume,
    [switch]$Reanchor,
    [switch]$ForCompaction,
    [switch]$SmolPrompt,
    [switch]$Snapshot,
    [switch]$ResetSession,
    [switch]$TrimHandoff,
    [switch]$Force,
    [switch]$Quiet,
    [int]$Keep = 8,
    [string]$DeadEnd = '',
    [string]$Decision = '',
    [string]$Verify = '',
    [string]$Finding = '',
    [string]$Intent = ''
)

$ErrorActionPreference = 'Stop'

# `git` on PATH is the normal answer; the fallback names the two installs a Windows host has, because
# a client that launches this script hands it the PATH its own launcher had. An MCP server started
# before Git was installed otherwise answers "not found" over a machine where `git` runs - which reads
# as "no repository" on the boot card, the one line a resumed session trusts most.
function Resolve-Git {
    $found = Get-Command git -ErrorAction SilentlyContinue
    if ($found) { return $found }
    foreach ($base in @($env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:LOCALAPPDATA)) {
        if ([string]::IsNullOrWhiteSpace($base)) { continue }
        foreach ($relative in @('Git/cmd/git.exe', 'Programs/Git/cmd/git.exe')) {
            $candidate = Join-Path $base $relative
            if (-not (Test-Path -LiteralPath $candidate)) { continue }
            # `Get-Command` on the path rather than `Get-Item`: the callers use `.Source`, which a
            # FileInfo does not carry - returning one made every later `& $git.Source` fail with
            # "produced an object that was not valid" instead of running git.
            $resolved = Get-Command -Name $candidate -ErrorAction SilentlyContinue
            if ($resolved) { return $resolved }
        }
    }
    return $null
}

$git = Resolve-Git
if (-not $git) {
    Write-Output 'session_context.ps1: git not found on PATH.'
    exit 1
}

function Write-Section([string]$Title) {
    Write-Output ''
    Write-Output ('=== ' + $Title + ' ===')
}

# The three parsers below are shared by both modes, so the compact anchor and the full
# ledger can never disagree about what the gate ledger says or what the note asks for.

# The gate ledger is written tab-separated by Tools/preflight.ps1; the `#` lines are its
# own header (when it ran, against which commit) and are not verdicts.
function Get-GateVerdicts([string]$Path) {
    $verdicts = @()
    if (-not (Test-Path -LiteralPath $Path)) { return $verdicts }
    foreach ($line in (Get-Content -LiteralPath $Path)) {
        if ($line.StartsWith('#')) { continue }
        $fields = $line -split "`t"
        if ($fields.Count -lt 2) { continue }
        $detail = ''
        if ($fields.Count -ge 3) { $detail = ($fields[2..($fields.Count - 1)] -join "`t") }
        $verdicts += [pscustomobject]@{ Status = $fields[0]; Name = $fields[1]; Detail = $detail }
    }
    return $verdicts
}

# A `- [ ]` line is work the next turn still owes, and a fenced block is a snippet to
# copy - a `- [ ]` inside one is an example, so adopting it would invent a task.
# Several files are read as one checklist: HANDOFF.md is the session note, and PLAN.md (when a
# feature has one at the repository root) is the durable plan it belongs to. Aggregating them
# keeps a single answer to "what is still owed" instead of two lists that can disagree.
# The `Check:` line indented under a box (`.agents/templates/feature_checklist.md`) is carried
# with the open box as ` (Check: <command>)`, because a task without the command that closes it
# is what a summary promotes: the next turn needs the proof, not only the wording.
function Get-Checklist([string[]]$Paths) {
    $open = @()
    $done = 0
    foreach ($Path in $Paths) {
        if (-not $Path -or -not (Test-Path -LiteralPath $Path)) { continue }
        $lines = @(Get-Content -LiteralPath $Path)
        $inFence = $false
        for ($i = 0; $i -lt $lines.Count; $i++) {
            $line = $lines[$i]
            if ($line.Trim().StartsWith('```')) { $inFence = -not $inFence; continue }
            if ($inFence) { continue }
            if ($line -match '^\s*-\s*\[\s*\]\s*(.+)$') {
                $text = $Matches[1].Trim()
                # The first non-blank line below the box is its annotation line: a `Check:` there
                # is the command that closes it, and the loop stops either way so a box two lines
                # apart cannot inherit its neighbour's command.
                for ($j = $i + 1; $j -lt $lines.Count; $j++) {
                    if ($lines[$j].Trim().Length -eq 0) { continue }
                    if ($lines[$j] -match '^\s+[-*]?\s*Check:\s*(.+)$') {
                        $text = $text + ' (Check: ' + $Matches[1].Trim() + ')'
                    }
                    break
                }
                $open += $text
            }
            elseif ($line -match '^\s*-\s*\[[xX]\]\s*(.+)$') { $done++ }
        }
    }
    return [pscustomobject]@{ Open = $open; Done = $done; Total = ($done + $open.Count) }
}

# The one piece of evidence a compaction destroys that the note cannot supply when the
# session never wrote one: which declarations the working tree has changed. It is read from
# the diff's own added and removed lines - a `+func` names the function being written, a
# `-func` the one being replaced - because a summary that paraphrases "I was editing the
# resolver" loses which function, and re-deriving that costs the fold it was meant to save.
function Get-ChangedSymbols($Git) {
    $entries = @()
    $diff = & $Git.Source '--no-pager' 'diff' '-U0' 'HEAD' '--' '*.gd' 2>$null
    if ($LASTEXITCODE -eq 0 -and $diff) {
        $current = ''
        foreach ($line in @($diff)) {
            if ($line -match '^\+\+\+ b/(.+)$') { $current = $Matches[1]; continue }
            # `+++ /dev/null` is a deletion: it names no file, so its symbols would be orphaned.
            if ($line -match '^\+\+\+ /dev/null') { $current = ''; continue }
            if ($line -match '^[-+](static func|func|signal|class_name|const|var)\s+([A-Za-z_]\w*)') {
                $entries += ($current + ': ' + $Matches[1] + ' ' + $Matches[2])
            }
        }
    }
    $untracked = @(& $Git.Source 'ls-files' '--others' '--exclude-standard' '--' '*.gd' 2>$null)
    foreach ($path in $untracked) {
        if ($path) { $entries += ([string]$path + ': new script, nothing in the diff yet') }
    }
    return @($entries | Select-Object -Unique)
}

# `Docs/symbols.tsv` is the generated index (`Tools/gen_code_index.gd`): name, kind, and a
# `path:start-end` location. A declaration named by the diff plus its line range is what
# makes a summary resumable - without the range the next turn re-opens the whole file to
# find the function the diff had already named. A missing or stale index is not an error:
# the entry simply prints without a range, because the diff is still the evidence.
function Get-SymbolRanges([string]$Root) {
    $ranges = @{}
    $indexPath = Join-Path $Root 'Docs/symbols.tsv'
    if (-not (Test-Path -LiteralPath $indexPath)) { return $ranges }
    foreach ($line in (Get-Content -LiteralPath $indexPath)) {
        if ($line.StartsWith('#')) { continue }
        $fields = $line -split "`t"
        if ($fields.Count -lt 3) { continue }
        if ($fields[2] -notmatch '^(?<path>.+):(?<start>\d+)-(?<end>\d+)$') { continue }
        $key = $fields[0] + '|' + $Matches['path']
        if (-not $ranges.ContainsKey($key)) {
            $ranges[$key] = $Matches['start'] + '-' + $Matches['end']
        }
    }
    return $ranges
}

# Every `.gd` file the working tree touches, tracked or not: the symbols above name the
# declarations that moved, and a file whose only edit was inside a body moves none of them.
function Get-ChangedFiles($Git) {
    $files = @(& $Git.Source 'diff' '--name-only' 'HEAD' '--' '*.gd' 2>$null)
    $files += @(& $Git.Source 'ls-files' '--others' '--exclude-standard' '--' '*.gd' 2>$null)
    return @($files | Where-Object { $_ } | ForEach-Object { ([string]$_).Trim() } | Select-Object -Unique)
}

# The artifact trail: every file the working tree created, modified or deleted, whatever its
# extension. Factory's compression benchmark found artifact recall the field a summary drops most
# and a resumed session pays for - a note that says "I was editing the resolver" without the JSON
# it also touched sends the next turn hunting for the second file, and the working set above only
# parses `.gd`. Generated output (`Docs/`), the gate ledger (`reports/`), Godot's cache and the
# note itself are left out: a tool rewrites them, so listing them would bury the hand-edited files
# the trail exists to name.
function Get-ArtifactTrail($Git) {
    $created = @()
    $modified = @()
    $deleted = @()
    # `-uall` is load-bearing: without it git reports an untracked directory as one entry (`Data/`),
    # which names no file and would hide every new data file in it behind a folder name.
    $status = @(& $Git.Source 'status' '--porcelain' '-uall' 2>$null)
    foreach ($line in $status) {
        if (-not $line -or $line.Length -lt 4) { continue }
        $code = $line.Substring(0, 2)
        $path = $line.Substring(3).Trim().Trim('"')
        # A rename prints `old -> new`: the new path is the one the next turn edits.
        if ($path -match ' -> ') { $path = ($path -split ' -> ')[-1].Trim().Trim('"') }
        if ($path -eq 'HANDOFF.md' -or $path -eq 'PLAN.md') { continue }
        if ($path -match '^(Docs|reports|\.godot)/' -or $path -match '\.uid$') { continue }
        if ($code -eq '??' -or $code.Contains('A')) { $created += $path }
        elseif ($code.Contains('D')) { $deleted += $path }
        else { $modified += $path }
    }
    return [pscustomobject]@{ Created = @($created); Modified = @($modified); Deleted = @($deleted) }
}

# One bullet per category, each list capped, so the trail stays inside a screen while still naming
# the files a summary would otherwise drop. An empty category prints nothing at all, because a
# `deleted: none` line is a line the reader has to skip.
function Format-ArtifactList([string]$Kind, [string[]]$Files, [int]$Cap) {
    $entries = @($Files)
    if ($entries.Count -eq 0) { return '' }
    $listed = @($entries | Select-Object -First $Cap) -join ', '
    if ($entries.Count -gt $Cap) { $listed = $listed + ', +' + ($entries.Count - $Cap) + ' more' }
    return ('  - ' + $Kind + ': ' + $listed)
}

# The three category bullets, in the order a reader scans them: what is new, what moved, what is
# gone. Indented, because both the snapshot block and the anchor print it as a sub-list.
function Format-ArtifactTrail($Trail, [int]$Cap = 4) {
    $lines = @()
    foreach ($line in @(
            (Format-ArtifactList 'created' $Trail.Created $Cap),
            (Format-ArtifactList 'modified' $Trail.Modified $Cap),
            (Format-ArtifactList 'deleted' $Trail.Deleted $Cap)
        )) {
        if ($line) { $lines += $line }
    }
    return $lines
}

# The working tree as a comparable fingerprint (`status code path`), with the same exclusions the
# artifact trail applies: generated output, the gate ledger and the note itself are rewritten by a
# tool, so counting them would make every snapshot look like a change.
function Get-TreeFingerprint($Git) {
    $entries = @()
    foreach ($line in @(& $Git.Source 'status' '--porcelain' '-uall' 2>$null)) {
        if (-not $line -or $line.Length -lt 4) { continue }
        $code = $line.Substring(0, 2)
        $path = $line.Substring(3).Trim().Trim('"')
        if ($path -match ' -> ') { $path = ($path -split ' -> ')[-1].Trim().Trim('"') }
        if ($path -eq 'HANDOFF.md' -or $path -eq 'PLAN.md') { continue }
        if ($path -match '^(Docs|reports|\.godot)/' -or $path -match '\.uid$') { continue }
        $entries += ($code + ' ' + $path)
    }
    return @($entries | Sort-Object -Unique)
}

# The tree count a summary cares about: the work paths only. Generated output, the note and the
# gate ledger are rewritten by a tool, so counting them would make every checkpoint after the
# first look like an edit - and a checkpoint that is not byte-identical is drift.
function Format-Tree($Git) {
    $entries = @(Get-TreeFingerprint $Git)
    if ($entries.Count -eq 0) { return 'clean' }
    return ($entries.Count.ToString() + ' path(s) changed')
}

# The last snapshot's own evidence - its commit, its tree fingerprint and its gate verdicts - as
# one tab-separated record per line under `reports/` (gitignored, tool-owned, never swept up by the
# artifact trail). A missing or unreadable file is simply "no baseline", never an error.
function Read-SnapshotState([string]$Path) {
    $state = [pscustomobject]@{ Commit = ''; Tree = @(); Gates = @() }
    if (-not (Test-Path -LiteralPath $Path)) { return $state }
    foreach ($line in (Get-Content -LiteralPath $Path)) {
        $fields = $line -split "`t"
        if ($fields.Count -lt 2) { continue }
        switch ($fields[0]) {
            'commit' { $state.Commit = $fields[1] }
            'tree' { $state.Tree += $fields[1] }
            'gate' { if ($fields.Count -ge 3) { $state.Gates += ($fields[1] + ' ' + $fields[2]) } }
        }
    }
    return $state
}

function Save-SnapshotState([string]$Path, [string]$Commit, [string[]]$Tree, [string[]]$Gates) {
    $parent = Split-Path -Parent $Path
    if ($parent -and -not (Test-Path -LiteralPath $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    $lines = @('commit' + "`t" + $Commit)
    foreach ($entry in @($Tree)) { $lines += ('tree' + "`t" + $entry) }
    # `status name`: the name carries spaces, so the status is split off at the first space and the
    # rest stays one field rather than becoming a column the reader has to rejoin.
    foreach ($entry in @($Gates)) {
        $parts = ([string]$entry) -split ' ', 2
        if ($parts.Count -eq 2) { $lines += ('gate' + "`t" + $parts[0] + "`t" + $parts[1]) }
    }
    Set-Content -LiteralPath $Path -Encoding utf8 -Value $lines
}

# What changed since the note was last refreshed: the paths the tree gained or settled, and the
# gate verdicts that flipped. A second (or third) compaction in one long session otherwise
# re-summarises work the previous summary already anchored, which is where an anchored iterative
# summary drifts. A commit that moved since the snapshot makes every path look new, so that case
# reports a stale baseline instead of a list of false surprises.
function Get-SnapshotDelta($Git, [string]$StatePath, [string]$GatePath) {
    $state = Read-SnapshotState $StatePath
    $commit = ([string](& $Git.Source 'rev-parse' '--short' 'HEAD' 2>$null)).Trim()
    $delta = [pscustomobject]@{
        Baseline = ($state.Commit -ne '' -and $state.Commit -eq $commit)
        Stale    = ($state.Commit -ne '' -and $state.Commit -ne $commit)
        At       = $state.Commit
        New      = @()
        Settled  = @()
        Gates    = @()
    }
    if (-not $delta.Baseline) { return $delta }

    $paths = @(Get-TreeFingerprint $Git | ForEach-Object { ($_ -split ' ', 2)[1] })
    $before = @($state.Tree | ForEach-Object { ($_ -split ' ', 2)[1] })
    $delta.New = @($paths | Where-Object { $before -notcontains $_ })
    $delta.Settled = @($before | Where-Object { $paths -notcontains $_ })

    $was = @{}
    foreach ($entry in @($state.Gates)) {
        $parts = $entry -split ' ', 2
        if ($parts.Count -eq 2) { $was[$parts[1]] = $parts[0] }
    }
    $now = @{}
    foreach ($verdict in @(Get-GateVerdicts $GatePath)) { $now[$verdict.Name] = $verdict.Status }
    foreach ($name in @($now.Keys | Sort-Object)) {
        $previous = 'absent'
        if ($was.ContainsKey($name)) { $previous = $was[$name] }
        if ($previous -ne $now[$name]) { $delta.Gates += ($name + ': ' + $previous + ' -> ' + $now[$name]) }
    }
    foreach ($name in @($was.Keys | Sort-Object)) {
        if (-not $now.ContainsKey($name)) { $delta.Gates += ($name + ': ' + $was[$name] + ' -> absent') }
    }
    return $delta
}

# The delta as the one or two lines a summary has to be told, capped like every other list here.
# Empty when there is no baseline (a first snapshot) or nothing moved, so a first compaction reads
# exactly as it did before.
function Format-SnapshotDelta($Delta, [int]$Cap = 4) {
    if (-not $Delta.Baseline) {
        if ($Delta.Stale) {
            return @('the last snapshot was against ' + $Delta.At + ', not HEAD - treat every path as new')
        }
        return @()
    }
    $lines = @()
    if ($Delta.New.Count -gt 0) {
        $listed = @($Delta.New | Select-Object -First $Cap) -join ', '
        if ($Delta.New.Count -gt $Cap) { $listed = $listed + ', +' + ($Delta.New.Count - $Cap) + ' more' }
        $lines += ('new: ' + $listed)
    }
    if ($Delta.Settled.Count -gt 0) {
        $listed = @($Delta.Settled | Select-Object -First $Cap) -join ', '
        if ($Delta.Settled.Count -gt $Cap) { $listed = $listed + ', +' + ($Delta.Settled.Count - $Cap) + ' more' }
        $lines += ('settled since then: ' + $listed)
    }
    if ($Delta.Gates.Count -gt 0) {
        $lines += ('gates: ' + (@($Delta.Gates | Select-Object -First $Cap) -join '; '))
    }
    if ($lines.Count -eq 0) { return @('nothing has changed since the last snapshot') }
    return $lines
}

# Two files under reports/ record the friction this checkout keeps paying: `session_lessons.jsonl`
# (the dead ends and decisions archived from past notes) and `summary_history.jsonl` (one row per
# compaction-summary check). Reading them in the boot card turns "this keeps going wrong" into a
# count on the first turn, so a repeat becomes a rule to build instead of a memory to keep
# (`.agents/skills/retro.md`). Only dead ends are counted there: a decision recorded twice is a
# convention being followed, and printing it as a repeat would teach the reader to skip the line.
# Both are gitignored state: a missing or unreadable file is silence.
function Read-JsonLines([string]$Path) {
    $rows = @()
    if (-not (Test-Path -LiteralPath $Path)) { return $rows }
    foreach ($line in (Get-Content -LiteralPath $Path)) {
        if ($line.Trim().Length -eq 0) { continue }
        try { $rows += ($line | ConvertFrom-Json) }
        catch { continue }
    }
    return $rows
}

# WINDOW: only the newest summary checks, the same window `Tools/eval_workflow.py` reads
# (`WINDOW_RUNS`). Evidence the keep-list has since fixed rolls out of the count instead of being
# reported on every resume for the rest of the task - the 6 pre-fix preservation FAILs this line
# printed on 2026-12-14 were three days old and no new check had judged them.
$frictionWindow = 10

# The one or two lines a resumed session should see: an approach that has already failed twice, and a
# summary probe that keeps failing. Empty when nothing repeats, because a card that always prints an
# "all clear" line is a line the reader learns to skip.
function Get-FrictionLines([string]$Root) {
    $lines = @()
    $counts = @{}
    foreach ($row in @(Read-JsonLines (Join-Path $Root 'reports/session_lessons.jsonl'))) {
        # The store holds decisions beside the dead ends, and a decision recorded twice is a
        # convention being followed - only a dead end is an approach that already failed.
        $section = ([string]$row.section).Trim().ToLowerInvariant()
        if ($section -and $section -ne 'dead_ends') { continue }
        $text = ([string]$row.text).Trim()
        if (-not $text) { continue }
        # The approach is the text before the reason, so the same mistake with a new excuse is one
        # count - the rule this line asks for is about the approach, not about the wording.
        $head = ([regex]::Split($text, '\s+[-\u2014]\s+', 2))[0].Trim().ToLowerInvariant()
        if (-not $head) { continue }
        if (-not $counts.ContainsKey($head)) { $counts[$head] = 0 }
        $counts[$head] = $counts[$head] + 1
    }
    $repeats = @($counts.Keys | Where-Object { $counts[$_] -gt 1 } | Sort-Object)
    if ($repeats.Count -gt 0) {
        $named = @($repeats | Select-Object -First 2) -join '; '
        $lines += ('repeat: ' + $repeats.Count + ' approach(es) already failed twice (' + $named + ') - build the rule, do not re-learn it: python Tools/session_lessons.py --report')
    }

    $probeFails = @{}
    $rows = @(Read-JsonLines (Join-Path $Root 'reports/summary_history.jsonl'))
    if ($rows.Count -gt $frictionWindow) { $rows = @($rows | Select-Object -Last $frictionWindow) }
    foreach ($row in $rows) {
        $probes = $row.probes
        if ($null -eq $probes) { continue }
        foreach ($name in @('intent', 'recall', 'artifact', 'continuation', 'preservation')) {
            if ([string]$probes.$name -ne 'FAIL') { continue }
            if (-not $probeFails.ContainsKey($name)) { $probeFails[$name] = 0 }
            $probeFails[$name] = $probeFails[$name] + 1
        }
    }
    $worst = @($probeFails.Keys | Where-Object { $probeFails[$_] -gt 1 } | Sort-Object)
    if ($worst.Count -gt 0) {
        $named = @($worst | ForEach-Object { $_ + ' ' + $probeFails[$_] + 'x' }) -join ', '
        # AGE: the newest row that actually failed, because a later NOTE re-dated a stale FAIL as fresh.
        $newestWhen = $null
        foreach ($row in $rows) {
            $probes = $row.probes
            if ($null -eq $probes) { continue }
            foreach ($name in $worst) {
                if ([string]$probes.$name -eq 'FAIL') { $newestWhen = $row.when; break }
            }
        }
        # ConvertFrom-Json parses an ISO stamp into a datetime, which prints in the machine's locale -
        # the date is rendered back to `yyyy-MM-dd` so the line reads the same on every host.
        $newest = ''
        if ($null -ne $newestWhen) {
            $when = ''
            if ($newestWhen -is [datetime]) { $when = $newestWhen.ToString('yyyy-MM-dd') }
            elseif ($newestWhen) { $when = ([string]$newestWhen) -replace 'T.*$', '' }
            if ($when) { $newest = ', newest ' + $when }
        }
        $lines += ('probes: ' + $named + ' of ' + $rows.Count + ' summary check(s) failed' + $newest + ' - tighten the keep-list: python Tools/verify_summary.py --stats')
    }
    return $lines
}

# The verification-gated task list (`Tools/task_progress.py` reads/writes `reports/task_progress.json`):
# one line naming how many tasks are proven done and the next one with the command that closes it.
# Empty when the file is absent or holds no task, so a session that never used the tool prints exactly
# what it did before - the line appears only when there is something to carry. This is the "done means
# a passing command" list from Anthropic's harness post, read straight from the file the tool owns, so
# a summary anchored to this line cannot promote a task the run never proved.
function Get-TaskProgress([string]$Root) {
    $path = Join-Path $Root 'reports/task_progress.json'
    if (-not (Test-Path -LiteralPath $path)) { return '' }
    $state = $null
    try { $state = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json } catch { return '' }
    if ($null -eq $state -or $null -eq $state.items) { return '' }
    $items = @($state.items | Where-Object { $null -ne $_.id })
    if ($items.Count -eq 0) { return '' }
    $done = @($items | Where-Object { $_.passes -eq $true }).Count
    if ($done -eq $items.Count) {
        return ('tasks: ' + $done + '/' + $items.Count + ' met - re-run each Check before calling it done')
    }
    $pending = @($items | Where-Object { $_.passes -ne $true })[0]
    $line = 'tasks: ' + $done + '/' + $items.Count + ' met, next: ' + ([string]$pending.description).Trim()
    if ($pending.check) { $line = $line + ' (Check: ' + ([string]$pending.check).Trim() + ')' }
    return $line
}

# The session's one-line goal (`-Intent`), kept beside the snapshot baseline under `reports/`:
# gitignored, tool-owned, rewritten rather than appended. Empty when the session never recorded one,
# so every mode that carries it reads exactly as it did before - the line appears only when there is
# a goal to state.
function Read-SessionIntent([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { return '' }
    $lines = @(Get-Content -LiteralPath $Path -ErrorAction SilentlyContinue)
    if ($lines.Count -eq 0) { return '' }
    return ([string]$lines[0]).Trim()
}

# The declarations `Tools/repo_mcp.py` has already opened this session, from its own trail
# (`reports/session_reads.txt`, one line each, newest last), plus the takeaways `-Finding` recorded
# against them (`reports/session_findings.txt`). A compaction keeps the files the tree *changed* and
# drops the ones the turn *read*, so naming them is what stops the next turn spending its window on
# a file the transcript already covered - and a bare path without what the file answered sends it
# back anyway, which is why a finding supersedes the read it explains rather than sitting beside it.
# Capped, and silent when nothing was read.
function Get-ReadTrail([string]$Root, [int]$Cap = 8) {
    $findings = @(Get-TrailLines (Join-Path $Root 'reports/session_findings.txt'))
    $reads = @(Get-TrailLines (Join-Path $Root 'reports/session_reads.txt'))
    if ($reads.Count -eq 0) { return @($findings | Select-Object -Last $Cap) }
    $kept = @()
    foreach ($line in $reads) {
        $superseded = $false
        foreach ($finding in $findings) {
            $target = ($finding -split ' - ')[0].Trim()
            if ($target.Length -gt 0 -and $line.Contains($target)) { $superseded = $true; break }
        }
        if (-not $superseded) { $kept += $line }
    }
    $trail = @($findings + $kept)
    if ($trail.Count -eq 0) { return @() }
    return @($trail | Select-Object -Last $Cap)
}

# One `reports/` trail as trimmed, non-empty lines in file order, or nothing when it is absent: the
# two lists `Get-ReadTrail` merges share the shape, and an absent file is not an error.
function Get-TrailLines([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { return @() }
    $lines = @(Get-Content -LiteralPath $Path -ErrorAction SilentlyContinue |
        Where-Object { $_.Trim().Length -gt 0 })
    return @($lines | ForEach-Object { $_.Trim() })
}

# The interpreter, in the order Tools/quick_check.ps1 uses: `python` is not on every PATH even where
# `python3` or the Windows `py` launcher is, and a call that resolves to nothing reads as "the
# archiver is missing" rather than "the interpreter was not found".
function Get-Python {
    $python = Get-Command python -ErrorAction SilentlyContinue
    if (-not $python) { $python = Get-Command python3 -ErrorAction SilentlyContinue }
    if (-not $python) { $python = Get-Command py -ErrorAction SilentlyContinue }
    return $python
}

# The pre-compaction transcript, when the client keeps one on disk: `/smol` replaces the
# conversation with a summary, and Cursor's *Dynamic context discovery* is the reason a summary is
# survivable - keep the history as a file the next turn may grep when the summary dropped the one
# fact it needs. Silent when no history exists, so a resumed card says nothing it cannot prove, and
# `-Quiet` gates never pay for the interpreter start this costs.
function Get-TranscriptHint([string]$Root) {
    $tool = Join-Path $PSScriptRoot 'transcript_search.py'
    if (-not (Test-Path -LiteralPath $tool)) { return '' }
    # Silent on a missing interpreter too: a hint that cannot be computed is not a missing history.
    $python = Get-Python
    if (-not $python) { return '' }
    try { $line = (@(& $python.Source $tool '--locate' '--root' $Root 2>$null) -join ' ').Trim() }
    catch { return '' }
    # Only a located transcript earns a line: the tool's own `no transcript:` answer is the absence
    # of evidence, and a card that printed it would read as one more thing the turn must handle.
    if (-not $line.StartsWith('transcript: ')) { return '' }
    return $line.Substring('transcript: '.Length)
}

# The re-read loop a compaction starts: the summary drops the file contents the turn had already
# opened, the turn opens them again, and one batch of whole files refills the window often enough to
# compact again - measured once at 39 minutes and fifteen files opened 45 to 76 times each. The client
# cannot see its own window; `Tools/session_health.py` can see what the conversation asked for, so the
# card names the file and its count instead of leaving the loop to be noticed. Silent on a healthy
# session and on a client that kept no conversation, because a card prints only what it can prove.
function Get-LoopGuard([string]$Root) {
    $tool = Join-Path $PSScriptRoot 'session_health.py'
    if (-not (Test-Path -LiteralPath $tool)) { return @() }
    $python = Get-Python
    if (-not $python) { return @() }
    try { $lines = @(& $python.Source $tool '--root' $Root 2>$null) }
    catch { return @() }
    return @($lines | ForEach-Object { ([string]$_).Trim() } | Where-Object { $_.Length -gt 0 })
}

# The pace a resume card needs at 23:00: hours spent, the appetite left on the current bet, the rest
# the calendar owes - and silence on a healthy day, so a card that shows it is still read.
function Get-SprintGuard([string]$Root) {
    $tool = Join-Path $PSScriptRoot 'sprint_tracker.py'
    if (-not (Test-Path -LiteralPath $tool)) { return @() }
    $python = Get-Python
    if (-not $python) { return @() }
    try { $lines = @(& $python.Source $tool '--live' '--root' $Root 2>$null) }
    catch { return @() }
    return @($lines | ForEach-Object { ([string]$_).Trim() } | Where-Object { $_.Length -gt 0 })
}

# The single "what was in progress" list both modes print: the changed declarations with the
# line range the index gives them, then any file the diff touched without moving one. Shared
# so the note and the compaction anchor can never disagree about the working set.
function Get-WorkingSet($Git, [string]$Root) {
    $entries = @()
    $ranges = Get-SymbolRanges $Root
    $named = @()
    foreach ($symbol in (Get-ChangedSymbols $Git)) {
        $text = [string]$symbol
        if ($text -match '^(?<path>[^:]+):\s*(?:static func|func|signal|class_name|const|var)\s+(?<name>[A-Za-z_]\w*)$') {
            $named += $Matches['path']
            $key = $Matches['name'] + '|' + $Matches['path']
            if ($ranges.ContainsKey($key)) {
                $entries += ($text + ' (lines ' + $ranges[$key] + ')')
                continue
            }
        }
        else {
            $named += ($text -split ': ')[0]
        }
        $entries += $text
    }
    foreach ($file in (Get-ChangedFiles $Git)) {
        if ($named -contains $file) { continue }
        $entries += ($file + ': body-only edits, no declaration moved')
    }
    return @($entries | Select-Object -Unique)
}

# One `##` section of the note, verbatim, without its heading and without the blank
# lines around it: the evidence a compaction has to carry on, not the note it came from.
function Get-HandoffSection([string]$Path, [string]$Name) {
    $collected = @()
    if (-not (Test-Path -LiteralPath $Path)) { return $collected }
    $inSection = $false
    foreach ($line in (Get-Content -LiteralPath $Path)) {
        if ($line -match '^#{1,6}\s+(.*)$') {
            # Prefix match: the handoff template titles a section with its parenthetical
            # (`## Verified (ran and passed)`), and the anchor asks for the bare name.
            $inSection = ($Matches[1].Trim() -like ($Name + '*'))
            continue
        }
        if ($inSection) { $collected += $line }
    }
    while ($collected.Count -gt 0 -and $collected[0].Trim() -eq '') {
        $collected = @($collected | Select-Object -Skip 1)
    }
    while ($collected.Count -gt 0 -and $collected[$collected.Count - 1].Trim() -eq '') {
        $collected = @($collected | Select-Object -SkipLast 1)
    }
    return $collected
}

# The note's skeleton, written only when there is no note at all: an empty section is a question
# the next turn answers, an absent one is forgotten. Shared by the snapshot and the append modes
# so a note seeded by either has the headings the compaction anchor looks for.
function Get-HandoffSeed {
    return @(
        '# Handoff',
        '- Goal: <one sentence: what "done" means>',
        '',
        '## Verified (ran and passed)',
        '- `<exact command>` - <what it proved>',
        '',
        '## In progress',
        '- <file>:<symbol> - <what is half-done, and what is left>',
        '',
        '## Next step',
        '- <the single next concrete action: file plus edit>',
        '',
        '## Dead ends (do not retry)',
        '- <approach tried> - <why it failed>',
        '',
        '## Decisions (made in this session)',
        '- <choice you made> - <why, in one line>',
        '',
        '## Open questions / assumptions',
        '- <what a reviewer must decide, or what you assumed>'
    )
}

# The title a section is created under when the note does not have it yet: the seed's spelling
# (`## Verified (ran and passed)`), so an append cannot leave the note with two names for one
# section - the anchor and every reader look for the seeded title.
function Get-HandoffTitle([string]$Name) {
    foreach ($line in (Get-HandoffSeed)) {
        if ($line -match '^##\s+(.*)$' -and $Matches[1].Trim() -like ($Name + '*')) {
            return $Matches[1].Trim()
        }
    }
    return $Name
}

# Append one bullet to a named handoff section, creating the section (and the note) only when
# it is missing. The bullet follows the section's last real line directly, matching the seed's
# tight list, and a bullet already present is reported instead of duplicated (a retried command
# is not a second proof). Only the target's own unfilled placeholder is dropped - another
# section's `<...>` is still the question the next turn answers - and only the named section is
# rewritten: the derived snapshot block above it is untouched. Returns a State ('added' or
# 'present') with the Title the note uses, so the caller reports the section that actually
# changed rather than one it assumed.
function Add-HandoffEntry([string]$Path, [string]$Section, [string]$Entry) {
    $bullet = '- ' + $Entry.Trim()
    # Placeholders are matched by the exact strings the seed writes, not by a `<...>` shape: a
    # real entry may contain angle brackets or backticks, and dropping it would lose evidence.
    $placeholders = @(Get-HandoffSeed | Where-Object { $_ -match '^- .*<' })
    $lines = @()
    if (Test-Path -LiteralPath $Path) { $lines = @(Get-Content -LiteralPath $Path) }
    else { $lines = @(Get-HandoffSeed) }

    $heading = -1
    $title = Get-HandoffTitle $Section
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -notmatch '^#{1,6}\s+(.*)$') { continue }
        # Short-name prefix: the template titles a section with its parenthetical and a
        # hand-written note may use the bare name; both are one section, and seeding a second
        # spelling of it beside the first is the drift this mode exists to prevent.
        $candidate = $Matches[1].Trim()
        if ($candidate -like ($Section + '*')) {
            $heading = $i
            $title = $candidate
            break
        }
    }

    if ($heading -lt 0) {
        # Nothing is filtered out of the existing note: a `<...>` under some other heading is
        # still the question the next turn has to answer, and only the target's placeholder
        # (which this branch never has) would be stale.
        $trimmed = @($lines)
        while ($trimmed.Count -gt 0 -and $trimmed[$trimmed.Count - 1].Trim() -eq '') {
            $trimmed = @($trimmed | Select-Object -SkipLast 1)
        }
        $trimmed += @('', ('## ' + $title), $bullet)
        Set-Content -LiteralPath $Path -Encoding utf8 -Value $trimmed
        return [pscustomobject]@{ State = 'added'; Title = $title }
    }

    $end = $lines.Count
    for ($i = $heading + 1; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match '^#{1,6}\s') { $end = $i; break }
    }
    # A `$a..$b` range runs backwards when `$b` is below `$a`, so an empty section (a heading
    # immediately followed by the next one) needs the explicit guard rather than a slice.
    $body = @()
    if ($end -gt $heading + 1) { $body = @($lines[($heading + 1)..($end - 1)]) }
    foreach ($line in $body) {
        if ($line.Trim() -eq $bullet) { return [pscustomobject]@{ State = 'present'; Title = $title } }
    }
    $kept = @($body | Where-Object { $placeholders -notcontains $_.Trim() })
    while ($kept.Count -gt 0 -and $kept[$kept.Count - 1].Trim() -eq '') {
        $kept = @($kept | Select-Object -SkipLast 1)
    }
    # A tight list: the bullet follows the last real line (or the heading) directly, the shape
    # the seed writes, so appending does not grow a blank line after a heading or between two
    # entries. `+` concatenates flat, which a nested `@('', @(...))` does not.
    $rebuilt = @($lines | Select-Object -First ($heading + 1)) + $kept + @($bullet)
    if ($end -lt $lines.Count) {
        $rebuilt = @($rebuilt) + @('') + @($lines | Select-Object -Skip $end)
    }
    Set-Content -LiteralPath $Path -Encoding utf8 -Value $rebuilt
    return [pscustomobject]@{ State = 'added'; Title = $title }
}

# Bail out before printing anything if there is no repository: a "branch: HEAD,
# clean tree" report from outside a repo would read as a real, empty session. The caller's
# directory is asked first, so a scratch checkout, a worktree or a subdirectory keeps answering
# about *its* tree. Only when the caller stands outside every repository does the script's own
# checkout answer instead - an MCP server, a detached job or an editor task starts this script
# from wherever its launcher happened to stand, and refusing there reported "not inside a git
# repository" over a tree where every gate runs (the boot card, the line a resumed session trusts
# most). A script copied out of a repository has no such fallback, so a genuinely loose copy still
# refuses.
$branch = & $git.Source 'rev-parse' '--abbrev-ref' 'HEAD' 2>$null
if ($LASTEXITCODE -ne 0) {
    $scriptRepo = Split-Path -Parent $PSScriptRoot
    if ($scriptRepo -and (Test-Path -LiteralPath (Join-Path $scriptRepo '.git'))) {
        Set-Location -LiteralPath $scriptRepo
        $branch = & $git.Source 'rev-parse' '--abbrev-ref' 'HEAD' 2>$null
    }
}
if ($LASTEXITCODE -ne 0) {
    Write-Output 'session_context.ps1: not inside a git repository.'
    exit 1
}

# Both modes read the note from the repository root, not the caller's cwd, so the script
# works the same from any subdirectory (`Tools/`, `Server/`, ...).
$root = & $git.Source 'rev-parse' '--show-toplevel' 2>$null
$handoffPath = Join-Path $root 'HANDOFF.md'
# PLAN.md is the durable, feature-scoped counterpart to the session note: a checkbox list that
# outlives one session, kept at the repository root and read as part of the same checklist.
$planPath = Join-Path $root 'PLAN.md'
# The gate ledger `Tools/preflight.ps1` writes, and the snapshot baseline that lets a second
# compaction in one long session be told only what is new. Both are read by name in three modes.
$gateSummaryPath = Join-Path $root 'reports/last_gate_summary.txt'
$snapshotStatePath = Join-Path $root 'reports/snapshot_state.txt'
# The goal `-Intent` records, beside the baseline and gitignored with it: read by every mode that
# carries it, written only by the one mode that sets it. The findings trail is the same shape - one
# file the read modes merge into their do-not-re-read list, written only by `-Finding`.
$intentPath = Join-Path $root 'reports/session_intent.txt'
$findingsPath = Join-Path $root 'reports/session_findings.txt'
# The one-screen budget `Tools/context_budget.py` holds the note to (`SESSION_CAP`), mirrored here
# because this script is the writer that can act on it, and a test pins the two numbers together.
# `-Snapshot` enforces it; `-TrimHandoff` is the same trim asked for by hand.
$handoffCap = 6000
# The floor the snapshot trims to, below the `-Keep` default: a note already past its cap has spent
# the next summary's window, so the guard is not housekeeping - it is the emergency that fired.
$handoffAutoKeep = 3

# -DeadEnd / -Decision / -Verify / -Finding: one structured line on disk for a fact the turn already
# knows, so the things a compaction destroys first are recorded where they were learned instead of
# at a checkpoint that may never arrive. The modes are mutually exclusive with each other and with
# the read/write modes: two of them in one call would make "which mode ran" ambiguous, and a note
# half-written by two is the kind of drift the note exists to prevent. "Was the switch passed" is
# asked of $PSBoundParameters, not of the value, so `-Verify ""` refuses instead of printing the report.
$verifyGiven = $PSBoundParameters.ContainsKey('Verify')
$deadEndGiven = $PSBoundParameters.ContainsKey('DeadEnd')
$decisionGiven = $PSBoundParameters.ContainsKey('Decision')
$intentGiven = $PSBoundParameters.ContainsKey('Intent')
$findingGiven = $PSBoundParameters.ContainsKey('Finding')
if ($verifyGiven -or $deadEndGiven -or $decisionGiven -or $intentGiven -or $findingGiven) {
    $writers = @(@($verifyGiven, $deadEndGiven, $decisionGiven, $intentGiven, $findingGiven) | Where-Object { $_ }).Count
    if ($Snapshot -or $ForCompaction -or $SmolPrompt -or $Resume -or $Reanchor -or $ResetSession -or $TrimHandoff -or $writers -gt 1) {
        Write-Output 'session_context.ps1: -Intent, -DeadEnd, -Decision, -Verify and -Finding write different state; -Resume/-Reanchor/-Snapshot/-ForCompaction/-SmolPrompt/-ResetSession/-TrimHandoff are separate modes. Run one at a time.'
        exit 1
    }
    # The goal is state, not a bullet: a second -Intent replaces the first, because two goals in one
    # session is exactly the drift the line exists to prevent, and a replaced goal is not a retry.
    if ($intentGiven) {
        # Every line break and run of whitespace folds into one space: the file is one line by
        # contract (`Read-SessionIntent` reads `$lines[0]`), so a multi-line goal would be written
        # whole and read back truncated to its first line.
        $goal = ($Intent -replace '\s+', ' ').Trim()
        if ($goal.Length -eq 0) {
            Write-Output 'session_context.ps1: -Intent needs the one-line goal this session serves.'
            exit 1
        }
        $parent = Split-Path -Parent $intentPath
        if ($parent -and -not (Test-Path -LiteralPath $parent)) {
            New-Item -ItemType Directory -Path $parent -Force | Out-Null
        }
        Set-Content -LiteralPath $intentPath -Encoding utf8 -Value $goal
        if (-not $Quiet) {
            Write-Output ('intent: ' + $goal)
            Write-Output ('  ' + $intentPath)
        }
        exit 0
    }
    # A finding is a line about a file rather than a bullet in the note: it annotates the read trail,
    # which is the list a summary drops. Newest last like `reports/session_reads.txt`, folded to one
    # line, idempotent (a repeated finding moves to the end rather than appearing twice) and capped at
    # twelve, so a session that annotates every read still hands the next turn a screen and not a log.
    if ($findingGiven) {
        $note = ($Finding -replace '\s+', ' ').Trim()
        if ($note.Length -eq 0) {
            Write-Output 'session_context.ps1: -Finding needs "<path> - <what the file answered>".'
            exit 1
        }
        $parent = Split-Path -Parent $findingsPath
        if ($parent -and -not (Test-Path -LiteralPath $parent)) {
            New-Item -ItemType Directory -Path $parent -Force | Out-Null
        }
        $lines = @(@(Get-TrailLines $findingsPath) | Where-Object { $_ -ne $note }) + @($note)
        Set-Content -LiteralPath $findingsPath -Encoding utf8 -Value @($lines | Select-Object -Last 12)
        if (-not $Quiet) {
            Write-Output ('finding: ' + $note)
            Write-Output ('  ' + $findingsPath)
        }
        exit 0
    }
    $target = 'Dead ends'
    $entry = $DeadEnd
    if ($verifyGiven) { $target = 'Verified'; $entry = $Verify }
    elseif ($decisionGiven) { $target = 'Decisions'; $entry = $Decision }
    if ($entry.Trim().Length -eq 0) {
        Write-Output ('session_context.ps1: nothing to append under ' + (Get-HandoffTitle $target) + ' - the entry is empty.')
        exit 1
    }
    $result = Add-HandoffEntry $handoffPath $target $entry
    if (-not $Quiet) {
        if ($result.State -eq 'present') {
            Write-Output ('already recorded under ' + $result.Title + ' - nothing appended')
        }
        else {
            Write-Output ('appended under ' + $result.Title + ': ' + $entry.Trim())
        }
        Write-Output ('  ' + $handoffPath)
    }
    exit 0
}

# The read modes are exclusive for the same reason the write ones are: a call that both prints the
# compaction anchor and refreshes the note is ambiguous about which one the caller wanted, and the
# two outputs are read differently (one is evidence, one is an instruction to send).
$readModes = @(@($Snapshot, $ForCompaction, $SmolPrompt, $Resume, $Reanchor, $ResetSession, $TrimHandoff) | Where-Object { $_ }).Count
if ($readModes -gt 1) {
    Write-Output 'session_context.ps1: -Resume, -Reanchor, -Snapshot, -ForCompaction, -SmolPrompt, -ResetSession and -TrimHandoff are separate modes. Run one at a time.'
    exit 1
}

# The trim that both `-TrimHandoff` and the snapshot's budget guard run: a note past a screen is
# carrying a finished task's lessons into a new one, and every `/smol` then asks a summary to carry
# lines the next turn cannot act on - but deleting them would delete the one place a decision or a
# dead end survives. So the older bullets are archived into `reports/session_lessons.jsonl` first,
# through `Tools/session_lessons.py --archive --note` so the lesson key and the section names are
# computed in exactly one place, and only a clean archive rewrites the note. Only the two sections
# that store holds are trimmed: `## Verified` and `## Open questions` are this task's own evidence,
# and a trim that dropped them would lose what nothing archives.
function Invoke-HandoffTrim {
    param(
        [string]$Path,
        [string]$Root,
        [int]$Keep,
        [switch]$Force
    )

    # The two sections `Tools/session_lessons.py` archives, matched on the short name so a
    # hand-written `## Dead ends` and the seeded `## Dead ends (do not retry)` are one section.
    $trimmable = @('dead ends', 'decisions')

    $lines = @(Get-Content -LiteralPath $Path)
    $blocks = New-Object System.Collections.Generic.List[object]
    $block = @{ Title = ''; Lines = (New-Object System.Collections.Generic.List[string]) }
    $blocks.Add($block)
    $inSnapshot = $false
    foreach ($line in $lines) {
        if ($line -like '*<!-- snapshot:start*') { $inSnapshot = $true }
        if ($inSnapshot) {
            $block.Lines.Add($line)
            if ($line -like '*snapshot:end*') { $inSnapshot = $false }
            continue
        }
        if ($line -match '^##\s+(.+?)\s*$') {
            $block = @{ Title = [string]$Matches[1]; Lines = (New-Object System.Collections.Generic.List[string]) }
            $block.Lines.Add($line)
            $blocks.Add($block)
            continue
        }
        $block.Lines.Add($line)
    }

    $emit = New-Object System.Collections.Generic.List[string]
    $removed = @{}
    $moved = 0
    foreach ($section in $blocks) {
        $title = [string]$section.Title
        $key = $title.ToLower()
        $trim = $false
        foreach ($name in $trimmable) {
            if ($key -eq $name -or $key.StartsWith($name + ' ')) { $trim = $true }
        }
        if (-not $trim) {
            foreach ($line in $section.Lines) { $emit.Add($line) }
            continue
        }
        # A bullet may wrap, so lines are grouped into chunks that start at a bullet: slicing by
        # line would keep the tail of a bullet whose first line was archived.
        $head = @()
        $chunks = @()
        foreach ($line in @($section.Lines | Select-Object -Skip 1)) {
            if ($line -match '^\s*-\s*\S') { $chunks += , @($line) }
            elseif ($chunks.Count -gt 0) { $chunks[$chunks.Count - 1] = @($chunks[$chunks.Count - 1]) + @($line) }
            else { $head += $line }
        }
        if ($chunks.Count -le $Keep) {
            foreach ($line in $section.Lines) { $emit.Add($line) }
            continue
        }
        $cut = $chunks.Count - $Keep
        # An archived chunk is folded back into one line, because the store holds one entry per
        # bullet: archiving the `-` line alone would drop the reason its continuation line carries,
        # and the lesson would rank as an approach with no explanation beside it.
        $gone = New-Object System.Collections.Generic.List[string]
        for ($index = 0; $index -lt $cut; $index++) {
            $chunk = @($chunks[$index])
            $joined = ([string]$chunk[0]).Trim()
            foreach ($line in @($chunk | Select-Object -Skip 1)) {
                $continuation = ([string]$line).Trim()
                if ($continuation) { $joined = $joined + ' ' + $continuation }
            }
            $gone.Add($joined)
        }
        $removed[$title] = $gone
        $moved += $cut
        $emit.Add([string]$section.Lines[0])
        foreach ($line in $head) { $emit.Add($line) }
        for ($index = $cut; $index -lt $chunks.Count; $index++) {
            foreach ($line in $chunks[$index]) { $emit.Add($line) }
        }
    }

    if ($moved -eq 0) {
        return [pscustomobject]@{ Moved = 0; Archived = ''; ArchiveFailed = $false }
    }

    # The archiver owns the lesson key, so the bullets leaving the note are written to a scratch note
    # under `reports/` in the shape it reads, keeping their own headings: a trim that invented its
    # own key would be a second rule for the same fact, and one that flattened the sections would
    # file a dead end under a name `--report` cannot rank.
    $scratch = Join-Path $Root 'reports/handoff_trim.md'
    $archiver = Join-Path $Root 'Tools/session_lessons.py'
    $python = Get-Python
    $archiveFailed = $true
    $archived = 'not archived (Tools/session_lessons.py not found)'
    # No interpreter loses the copy exactly as no archiver does, so it refuses with the real reason
    # instead of reporting a missing tool over a checkout that has one.
    if (-not $python) { $archived = 'not archived (no python interpreter on PATH)' }
    try {
        $parent = Split-Path -Parent $scratch
        if (-not (Test-Path -LiteralPath $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
        $scratchLines = @()
        foreach ($title in @($removed.Keys)) {
            $scratchLines += ('## ' + $title)
            $scratchLines += @($removed[$title])
            $scratchLines += ''
        }
        Set-Content -LiteralPath $scratch -Encoding utf8 -Value $scratchLines
        if ($python -and (Test-Path -LiteralPath $archiver)) {
            $result = @(& $python.Source $archiver '--archive' '--root' $Root '--note' $scratch 2>&1)
            $archiveCode = $LASTEXITCODE
            if ($result.Count -gt 0) { $archived = ([string]$result[$result.Count - 1]).Trim() }
            if ($null -eq $archiveCode -or $archiveCode -eq 0) { $archiveFailed = $false }
            else { $archived = 'not archived (session_lessons.py exited ' + $archiveCode + ')' }
        }
    }
    catch { $archived = 'not archived (' + $_.Exception.Message + ')' }
    finally { Remove-Item -LiteralPath $scratch -Force -ErrorAction SilentlyContinue }

    # The rewrite is the destructive half, so a failed copy stops the trim exactly as it stops
    # `-ResetSession`: `-Force` is the caller saying the copy is known lost.
    if ($archiveFailed -and -not $Force) {
        return [pscustomobject]@{ Moved = $moved; Archived = $archived; ArchiveFailed = $true }
    }

    Set-Content -LiteralPath $Path -Encoding utf8 -Value $emit
    return [pscustomobject]@{ Moved = $moved; Archived = $archived; ArchiveFailed = $false }
}

# -TrimHandoff: the trim asked for by hand, on a note the caller already knows is long. An explicit
# `-Keep` wins; with none, an over-cap note trims to the snapshot guard's floor and one under it
# keeps the proactive 8, so the doctor's "run -TrimHandoff" step can actually reach the cap.
if ($TrimHandoff) {
    if (-not (Test-Path -LiteralPath $handoffPath)) {
        Write-Output ('session_context.ps1: no ' + $handoffPath + ' to trim.')
        exit 1
    }
    # WHY: the snapshot guard trims to $handoffAutoKeep over the cap; a manual 8 cannot reach it.
    if (-not $PSBoundParameters.ContainsKey('Keep')) {
        $Keep = if ((Get-Item -LiteralPath $handoffPath).Length -gt $handoffCap) { $handoffAutoKeep } else { 8 }
    }
    if ($Keep -lt 1) {
        Write-Output 'session_context.ps1: -Keep needs at least one bullet per section.'
        exit 1
    }

    $trim = Invoke-HandoffTrim -Path $handoffPath -Root $root -Keep $Keep -Force:$Force
    if ($trim.ArchiveFailed) {
        Write-Output ('session_context.ps1: ' + $trim.Archived + ' - HANDOFF.md is untouched, because the trim would delete the bullets it missed')
        Write-Output '  Fix Tools/session_lessons.py, or pass -Force to trim anyway.'
        exit 1
    }
    # WHY: a note still past the cap after the trim is stale task evidence no trim may archive.
    $stillOver = (Get-Item -LiteralPath $handoffPath).Length -gt $handoffCap
    $overHint = ''
    if ($stillOver) {
        # WHY: an explicit -Keep above the floor is why a trim can stop short of the cap; say so.
        if ($Keep -gt $handoffAutoKeep) {
            $overHint = '  the note is still over its ' + $handoffCap + ' B cap; -Keep ' + $Keep + ' is above the ' + $handoffAutoKeep + ' floor - re-run with no -Keep (or a lower -Keep) before -ResetSession when this task ends'
        }
        else {
            $overHint = '  the note is still over its ' + $handoffCap + ' B cap; the rest is ## Verified and the hand-written sections no trim archives - -ResetSession when this task ends'
        }
    }
    if ($trim.Moved -eq 0) {
        if (-not $Quiet) {
            Write-Output ('trim: nothing to move - ## Dead ends and ## Decisions already hold at most ' + $Keep + ' bullet(s)')
            if ($overHint) { Write-Output $overHint }
        }
        exit 0
    }
    if (-not $Quiet) {
        Write-Output ('trim: moved ' + $trim.Moved + ' older bullet(s) out of HANDOFF.md, keeping the newest ' + $Keep + ' per section')
        Write-Output ('  lessons ' + $trim.Archived)
        Write-Output ('  ' + $handoffPath)
        if ($overHint) { Write-Output $overHint }
    }
    exit 0
}

# -ResetSession: end one task and start the next from a clean note. The handoff skill says to
# overwrite the file, and that overwrite is exactly what deletes the two sections a retro needs - so
# the archive happens first, because the copy is the only place a dead end survives the rewrite.
# PLAN.md is never touched: a plan wider than one session belongs there, and a mode that can reach it
# would make "start clean" a way to lose a durable task list.
if ($ResetSession) {
    $checklist = Get-Checklist @($handoffPath)
    if ($checklist.Open.Count -gt 0 -and -not $Force) {
        Write-Output ('session_context.ps1: HANDOFF.md still owes ' + $checklist.Open.Count + ' unchecked box(es) - move them to PLAN.md, or pass -Force:')
        foreach ($item in @($checklist.Open | Select-Object -First 3)) { Write-Output ('  - ' + $item) }
        exit 1
    }

    $archiver = Join-Path $root 'Tools/session_lessons.py'
    $python = Get-Python
    $archived = 'not archived (Tools/session_lessons.py not found)'
    # A missing archiver loses the copy exactly as a failing one does, so "not archived" is the
    # default and only a clean exit turns it off. No interpreter is the same lost copy with a
    # different reason, so it names that reason rather than the file it did find.
    if (-not $python) { $archived = 'not archived (no python interpreter on PATH)' }
    $archiveFailed = $true
    if ($python -and (Test-Path -LiteralPath $archiver)) {
        try {
            # `--root` is passed rather than inferred: the archiver resolves the note and the store
            # from the root it is given, and this script already knows which checkout that is.
            $result = @(& $python.Source $archiver '--archive' '--root' $root 2>&1)
            $archiveCode = $LASTEXITCODE
            if ($result.Count -gt 0) { $archived = ([string]$result[$result.Count - 1]).Trim() }
            if ($null -eq $archiveCode -or $archiveCode -eq 0) {
                $archiveFailed = $false
            }
            else {
                $archived = 'not archived (session_lessons.py exited ' + $archiveCode + ')'
            }
        }
        catch {
            $archived = 'not archived (' + $_.Exception.Message + ')'
        }
    }

    # The rewrite below is the destructive half of this mode: it replaces the only copy of the two
    # sections the archive was supposed to copy, so a failed copy stops the reset instead of deleting
    # the evidence. `-Force` is the caller saying the copy is known lost.
    if ($archiveFailed -and -not $Force) {
        Write-Output ('session_context.ps1: ' + $archived + ' - HANDOFF.md is untouched, because the rewrite would delete the lessons it missed')
        Write-Output '  Fix Tools/session_lessons.py, or pass -Force to reset anyway.'
        exit 1
    }

    # The trails describe the task that just ended, so they go with it. The pressure log is in the
    # list because the boot card would otherwise keep warning about a transcript `/smol` already
    # replaced, which is a red line the reader learns to skip. The keep record goes for the same
    # reason: it names the previous task's files and bullets, and a checker reading it after a reset
    # would judge the new summary against work that is finished.
    $trails = @(
        $intentPath,
        $findingsPath,
        (Join-Path $root 'reports/session_reads.txt'),
        (Join-Path $root 'reports/context_pressure.jsonl'),
        (Join-Path $root 'reports/smol_keep.txt'),
        # The anchor a KEPT summary left. It describes the task that just ended, and a new task
        # whose `-SmolPrompt` told it to merge into that summary would carry the finished work's
        # sections into a fresh note - the one way the anchored merge could go wrong.
        (Join-Path $root 'reports/last_summary.md'),
        $snapshotStatePath
    )
    $cleared = 0
    foreach ($trail in $trails) {
        if (-not (Test-Path -LiteralPath $trail)) { continue }
        Remove-Item -LiteralPath $trail -Force -ErrorAction SilentlyContinue
        if (-not (Test-Path -LiteralPath $trail)) { $cleared++ }
    }

    Set-Content -LiteralPath $handoffPath -Encoding utf8 -Value (Get-HandoffSeed)
    if (-not $Quiet) {
        Write-Output ('session reset: ' + $cleared + ' per-task trail(s) cleared, HANDOFF.md rewritten as the seed')
        Write-Output ('  lessons ' + $archived)
        Write-Output ('  ' + $handoffPath)
        Write-Output 'Record the new goal with -Intent, then work from the seeded sections.'
    }
    exit 0
}

# -Resume: the boot card a resumed (or just-compacted) session reads first. It is the full
# ledger's six most load-bearing lines and nothing else - the branch at its commit, the gate
# verdicts with only the failing lines, the next open box with the Check command that closes it,
# the note's own Next step, and the dead ends still on the do-not-retry list - so re-orienting
# costs a screen instead of a sweep of `git status`, the note and the gate log. The full ledger
# is one command away when the card raises a question, and that is the last line it prints.
if ($Resume) {
    $short = & $git.Source 'rev-parse' '--short' 'HEAD' 2>$null
    $place = ([string]$branch).Trim()
    if ($short) { $place = $place + ' @ ' + ([string]$short).Trim() }
    $tree = Format-Tree $git
    Write-Output ('branch: ' + $place + ' (tree: ' + $tree + ')')

    # The goal first when one was recorded: a resumed session that reads six correct facts but not
    # what it is for still works in the wrong direction.
    $intent = Read-SessionIntent $intentPath
    if ($intent) { Write-Output ('intent: ' + $intent) }

    $verdicts = Get-GateVerdicts ($gateSummaryPath)
    if ($verdicts.Count -eq 0) {
        Write-Output 'gates:  none recorded - run `pwsh -File Tools/preflight.ps1 -Summary` before trusting anything'
    }
    else {
        $pass = @($verdicts | Where-Object { $_.Status -eq 'PASS' }).Count
        $fail = @($verdicts | Where-Object { $_.Status -eq 'FAIL' }).Count
        $skip = @($verdicts | Where-Object { $_.Status -eq 'SKIP' }).Count
        $gateLine = 'gates:  ' + $pass + ' PASS, ' + $fail + ' FAIL, ' + $skip + ' SKIP'
        # Only the failures are inlined: a green gate's line is evidence already recorded, and the
        # card's whole value is that it is shorter than the file it summarises.
        foreach ($verdict in @($verdicts | Where-Object { $_.Status -eq 'FAIL' } | Select-Object -First 2)) {
            $gateLine = $gateLine + ' - FAIL ' + $verdict.Name + ' - ' + $verdict.Detail
        }
        Write-Output $gateLine
    }

    $checklist = Get-Checklist @($planPath, $handoffPath)
    if ($checklist.Total -eq 0) {
        Write-Output 'open:   no checklist in PLAN.md or HANDOFF.md'
    }
    elseif ($checklist.Open.Count -eq 0) {
        Write-Output ('open:   ' + $checklist.Done + '/' + $checklist.Total + ' met; re-run each Check before calling it done')
    }
    else {
        Write-Output ('open:   ' + $checklist.Done + '/' + $checklist.Total + ' met; next: ' + $checklist.Open[0])
    }

    # The verification-gated task list, when the session kept one: the count and the next task whose
    # check command is what closes it, printed beside the checklist because neither is the other.
    $taskLine = Get-TaskProgress $root
    if ($taskLine) { Write-Output ('work:   ' + $taskLine) }

    # The note's own next step is the one fact the derived block cannot reconstruct: the file plus
    # the edit. Only a filled bullet counts - the seed's `<...>` placeholder names no edit.
    $next = ''
    foreach ($line in (Get-HandoffSection $handoffPath 'Next step')) {
        if ($line -notmatch '^\s*-\s*(.+)$') { continue }
        $candidate = $Matches[1].Trim()
        if ($candidate.Contains('<')) { continue }
        $next = $candidate
        break
    }
    if ($next) { Write-Output ('next:   ' + $next) }

    $deadEnds = @(Get-HandoffSection $handoffPath 'Dead ends' | Where-Object { $_ -match '^\s*-\s*\S' -and $_ -notmatch '<' })
    if ($deadEnds.Count -gt 0) {
        Write-Output ('avoid:  ' + $deadEnds.Count + ' dead end(s) recorded - see ## Dead ends in HANDOFF.md')
    }

    # The friction that has already repeated: a dead end archived twice is a rule nobody wrote, and a
    # summary probe that keeps failing is a keep-list problem rather than a re-run problem. Silent
    # when nothing repeats, so the card stays six lines on a healthy checkout.
    foreach ($line in @(Get-FrictionLines $root)) { Write-Output $line }

    # The loop a compaction starts is friction of a different kind - it is happening now, in the
    # transcript this card was built from - so it is named before the reader spends another window.
    foreach ($line in @(Get-LoopGuard $root)) { Write-Output $line }
    foreach ($line in @(Get-SprintGuard $root)) { Write-Output $line }

    Write-Output 'full:   pwsh -File Tools/session_context.ps1 (the whole ledger)'
    exit 0
}

# -SmolPrompt: the text to paste into Cline's /smol when it asks what to keep. -ForCompaction
# prints the evidence to read; this prints the instruction to send, with the deterministic facts
# already inlined so the summary cannot restate a FAIL as done or promote an unchecked box. It asks
# for a fixed set of `##` sections rather than a free-form note, because a summary that blends prose
# with evidence is the one that loses a command, a file or a reason it was not asked to name
# (`Tools/verify_summary.py` then probes the four fields that matter). No `===` headings: the block
# is copied verbatim, so a heading that is not part of the requested note would land in the summary.
if ($SmolPrompt) {
    # The artifact list is printed whole up to here: the addendum limit `Tools/verify_summary.py`
    # applies before it says the summary lost too much to patch, so a prompt that stops earlier asks
    # for a summary the checker can only fail.
    $promptTrailCap = 40
    # How many bullets of one section this prompt asks for. A note past a screen carries a finished
    # task's lessons, and a summary told to keep forty of them keeps a fraction: the newest are the
    # ones the next turn could actually retry, so those are handed out and the rest stay in
    # HANDOFF.md - nothing is deleted, it is only not asked of this summary.
    $smolCarryCap = 8
    # The evidence this prompt hands out, in the shape `Tools/verify_summary.py` reads back. That
    # checker probes what the summary was *given*; deriving its demand from the note instead makes
    # it ask for lines no summarizer ever saw, which is a failure the reader cannot repair.
    $keepPath = Join-Path $root 'reports/smol_keep.txt'
    $keepLines = @()
    $short = & $git.Source 'rev-parse' '--short' 'HEAD' 2>$null
    $place = ([string]$branch).Trim()
    if ($short) { $place = $place + ' @ ' + ([string]$short).Trim() }
    $tree = Format-Tree $git

    $verdicts = Get-GateVerdicts ($gateSummaryPath)
    $pass = @($verdicts | Where-Object { $_.Status -eq 'PASS' }).Count
    $fail = @($verdicts | Where-Object { $_.Status -eq 'FAIL' }).Count
    $skip = @($verdicts | Where-Object { $_.Status -eq 'SKIP' }).Count
    $gateLine = 'no sweep recorded - never call this done'
    if ($verdicts.Count -gt 0) { $gateLine = ($pass.ToString() + ' PASS, ' + $fail + ' FAIL, ' + $skip + ' SKIP') }
    foreach ($verdict in @($verdicts | Where-Object { $_.Status -eq 'FAIL' } | Select-Object -First 3)) {
        $gateLine = $gateLine + ' (' + $verdict.Name + ': ' + $verdict.Detail + ')'
    }

    $checklist = Get-Checklist @($planPath, $handoffPath)
    $boxLine = 'none in PLAN.md or HANDOFF.md'
    if ($checklist.Total -gt 0) {
        $boxLine = ($checklist.Done.ToString() + '/' + $checklist.Total + ' met')
        if ($checklist.Open.Count -gt 0) { $boxLine = $boxLine + '; next unchecked: ' + $checklist.Open[0] }
    }

    # One section per fact, in the order a resumed session reads it: what the session is for, then
    # the state it can verify, then the one action, then the four sections a compaction paraphrases
    # away first. Only `State` is filled here - the rest are labelled blanks the summary has to fill,
    # and a blank the checker then probes is caught rather than read as "nothing happened".
    Write-Output 'Summarise this session as a note the next turn resumes from. Answer with exactly these'
    Write-Output 'sections, in this order, and copy a command, a path or a line range verbatim - never'
    Write-Output 'paraphrase one:'
    Write-Output ''
    # A previous KEPT summary is the anchor this one merges into rather than re-derives: told to
    # re-summarise the transcript from scratch, a second compaction paraphrases away exactly what
    # the first one preserved (Factory's anchored iterative summarization). Only said when one
    # exists, so a session's first compaction reads exactly as it did before.
    $anchorPath = Join-Path $root 'reports/last_summary.md'
    if (Test-Path -LiteralPath $anchorPath) {
        Write-Output ('A previous summary is anchored at ' + $anchorPath + ' - merge into it rather')
        Write-Output 'than re-deriving the note: keep the sections it already answers and add only what'
        Write-Output 'this session changed. Never drop a section it holds because the transcript has moved.'
        Write-Output ''
    }
    Write-Output '## Session intent'
    $intent = Read-SessionIntent $intentPath
    if ($intent) {
        # A goal the session recorded replaces the blank: `verify_summary.py` rejects a section left
        # as the labelled placeholder, and a recorded goal is the answer, not a blank.
        Write-Output ('- ' + $intent)
    }
    else {
        Write-Output '- <the goal this session serves> - <what "done" looks like>'
    }
    Write-Output ''
    Write-Output '## State'
    Write-Output ('- Branch / commit: ' + $place + ' (tree: ' + $tree + ')')
    Write-Output ('- Gates: ' + $gateLine)
    $workingSet = Get-WorkingSet $git $root
    if ($workingSet.Count -gt 0) {
        $listed = @($workingSet | Select-Object -First 6) -join '; '
        $more = ''
        if ($workingSet.Count -gt 6) { $more = '; ... ' + ($workingSet.Count - 6) + ' more in `git diff`' }
        Write-Output ('- In progress (the declarations the diff touches): ' + $listed + $more)
    }
    else { Write-Output '- In progress: no .gd file changed against HEAD' }
    $trail = Get-ArtifactTrail $git
    $trailTotal = $trail.Created.Count + $trail.Modified.Count + $trail.Deleted.Count
    if ($trailTotal -gt 0) {
        # Every path, not a truncated head. `Tools/verify_summary.py`'s artifact probe asks whether
        # the summary named *each* file the tree touched, so a prompt that showed only the first five
        # is a summary that fails the probe for a file it was never given - which is the miss
        # `--stats` reports most often here. The cap matches that checker's addendum limit, past which
        # it says the summary lost too much to patch and one paste cannot converge.
        $all = @(@($trail.Created) + @($trail.Modified) + @($trail.Deleted))
        $handed = @($all | Select-Object -First $promptTrailCap)
        foreach ($path in $handed) { $keepLines += ('path' + "`t" + $path) }
        $listed = $handed -join ', '
        if ($all.Count -gt $promptTrailCap) {
            $listed = $listed + ', +' + ($all.Count - $promptTrailCap) + ' more in `git status`'
        }
        Write-Output ('- Files touched (created/modified/deleted): ' + $trail.Created.Count + '/' + $trail.Modified.Count + '/' + $trail.Deleted.Count + ': ' + $listed)
    }
    Write-Output ('- Checklist: ' + $boxLine)
    # The gated task list, when the session kept one: a task reaches `passes` only by running its
    # check to exit 0, so the summary carries the proof rather than a box someone crossed.
    $taskLine = Get-TaskProgress $root
    if ($taskLine) { Write-Output ('- ' + $taskLine) }

    # The one line a second compaction needs and a first one does not: what moved since the note
    # was last refreshed, so the summary is anchored to the delta instead of re-narrating settled
    # work. Absent on a first snapshot, which keeps the prompt exactly as long as it was.
    $deltaLines = @(Format-SnapshotDelta (Get-SnapshotDelta $git $snapshotStatePath $gateSummaryPath))
    if ($deltaLines.Count -gt 0) {
        Write-Output ('- Since the last snapshot: ' + ($deltaLines -join '; '))
    }

    # A section that already carries evidence is handed back for the summary to *carry*, not to
    # re-derive: asked to reconstruct a decision from the transcript, a summary paraphrases it (the
    # preservation probe in `Tools/verify_summary.py` is named for exactly this loss), while asked to
    # copy a bullet and append only what today added, it keeps the wording. The count line stays
    # because it is the one place that says how much evidence the note already holds, and an unfilled
    # `<...>` placeholder is not a bullet, so a note nobody has filled yet prints no line.
    $carry = @{}
    $recorded = @()
    $carriedLines = 0
    foreach ($name in @('Verified', 'Decisions', 'Next step', 'Dead ends', 'Open questions')) {
        $body = @(Get-HandoffSection $handoffPath $name |
            Where-Object { $_.Trim().Length -gt 0 -and $_.Trim() -notmatch '^-\s*<' })
        if ($body.Count -eq 0) { continue }
        # The newest bullets are the ones this task can still retry; an older one stays on disk and
        # is already ranked by `Tools/session_lessons.py`, so asking a summary that cannot hold it
        # buys a dropped bullet and a REDO instead of any preservation. The cap counts bullets and
        # the cut lands on one: a bullet may wrap onto continuation lines, so slicing by line would
        # hand back the tail of a bullet whose first line was cut away, and the count line would
        # report a number the reader cannot square with the section it describes.
        $starts = @()
        for ($index = 0; $index -lt $body.Count; $index++) {
            if ($body[$index] -match '^\s*-\s*\S') { $starts += $index }
        }
        $note = ''
        if ($starts.Count -gt $smolCarryCap) {
            $older = $starts.Count - $smolCarryCap
            $body = @($body[$starts[$older]..($body.Count - 1)])
            $note = '; newest ' + $smolCarryCap + ' of ' + $starts.Count + ', ' + $older + ' older left in HANDOFF.md'
        }
        $carry[$name] = $body
        $carriedLines += $body.Count
        $count = @($body | Where-Object { $_ -match '^\s*-\s*\S' }).Count
        if ($count -gt 0) { $recorded += ($name + ' (' + $count + ')' + $note) }
        if ($name -eq 'Decisions' -or $name -eq 'Dead ends') {
            foreach ($line in $body) {
                if ($line -match '^\s*-\s*\S') { $keepLines += ('bullet' + "`t" + $name + "`t" + $line.Trim()) }
            }
        }
    }
    if ($recorded.Count -gt 0) {
        Write-Output ('- Already recorded (carry these verbatim): ' + ($recorded -join ', '))
    }
    # A note that has outgrown a screen is carrying a finished task's lessons into a new one, and a
    # summary asked to keep all of it spends the window the compaction just freed. Only said when it
    # is true, so a small note prints exactly what it did before.
    if ($carriedLines -gt 25) {
        Write-Output ('- Note size: ' + $carriedLines + ' carried line(s) - if this task is finished, `pwsh -File Tools/session_context.ps1 -ResetSession` archives them and starts clean')
    }

    # What this session has already opened, from the server's own trail: a compaction keeps the files
    # the tree changed and drops the ones the turn read, so naming them is what stops the next turn
    # re-reading a file the transcript already covered.
    $reads = @(Get-ReadTrail $root)
    if ($reads.Count -gt 0) {
        Write-Output ('- Already opened (do not re-read): ' + ($reads -join '; '))
    }

    # The evidence a summary paraphrases away is still recoverable when the client kept the history:
    # naming it is what turns "the summary lost it" into one grep instead of a re-exploration.
    $transcript = Get-TranscriptHint $root
    if ($transcript) {
        Write-Output ('- Pre-compaction transcript (grep it, never re-read it whole): ' + $transcript)
    }

    # The skeleton itself: a heading plus the note's own lines when it has them, the labelled blank
    # when it does not. A blank the checker then probes is caught instead of read as "nothing
    # happened", and a carried section is the evidence the summary would otherwise rewrite.
    $skeleton = @(
        @('Next step', '- <file>: <the one edit that comes next>'),
        @('Verified', '- <the exact command that passed> - <what it proved>'),
        @('Dead ends (do not retry)', '- <approach that failed> - <why it failed>'),
        @('Decisions', '- <choice you made> - <why, in one line>'),
        @('Open questions', '- <what a reviewer must decide, or what you assumed>')
    )
    # The skeleton titles a section the way the prompt reads; the note answers to its short name.
    $shortName = @{ 'Dead ends (do not retry)' = 'Dead ends' }
    foreach ($section in $skeleton) {
        $title = [string]$section[0]
        $key = $title
        if ($shortName.ContainsKey($title)) { $key = $shortName[$title] }
        Write-Output ''
        Write-Output ('## ' + $title)
        if ($carry.ContainsKey($key)) {
            foreach ($line in $carry[$key]) { Write-Output $line }
        }
        else {
            Write-Output $section[1]
        }
    }
    Write-Output ''
    Write-Output 'Fill every section from this session; drop gate logs, tool output, files opened and'
    Write-Output 'never touched, the narration. Never mark anything done without a passing command behind it.'
    Write-Output 'Never promote an unchecked `- [ ]` line to met.'
    # Written last, so the record describes the block that was actually printed. Best-effort: a
    # read-only checkout must not fail the prompt, and an absent record only sends the checker back
    # to its own fallback (the note and `git status`).
    try {
        $keepParent = Split-Path -Parent $keepPath
        if (-not (Test-Path -LiteralPath $keepParent)) { New-Item -ItemType Directory -Path $keepParent -Force | Out-Null }
        Set-Content -LiteralPath $keepPath -Encoding utf8 -Value @(
            '# Tools/session_context.ps1 -SmolPrompt - the evidence this prompt handed out',
            $keepLines
        )
    }
    catch { }
    exit 0
}

# -Reanchor: the continuation card pasted right after `/smol` replaced the transcript. `-SmolPrompt`
# is what the summary is *asked* to keep; this is what the turn resuming from it *acts on*, and the
# difference is the read trail - a summary keeps the files the tree changed and drops the ones the turn
# read, so those names only exist here. It is not `-Resume`, whose six lines are a fresh turn's first
# screen: this card is pasted into a conversation that has already read the note, so it says what to
# open next and what not to open again.
if ($Reanchor) {
    $short = & $git.Source 'rev-parse' '--short' 'HEAD' 2>$null
    $place = ([string]$branch).Trim()
    if ($short) { $place = $place + ' @ ' + ([string]$short).Trim() }
    Write-Output 'anchor: the transcript above is a summary - resume from the lines below, not from it'

    $intent = Read-SessionIntent $intentPath
    if ($intent) { Write-Output ('intent: ' + $intent) }
    Write-Output ('state:  ' + $place + ' (tree: ' + (Format-Tree $git) + ')')

    $verdicts = Get-GateVerdicts ($gateSummaryPath)
    if ($verdicts.Count -eq 0) {
        Write-Output 'gates:  none recorded - run `pwsh -File Tools/preflight.ps1 -Summary` before trusting a green claim'
    }
    else {
        $pass = @($verdicts | Where-Object { $_.Status -eq 'PASS' }).Count
        $fail = @($verdicts | Where-Object { $_.Status -eq 'FAIL' }).Count
        $skip = @($verdicts | Where-Object { $_.Status -eq 'SKIP' }).Count
        $gateLine = 'gates:  ' + $pass + ' PASS, ' + $fail + ' FAIL, ' + $skip + ' SKIP'
        foreach ($verdict in @($verdicts | Where-Object { $_.Status -eq 'FAIL' } | Select-Object -First 2)) {
            $gateLine = $gateLine + ' - FAIL ' + $verdict.Name + ' - ' + $verdict.Detail
        }
        Write-Output $gateLine
    }

    $checklist = Get-Checklist @($planPath, $handoffPath)
    if ($checklist.Total -eq 0) {
        Write-Output 'open:   no checklist in PLAN.md or HANDOFF.md'
    }
    elseif ($checklist.Open.Count -eq 0) {
        Write-Output ('open:   ' + $checklist.Done + '/' + $checklist.Total + ' met; re-run each Check before calling it done')
    }
    else {
        Write-Output ('open:   ' + $checklist.Done + '/' + $checklist.Total + ' met; next: ' + $checklist.Open[0])
    }

    $taskLine = Get-TaskProgress $root
    if ($taskLine) { Write-Output ('work:   ' + $taskLine) }

    $next = ''
    foreach ($line in (Get-HandoffSection $handoffPath 'Next step')) {
        if ($line -notmatch '^\s*-\s*(.+)$') { continue }
        $candidate = $Matches[1].Trim()
        if ($candidate.Contains('<')) { continue }
        $next = $candidate
        break
    }
    if ($next) { Write-Output ('next:   ' + $next) }

    $deadEnds = @(Get-HandoffSection $handoffPath 'Dead ends' | Where-Object { $_ -match '^\s*-\s*\S' -and $_ -notmatch '<' })
    if ($deadEnds.Count -gt 0) {
        Write-Output ('avoid:  ' + $deadEnds.Count + ' dead end(s) recorded - see ## Dead ends in HANDOFF.md')
    }

    # The loop, named on the card pasted right after a compaction - the one moment it is both visible
    # and cheap to refuse, because the files it names are the ones the summary just dropped.
    foreach ($line in @(Get-LoopGuard $root)) { Write-Output $line }
    foreach ($line in @(Get-SprintGuard $root)) { Write-Output $line }

    $reads = @(Get-ReadTrail $root)
    if ($reads.Count -gt 0) { Write-Output ('opened: do not re-read - ' + ($reads -join '; ')) }

    # The one line a summary cannot carry and a grep can recover: where the pre-compaction
    # transcript lives, so a fact the summary dropped costs one search instead of a re-exploration.
    $transcript = Get-TranscriptHint $root
    if ($transcript) {
        Write-Output ('history: the transcript this summary replaced - `python Tools/transcript_search.py <pattern>` over ' + $transcript)
    }

    Write-Output 'rule:   continue from `next:` above, and treat a box, a gate or a command as unmet'
    Write-Output 'rule:   until its Check prints PASS in this transcript.'

    # This card is pasted *after* `/smol` replaced the transcript, so the reading before it belongs to
    # a window nobody can see any more - and a pressure card that kept counting it would warn about a
    # conversation that no longer exists. The boundary row is written by `Tools/repo_mcp.py`, which
    # owns that trail's shape; best-effort, because re-orienting must never fail on a missing
    # interpreter.
    $marker = Join-Path $root 'Tools/repo_mcp.py'
    $python = Get-Python
    if ($python -and (Test-Path -LiteralPath $marker)) {
        try {
            $null = & $python.Source $marker '--mark-compaction' '--root' $root 2>$null
        }
        catch { }
    }
    exit 0
}

# -Snapshot: the same evidence -ForCompaction prints, written into the note instead so it
# survives a compaction that arrives unannounced. The block between the markers is the whole
# of what this mode owns; a hand-written line is never touched, and the markers are stripped
# before re-inserting so a copied block cannot be counted twice.
if ($Snapshot) {
    $block = @()
    $block += '<!-- snapshot:start - written by Tools/session_context.ps1 -Snapshot; this block is rewritten, never hand-edited -->'

    $short = & $git.Source 'rev-parse' '--short' 'HEAD' 2>$null
    $place = ([string]$branch).Trim()
    if ($short) { $place = $place + ' @ ' + ([string]$short).Trim() }
    $block += ('- Branch / commit: ' + $place)
    # The goal the session recorded, carried into the note so a compaction that reads the note rather
    # than the prompt still sees what the work is for.
    $intent = Read-SessionIntent $intentPath
    if ($intent) { $block += ('- Intent: ' + $intent) }

    $block += ('- Tree: ' + (Format-Tree $git))

    $verdicts = Get-GateVerdicts ($gateSummaryPath)
    if ($verdicts.Count -eq 0) {
        $block += '- Gates: no sweep recorded - `pwsh -File Tools/preflight.ps1 -Summary`'
    }
    else {
        $pass = @($verdicts | Where-Object { $_.Status -eq 'PASS' }).Count
        $fail = @($verdicts | Where-Object { $_.Status -eq 'FAIL' }).Count
        $skip = @($verdicts | Where-Object { $_.Status -eq 'SKIP' }).Count
        $block += ('- Gates: ' + $pass + ' PASS, ' + $fail + ' FAIL, ' + $skip + ' SKIP')
        foreach ($verdict in @($verdicts | Where-Object { $_.Status -ne 'PASS' })) {
            $block += ('  - ' + $verdict.Status + ' ' + $verdict.Name + ' - ' + $verdict.Detail)
        }
    }

    $workingSet = Get-WorkingSet $git $root
    if ($workingSet.Count -gt 0) {
        $block += ('- Working set (what the diff touches: ' + $workingSet.Count + '):')
        foreach ($entry in @($workingSet | Select-Object -First 6)) { $block += ('  - ' + $entry) }
        if ($workingSet.Count -gt 6) { $block += ('  - ... ' + ($workingSet.Count - 6) + ' more in `git diff`') }
    }
    else { $block += '- Working set: no .gd file changed against HEAD' }

    # Every other file the tree touched, which the working set cannot see: it parses `.gd` only, and
    # a session that edited a JSON balance entry and a shader has work in progress with no symbol to
    # name. Same helper as the anchor and the paste block, so the three cannot disagree.
    $artifactLines = Format-ArtifactTrail (Get-ArtifactTrail $git)
    if ($artifactLines.Count -gt 0) {
        $block += '- Artifacts (created / modified / deleted, generated output excluded):'
        $block += $artifactLines
    }

    $checklist = Get-Checklist @($planPath, $handoffPath)
    if ($checklist.Open.Count -gt 0) {
        # Deliberately not `- [ ]`: the checklist parser counts those lines, so a snapshot
        # that copied them would turn one open task into two.
        $block += ('- Open items (' + $checklist.Done + '/' + $checklist.Total + ' met):')
        foreach ($item in @($checklist.Open | Select-Object -First 5)) { $block += ('  - open: ' + $item) }
        if ($checklist.Open.Count -gt 5) {
            $block += ('  - open: ... ' + ($checklist.Open.Count - 5) + ' more in the checklist below')
        }
    }
    elseif ($checklist.Total -gt 0) {
        $block += ('- Open items: none - ' + $checklist.Done + '/' + $checklist.Total + ' met, re-run each Check command')
    }
    else { $block += '- Open items: no checklist in this note yet' }

    # The verification-gated task list, carried into the note so a summarised session keeps the
    # count and the next task whose command closes it. Absent (no line) when no tasks are recorded,
    # which is what keeps a snapshot of an unused tool byte-identical to one from before it existed.
    $taskLine = Get-TaskProgress $root
    if ($taskLine) { $block += ('- ' + $taskLine) }

    $block += '<!-- snapshot:end -->'

    # The shape `.agents/skills/handoff.md` prescribes, seeded only when there is no note.
    $seed = Get-HandoffSeed
    $existing = $seed
    if (Test-Path -LiteralPath $handoffPath) { $existing = @(Get-Content -LiteralPath $handoffPath) }

    $kept = @()
    $inBlock = $false
    foreach ($line in $existing) {
        if ($line -like '*<!-- snapshot:start*') { $inBlock = $true; continue }
        if ($line -like '*<!-- snapshot:end*') { $inBlock = $false; continue }
        if (-not $inBlock) { $kept += $line }
    }
    while ($kept.Count -gt 0 -and $kept[0].Trim() -eq '') {
        $kept = @($kept | Select-Object -Skip 1)
    }

    # Under the title when there is one, so the note still reads like a note.
    $content = @()
    if ($kept.Count -gt 0 -and $kept[0] -match '^#\s') {
        $tail = @($kept | Select-Object -Skip 1)
        # The previous block was lifted out from between two blank lines, so the tail still
        # starts with them: keeping those would add a blank pair on every run, and a note that
        # grows a little each checkpoint is a note whose diff stops meaning anything.
        while ($tail.Count -gt 0 -and $tail[0].Trim() -eq '') {
            $tail = @($tail | Select-Object -Skip 1)
        }
        $content += $kept[0]
        $content += ''
        $content += $block
        $content += ''
        if ($tail.Count -gt 0) { $content += $tail }
    }
    else {
        $content = @($block) + @('') + @($kept)
    }
    Set-Content -LiteralPath $handoffPath -Encoding utf8 -Value $content

    # The note is the one document every compaction carries, so a note past the cap spends the next
    # summary's window on a finished task's lessons - and a checkpoint is refreshed by commands nobody
    # aimed at it, so the trim has to be the consequence of the write rather than a ritual to
    # remember. The archive is a precondition (`Invoke-HandoffTrim` refuses on a failed copy), and this
    # whole guard is best-effort: it runs inside every gate runner, so it can never turn a gate red.
    $archivedNow = 0
    try {
        $noteBytes = (Get-Item -LiteralPath $handoffPath).Length
        if ($noteBytes -gt $handoffCap) {
            $budgetTrim = Invoke-HandoffTrim -Path $handoffPath -Root $root -Keep $handoffAutoKeep
            if (-not $budgetTrim.ArchiveFailed) { $archivedNow = $budgetTrim.Moved }
        }
    }
    catch { $archivedNow = 0 }

    # The baseline the next `-SmolPrompt`/`-ForCompaction` diff against. Best-effort on purpose:
    # this runs inside every gate runner, and a note that could not be anchored must never turn a
    # green gate red.
    try {
        $baselineCommit = ([string](& $git.Source 'rev-parse' '--short' 'HEAD' 2>$null)).Trim()
        $baselineTree = @(Get-TreeFingerprint $git)
        $baselineGates = @(Get-GateVerdicts $gateSummaryPath | ForEach-Object { $_.Status + ' ' + $_.Name })
        Save-SnapshotState $snapshotStatePath $baselineCommit $baselineTree $baselineGates
    }
    catch {
        if (-not $Quiet) { Write-Output ('snapshot: baseline not written (' + $_.Exception.Message + ')') }
    }

    if (-not $Quiet) {
        Write-Output ('snapshot: HANDOFF.md refreshed - ' + $block.Count + ' derived line(s), ' + $kept.Count + ' hand-written line(s) kept')
        if ($archivedNow -gt 0) {
            Write-Output ('  and ' + $archivedNow + ' older bullet(s) moved to the lessons store, because the note was over its ' + $handoffCap + ' B cap')
        }
        Write-Output ('  ' + $handoffPath)
        Write-Output 'Only the block between the snapshot markers was rewritten; fill the sections below it.'
    }
    exit 0
}

# -ForCompaction: the ledger as a summary anchor. One screen, evidence only, so the
# summary that replaces a long transcript cannot invent a verdict the sweep never gave.
if ($ForCompaction) {
    $short = & $git.Source 'rev-parse' '--short' 'HEAD' 2>$null
    $place = ([string]$branch).Trim()
    if ($short) { $place = $place + ' @ ' + ([string]$short).Trim() }
    $status = & $git.Source 'status' '--short'
    $tree = '(clean)'
    if ($status) { $tree = (Format-Tree $git) + ' (see the full ledger)' }

    $verdicts = Get-GateVerdicts ($gateSummaryPath)
    $pass = @($verdicts | Where-Object { $_.Status -eq 'PASS' }).Count
    $fail = @($verdicts | Where-Object { $_.Status -eq 'FAIL' }).Count
    $skip = @($verdicts | Where-Object { $_.Status -eq 'SKIP' }).Count

    Write-Output ('branch: ' + $place)
    Write-Output ('tree:   ' + $tree)
    # The goal, when the session recorded one: the field a compaction drops first and the one a note
    # full of correct paths cannot reconstruct.
    $intent = Read-SessionIntent $intentPath
    if ($intent) { Write-Output ('intent: ' + $intent) }
    if ($verdicts.Count -eq 0) {
        Write-Output 'gates:  no sweep recorded - run `pwsh -File Tools/preflight.ps1 -Summary`'
        Write-Output '        before the summary calls anything done'
    }
    else {
        Write-Output ('gates:  ' + $pass + ' PASS, ' + $fail + ' FAIL, ' + $skip + ' SKIP')
        foreach ($verdict in @($verdicts | Where-Object { $_.Status -ne 'PASS' })) {
            Write-Output ('        ' + $verdict.Status + ' ' + $verdict.Name + ' - ' + $verdict.Detail)
        }
    }

    $checklist = Get-Checklist @($planPath, $handoffPath)
    if ($checklist.Total -eq 0) {
        Write-Output 'checklist: none in PLAN.md or HANDOFF.md'
    }
    elseif ($checklist.Open.Count -eq 0) {
        Write-Output ('checklist: ' + $checklist.Done + '/' + $checklist.Total + ' met - re-run each Check command before calling it done')
    }
    else {
        Write-Output ('checklist: ' + $checklist.Done + '/' + $checklist.Total + ' met, next unchecked: ' + $checklist.Open[0])
    }

    # The gated task list whose `passes` only a green check can set, so a summary that keeps this
    # line keeps the proof with it and cannot restate an unverified task as done.
    $taskLine = Get-TaskProgress $root
    if ($taskLine) { Write-Output $taskLine }

    # Work the note cannot describe because it was never written: what the tree has touched,
    # with the line range the symbol index gives each changed declaration, so the resumed
    # session reads those lines instead of re-opening whole files. Capped so the anchor still
    # fits a screen - the full diff is one command away.
    $workingSet = Get-WorkingSet $git $root
    if ($workingSet.Count -gt 0) {
        Write-Section 'In progress (derived from the diff)'
        foreach ($entry in @($workingSet | Select-Object -First 6)) { Write-Output ('- ' + $entry) }
        if ($workingSet.Count -gt 6) {
            Write-Output ('- ... ' + ($workingSet.Count - 6) + ' more in `git diff`; do not summarise past this line')
        }
    }

    # The files the symbol diff cannot name - a JSON balance edit, a shader, a scene - because a
    # summary that keeps only the `.gd` work loses the half of the change the next turn has to
    # finish. TrimStart drops the sub-list indent the snapshot block wants and the anchor does not.
    $artifactLines = Format-ArtifactTrail (Get-ArtifactTrail $git)
    if ($artifactLines.Count -gt 0) {
        Write-Section 'Artifacts touched (created / modified / deleted)'
        foreach ($line in $artifactLines) { Write-Output $line.TrimStart() }
    }

    # What this session already opened, from the server's own trail: the other half of the artifact
    # trail, because a compaction keeps the files that changed and drops the ones that were read.
    $reads = @(Get-ReadTrail $root)
    if ($reads.Count -gt 0) {
        Write-Section 'Already opened (do not re-read)'
        foreach ($entry in $reads) { Write-Output ('- ' + $entry) }
    }

    # A second (or third) compaction in one long session: what moved since the note was last
    # refreshed. Anchoring the new summary to this delta is what stops it from re-summarising the
    # settled work the previous summary already carries.
    $deltaLines = @(Format-SnapshotDelta (Get-SnapshotDelta $git $snapshotStatePath $gateSummaryPath))
    if ($deltaLines.Count -gt 0) {
        Write-Section 'Since the last snapshot (the delta this summary adds)'
        foreach ($line in $deltaLines) { Write-Output ('- ' + $line) }
    }

    # The six sections a compaction destroys first. They are carried verbatim: a
    # paraphrase of "the command that failed" is a different command.
    $keepNames = @('Verified', 'Decisions', 'In progress', 'Next step', 'Dead ends', 'Open questions')
    $found = 0
    foreach ($name in $keepNames) {
        $section = Get-HandoffSection $handoffPath $name
        if ($section.Count -eq 0) { continue }
        $found++
        Write-Section ('Keep: ' + $name)
        foreach ($line in $section) { Write-Output $line }
    }
    if ($found -eq 0) {
        Write-Section 'Keep: nothing yet'
        Write-Output 'No handoff sections to carry. Write HANDOFF.md first (the `handoff` skill),'
        Write-Output 'so the summary stands on evidence instead of the transcript it replaces.'
    }
    Write-Section 'Drop'
    Write-Output 'Everything else: gate logs, tool output, files opened and never touched, the narration.'
    exit 0
}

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
if (Test-Path -LiteralPath $gateSummaryPath) {
    Get-Content -LiteralPath $gateSummaryPath -TotalCount 40
}
else {
    Write-Output 'No gate run recorded yet. Run `pwsh -File Tools/preflight.ps1 -Summary` and'
    Write-Output 'the verdicts appear here, so the next session reads them instead of re-running.'
}

Write-Section 'Task progress (checklist in PLAN.md / HANDOFF.md)'
# The feature checklist (`.agents/templates/feature_checklist.md`) is the one part of the note a
# summary must never promote: a `- [ ]` line is work the next turn still owes. Printing the open
# count and the first open item ahead of the note itself lets a resumed session start at the next
# unchecked line, and lets a compaction see that "done" is measured one criterion at a time.
# A durable `PLAN.md` at the repository root and the session's `HANDOFF.md` are read as one list.
$checklist = Get-Checklist @($planPath, $handoffPath)
if ($checklist.Total -gt 0) {
    Write-Output ('{0}/{1} criteria met, {2} open.' -f $checklist.Done, $checklist.Total, $checklist.Open.Count)
    if ($checklist.Open.Count -gt 0) {
        Write-Output ('Next unchecked: ' + $checklist.Open[0])
    }
    else {
        Write-Output 'Every criterion is checked; re-run each Check command before calling it done.'
    }
}
elseif (Test-Path -LiteralPath $handoffPath) {
    Write-Output 'No checklist in PLAN.md or HANDOFF.md. A multi-session feature adds the block from'
    Write-Output '.agents/templates/feature_checklist.md so "done" is one line at a time.'
}
else {
    Write-Output 'No handoff or PLAN.md yet, so no checklist. See the handoff skill before a long session.'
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