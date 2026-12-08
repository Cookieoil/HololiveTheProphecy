---
name: retro
description: Use when a session is done and the environment — not the code — should improve for the next one. Fires on "retro", "what slowed this down", "how do we stop repeating this".
---

# Retro

The procedure is [`.agents/skills/retro.md`](../../../.agents/skills/retro.md): read it, then
present candidates most severe first, and default to building the check rather than adding prose.

Before proposing a check, confirm the existing one is not merely unwired or silently broken —
`pwsh -File Tools/preflight.ps1 -Fast -Summary` is the sweep that would have said so.
