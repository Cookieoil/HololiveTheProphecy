---
description: Refresh the structured session note so a compaction or a pivot cannot lose the state.
---

# Checkpoint

Use this before the conversation is compacted, before switching subtasks, or when the
thread holds more context than the note on disk. It is the summary a compaction would
otherwise invent — written from the facts instead of reconstructed from a lossy log.

The artifact is `HANDOFF.md` at the repo root: gitignored session state, rewritten rather
than appended, so it is always the current state and never a log. The template and the
rule it protects ("never mark done what you have not seen pass") are in
`.agents/skills/handoff.md`.

## Steps

1. `pwsh -File Tools/session_context.ps1 -Snapshot` — rewrite the derived block at the top of
   `HANDOFF.md` (branch, gate verdicts, changed `.gd` declarations, the artifact trail of every
   other file the tree created, modified or deleted, open boxes) without touching
   a hand-written line. Then `pwsh -File Tools/session_context.ps1` — read the branch, the working
   tree, the last five commits and the note as it stands.
2. Rewrite the note in its six fixed sections, carrying forward every **Verified** line
   with the exact command behind it, every **Decision** with its one-line reason, and every
   **Dead end** with the reason it failed. Those lists are what a compaction destroys first.
   Leave the snapshot block alone — the next run of step 1 owns it. For a single fact, prefer
   the one-call append over the rewrite: `pwsh -File Tools/session_context.ps1 -Verify "<command>
   - <what it proved>"`, `-Decision "<choice> - <why>"` and `-DeadEnd "<approach> - <why it
   failed>"` insert one bullet, idempotently, and leave the rest of the note untouched. The goal
   itself is `-Intent "<goal> - <what done looks like>"`: one line, replaced rather than appended,
   stated by every later card and keep-list so the summary cannot keep the paths and forget why.
3. Put the single next action under **Next step** as a file plus the edit, not a paragraph.
4. Save the file and keep working. Do not commit `HANDOFF.md` — it is deliberately ignored.
