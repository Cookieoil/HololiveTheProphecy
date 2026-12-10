---
name: research
description: Use when a task needs understanding before it needs code - "where does this live", "what breaks if I change it", "which approach fits this tree". Produces a file:line-anchored PLAN.md brief, then compacts at the phase boundary so implementation starts from an anchor instead of a search.
---

# Research

The procedure is [`.agents/skills/research.md`](../../../.agents/skills/research.md). It is the
first third of Research → Plan → Implement: the output is a `PLAN.md` brief whose every finding
carries a `path:line` anchor, written *before* the first edit and followed by `/compress`.

A finding with no anchor is a guess, and a transcript that still holds the search noise is what the
compaction is for.
