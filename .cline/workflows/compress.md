---
description: Compress a long session into a summary anchored to git and gate state instead of a guessed one.
---

# Compress

Use this when the conversation is long enough that Cline is about to auto-compact, or when a
debugging loop has left more thread than the question needs. It is the anchor followed by
`/smol`: the evidence is gathered from the repository first, and `-SmolPrompt` turns it into the
instruction to paste, so the summary that replaces the transcript has something true to stand
on.

This is deliberately *not* named `/compact`: Cline already binds `/compact` to its built-in
`/smol`, and that built-in would skip the checkpoint step this workflow exists for.

The failure this prevents: an auto-summary keeps the narrative and drops the evidence — the
exact failing command, the `file:line` a half-finished edit sits at, and every dead end with
the reason it failed. Those are the three things the next turn cannot re-derive.

## Single session, no handoff

Nothing here needs a second session: when the work ends with this transcript, skip `HANDOFF.md`
and let the derived anchor carry it. Before you compress, close the loop so the summary's
**Verified** section names a real verdict instead of a memory — `repo_verify_edits` (with
`run_tests: true`) through the `repo` MCP server, or, by hand, `pwsh -File Tools/quick_check.ps1
-Changed` then `pwsh -File Tools/run_test.ps1 -Changed -Digest`. `-SmolPrompt` then inlines the
branch, the gate counts and the working set, so that one paste is the whole anchor.

If the session recorded its goal (`pwsh -File Tools/session_context.ps1 -Intent "<goal> - <what
done looks like>"`, or `repo_session` mode `intent`), `-SmolPrompt` fills `## Session intent` with
it instead of handing out a blank: intent is the field Factory's compression benchmark finds lost
first, and the one a note full of correct paths cannot recover. `-SmolPrompt`/`-ForCompaction` also
list what the session has already opened (`reports/session_reads.txt`, written by the `repo` server)
as **do not re-read**, so the next turn does not spend its window on a file the transcript covered.

## A second compaction merges, it does not re-derive

`python Tools/verify_summary.py` writes every KEPT summary to `reports/last_summary.md`, and when that file
exists `-SmolPrompt` says so and asks for a **merge**: keep the sections the previous summary
already answers and add only what this session changed. That is Factory's anchored iterative
summarization, and the failure it prevents is the second `/smol` of a session paraphrasing away the
decisions and dead ends the first one had already preserved - a fresh summary over a moving
transcript keeps the newest half and silently drops the rest. A REDO never writes the anchor, so a
summary that lost evidence is never the base the next merge builds on, and `-ResetSession` clears
it with the rest of the per-task trails so a new task cannot inherit the old note's sections.

## A note past its budget

`-Snapshot` enforces the budget itself: a `HANDOFF.md` past 6,000 B - the `SESSION_CAP` in
`Tools/context_budget.py`, pinned to the script's own `$handoffCap` by a case in
`Tools/session_context_test.py` - is trimmed to the newest 3 bullets per section as part of the
write, because a checkpoint is refreshed by commands nobody aimed at it and an automatic compaction
fires without asking. It is best-effort there: a trim that could not archive leaves the long note
alone rather than failing the gate that refreshed it.

By hand, `pwsh -File Tools/session_context.ps1 -TrimHandoff` keeps the newest 8 bullets of
`## Dead ends` and `## Decisions` - the snapshot guard's 3 instead when the note is already past
its cap - and archives the older ones into `reports/session_lessons.jsonl` through
`Tools/session_lessons.py --archive --note`, so the lesson key is still computed in one place,
before rewriting the note. It never touches `## Verified` or `## Open questions`: nothing
archives those, so a trim that dropped them would lose this task's own evidence (`-ResetSession` is
the mode that retires a finished task wholesale). A failed archive stops the trim, the same way it
stops a reset, and a note still past its cap after a successful trim says so and names
`-ResetSession`: the trimmable sections are already at their floor, so the rest is stale task
evidence.

## Steps

1. **Snapshot, then read the anchor.** `pwsh -File Tools/session_context.ps1 -Snapshot` writes
   the derived block into `HANDOFF.md` first, so the note is current even when the compaction
   arrives before step 2 is finished. (Going straight on to step 3? `repo_session` with
   `mode: compress_prep` writes this snapshot *and* prints the keep-list in one call.) It also records a baseline (commit, tree, gate verdicts) in
   `reports/snapshot_state.txt`, which is what makes a second or third compaction in one long
   session anchored instead of re-narrated: the anchor and the prompt then carry only the delta.
   Then `pwsh -File Tools/session_context.ps1 -ForCompaction` prints what a summary must keep and
   nothing else: the branch at its commit, the gate verdicts as counts plus only the failing lines,
   the first open checklist item, the symbols the working tree has
   changed (read from the diff, so it is true whether or not a note was ever written), the delta
   since the last snapshot, and the
   six handoff sections when one exists. It is short by design — that is what makes it usable
   as the keep-list instead of a second transcript. The full ledger
   (`pwsh -File Tools/session_context.ps1`) is still there when the anchor raises a question.
2. **Write `HANDOFF.md` only for what the diff cannot show:** every **Verified** line with the
   exact command behind it, and every **Dead end** with why it failed — the checkpoint section
   of the handoff skill. A single session with neither can skip the file entirely; the derived
   section already carries the work in progress.
