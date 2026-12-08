---
name: improve-architecture
description: Use when the codebase feels hard to navigate, after a surge of development, or on a weekly cadence, to surface deepening opportunities. Fires on "this is getting tangled", "make this easier to work in".
---

# Improve architecture

The procedure is [`.agents/skills/improve-architecture.md`](../../../.agents/skills/improve-architecture.md):
read it, then present deepening candidates instead of refactoring unprompted.

A deep module puts a lot of behaviour behind a small interface. Apply the deletion test to
anything suspected shallow: does removing it concentrate complexity or merely move it?
