---
name: verify
description: Use when behaviour changed and it must be proven the way a player meets it, not merely compiled. Fires on "does it actually work", "show me it works", "prove the UI still works", "before I trust this".
---

# Verify

The procedure is [`.agents/skills/verify.md`](../../../.agents/skills/verify.md); the scenario
language and the recipe are [`.agents/runbooks/ui-proof.md`](../../../.agents/runbooks/ui-proof.md).
Green gates rasterise nothing and click nothing, so this is the step between "it compiles" and
"I watched it work".

Real input goes through `Tools/UiInteractionDriver.gd`: `pressed.emit()` proves nothing about a
player being able to click the thing.
