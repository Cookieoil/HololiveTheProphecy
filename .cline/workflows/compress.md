---
description: Compress a long session into a summary anchored to git and gate state instead of a guessed one.
---

# Compress

Use this when the conversation is long enough that Cline is about to auto-compact, or when a
debugging loop has left more thread than the question needs. It is `/checkpoint` followed by
`/smol`: the note on disk is written first from the facts, so the summary that replaces the
transcript has something true to stand on.

This is deliberately *not* named `/compact`: Cline already binds `/compact` to its built-in
`/smol`, and that built-in would skip the checkpoint step this workflow exists for.

The failure this prevents: an auto-summary keeps the narrative and drops the evidence — the
exact failing command, the `file:line` a half-finished edit sits at, and every dead end with
the reason it failed. Those are the three things the next turn cannot re-derive.

## Steps

1. **Write the note before the summary.** Follow the checkpoint section of the handoff skill:
   rewrite `HANDOFF.md` in its fixed sections, carrying every **Verified** line with its exact
   command and every **Dead end** with why it failed.
2. **Read the anchor.** `pwsh -File Tools/session_context.ps1 -ForCompaction` prints the ledger
   cut down to what a summary must keep: the branch at its commit, the gate verdicts as counts
   plus only the failing lines, the first open checklist item, and the five handoff sections a
   compaction destroys first. It is short by design — that is what makes it usable as the
   keep-list instead of a second transcript. The full ledger (`pwsh -File Tools/session_context.ps1`)
   is still there when the anchor raises a question.
3. **Run `/smol`.** When it asks what to keep, name what the anchor printed, in its order: the
   **Next step** as a file plus the edit, the **Verified** commands that still pass, and the
   **Dead ends** — never retry those. Everything else (tool output, explored files) may go.
4. **Continue from Next step**, not the top of the task, and re-run one **Verified** command if
   a rebase happened since it was recorded.
