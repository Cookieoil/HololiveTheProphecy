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

## Steps

1. **Snapshot, then read the anchor.** `pwsh -File Tools/session_context.ps1 -Snapshot` writes
   the derived block into `HANDOFF.md` first, so the note is current even when the compaction
   arrives before step 2 is finished. Then `pwsh -File Tools/session_context.ps1 -ForCompaction`
   prints what a summary must keep and nothing else: the branch at its commit, the gate verdicts
   as counts plus only the failing lines, the first open checklist item, the symbols the working tree has
   changed (read from the diff, so it is true whether or not a note was ever written), and the
   five handoff sections when one exists. It is short by design — that is what makes it usable
   as the keep-list instead of a second transcript. The full ledger
   (`pwsh -File Tools/session_context.ps1`) is still there when the anchor raises a question.
2. **Write `HANDOFF.md` only for what the diff cannot show:** every **Verified** line with the
   exact command behind it, and every **Dead end** with why it failed — the checkpoint section
   of the handoff skill. A single session with neither can skip the file entirely; the derived
   section already carries the work in progress.
3. **Ask for the summary with `-SmolPrompt`.** Run
   `pwsh -File Tools/session_context.ps1 -SmolPrompt` and paste what it prints when `/smol`
   asks what to keep. (The `Session: Copy /smol keep-list to clipboard` editor task in
   `.vscode/tasks.json` - where a checkout has it - snapshots and copies that block, so the paste
   is one keystroke.) That block is the keep-list as
   an instruction, with the branch, the
   verdicts and the open box already inlined, so the summary cannot restate a FAIL as done
   or promote an unchecked `- [ ]` line. Everything else (tool output, explored files) may go.
4. **Continue from Next step**, not the top of the task, and re-run one **Verified** command if
   a rebase happened since it was recorded.
5. **Probe the summary before trusting it.** `/smol` can drop a file or soften a FAIL without
   saying so, and the three probes it has to survive are **Recall** (the exact failing gate or
   error message appears character for character), **Artifact** (every file the tree touched is
   named, not just the `.gd` half of the work) and **Continuation** (the next action is a file plus
   an edit, not a paragraph of intent). Paste the summary into a file — `reports/last_summary.md`
   is gitignored — and let the tool make that comparison instead of reading it over:
   `python Tools/verify_summary.py --summary reports/last_summary.md`. It answers `KEPT` or `REDO`
   and names each missing path or gate, because the two facts it checks against
   (`reports/last_gate_summary.txt` and `git status`) were on disk the whole time. A miss is the
   re-read the summary existed to prevent, so re-run `/smol` with the block from step 3 again, or
   paste the missing lines from `HANDOFF.md` in yourself. Artifact recall is the one summaries
   fail most, which is why the trail is derived from `git status` rather than from the note.
