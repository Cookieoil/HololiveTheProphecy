---
name: diagnose
description: Use when a bug, a crash, a flaky test or a performance regression is reported, to build a reproducible failing signal before touching code. Fires on "it crashes", "this regressed", "why is this slow", "the test is flaky".
---

# Diagnose

The procedure is [`.agents/skills/diagnose.md`](../../../.agents/skills/diagnose.md): read it, then
work its six phases. This file is only the trigger.

Reproduction seams, cheapest first: a failing `GDTest/` case at the lowest seam, a seeded
replay, a saved playtest scenario, a differential loop. Iterate with
`pwsh -File Tools/run_test.ps1 -Suite <name>`; the whole sweep belongs before a commit.