3. **Ask for the summary with the keep-list.** `repo_session` with `mode: compress_prep` - or
   `pwsh -File Tools/session_context.ps1 -Snapshot` then
   `pwsh -File Tools/session_context.ps1 -SmolPrompt` by hand - writes the anchor and prints the block
   to paste when `/smol`
   asks what to keep. (The `Session: Copy /smol keep-list to clipboard` editor task in
   `.vscode/tasks.json` - where a checkout has it - snapshots and copies that block, so the paste
   is one keystroke.) That block is the keep-list as
   an instruction, with the branch, the
   verdicts and the open box already inlined, so the summary cannot restate a FAIL as done
   or promote an unchecked `- [ ]` line. It also asks for a fixed section skeleton (`## Session
   intent`, `## State`, `## Next step`, `## Verified`, `## Dead ends`, `## Decisions`, `## Open
   questions`) with a labelled blank under every field the repository cannot fill, so an answer that
   drops one is visible instead of blended into prose - and the five probes in step 5 then have
   something specific to read. Everything else (tool output, explored files) may go.
4. **Continue from Next step**, not the top of the task, and re-run one **Verified** command if
   a rebase happened since it was recorded. The first message after `/smol` should be the re-anchor
   card, `pwsh -File Tools/session_context.ps1 -Reanchor` (or `repo_session` mode `reanchor`, or the
   `Session: Re-anchor after /smol` task) - or, with the `repo` MCP server registered, the single
   `repo_session` mode `after_compact`, which probes the summary and prints this card together -
   so the two steps of a tired turn cannot silently become none. It states the goal, the branch, the gates, the next open box
   and the note's own Next step, and it carries the one list a summary cannot - the files the turn
   already *read* (`reports/session_reads.txt`), which a compaction keeps for changes and drops for
   reads. Pasting it makes the resumed turn open the next file instead of re-opening the ones the
   transcript covered.
5. **Probe the summary before trusting it.** `/smol` can drop a file or soften a FAIL without
   saying so, and the five probes it has to survive are **Intent** (the summary still says what the
   session was for, not only what the files are), **Recall** (the exact failing gate or error message
   appears character for character), **Artifact** (every file the *prompt handed over* is named, not
   just the `.gd` half of the work), **Continuation** (the next action is a file plus an edit, not a paragraph
   of intent) and **Preservation** (every **Decisions** and **Dead ends** bullet *handed over* survives - a lost
   dead end is the next turn retrying it). Artifact and Preservation are judged against
   `reports/smol_keep.txt`, which `-SmolPrompt` writes beside the text it prints: the paths and the
   bullets the summarizer was actually given. That record is why a REDO is now always repairable -
   the checker used to demand every path in `git status` and every bullet in a note that had outgrown
   a screen, evidence no summary was ever shown, which is the 100% failure `--stats` used to report.
   A section longer than the prompt carries hands over its newest eight bullets and says how many it
   left in `HANDOFF.md`, so the older ones stay readable there for the next turn. `/smol` writes its
   answer into the conversation and nowhere else, but the client persists that conversation - as JSON
   history beside the task, or in the SQLite session index a build that writes no JSON keeps instead
   (`Tools/transcript_search.py` reads both, and its `--locate` now says which one it found) - so the
   check reads the answer straight back out, `python Tools/verify_summary.py
   --latest-transcript`, and the clipboard is only the fallback (`--clipboard`, the `Session: Verify
   /smol summary from clipboard` editor task where a checkout has it). The row it judges is the
   newest one that answers in the keep-list's `##` sections and carries none of the prompt's own
   instruction lines, so the question is never graded as the answer; the verdict names the file and
   the row as its source - including the session id, because an index lags a live session - and a
   transcript with no answer in it is exit 2 rather than a pass. It
   answers `KEPT` or `REDO` and names each missing path, gate or dropped
   bullet, because the three facts it checks against (`reports/last_gate_summary.txt`, `git status`
   and `HANDOFF.md`) were on disk the whole time. A `KEPT` result ends with the next call -
   `repo_session` `mode: reanchor` - so step 4's card is a name rather than a remembered step. On a `REDO`, add `--copy`: it puts a single
   **Missing evidence addendum** block on the clipboard, ready to paste at the top of the summary,
   and the re-run is one paste instead of a second `/smol` over a transcript that is already gone.
   Without a file to paste into, `--summary` and `--patch` still read the summary from disk and
   print the block by hand. With the `repo` MCP server registered
   (`.agents/runbooks/repo-mcp.md`), `repo_session` `mode: after_compact` runs the same five probes
   against the
   transcript by default - no clipboard, no argument - because that is the one call a session makes
   closest to the window limit, where a copy-paste is the step that gets skipped. Artifact
   recall is the one summaries fail most, which is why the trail is derived from `git status`
   rather than from the note. Generated `reports/` state is never required, so recording a check
   can never make the next one demand that its own log be named.
6. **Ask which probe keeps failing, and fix the keep-list rather than the summary.**
   `python Tools/verify_summary.py --stats` reduces `reports/summary_history.jsonl` (one row per
   verdict, written by every run) to a failure rate per probe plus the recent streak. A probe
   failing more than half the runs is a `-SmolPrompt` problem, not a re-run problem: it means the
   keep-list does not name the thing that keeps going missing. Fix it there once instead of losing
   the same evidence every compaction. `--no-record` keeps a re-check of one summary out of the
   history, because a retried check is not a second proof.
