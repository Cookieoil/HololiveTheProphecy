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

1. `pwsh -File Tools/session_context.ps1` — read the branch, the working tree, the last
   five commits and the note as it stands.
2. Rewrite the note in its five fixed sections, carrying forward every **Verified** line
   with the exact command behind it, and every **Dead end** with the reason it failed.
   Those two lists are what a compaction destroys first.
3. Put the single next action under **Next step** as a file plus the edit, not a paragraph.
4. Save the file and keep working. Do not commit `HANDOFF.md` — it is deliberately ignored.
