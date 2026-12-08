---
name: handoff
description: Use when a session is starting or ending, or when context is about to be compacted, so the next stretch resumes from the note on disk instead of re-deriving it. Fires on "pick up where we left off", "write a handoff", "save state".
---

# Handoff

The procedure is [`.agents/skills/handoff.md`](../../../.agents/skills/handoff.md); the mid-session
version is the `/checkpoint` command in `.cline/workflows/`.

Start with `pwsh -File Tools/session_context.ps1`, then rewrite the gitignored `HANDOFF.md` in its
five fixed sections. A claim with no command behind it is the exact failure this artefact exists
to prevent.
