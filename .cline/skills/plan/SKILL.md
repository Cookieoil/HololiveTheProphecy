---
name: plan
description: Use when the work is understood and the next turn is a fast, literal Act model. Writes a PLAN.md whose persona, anchored touch map, locked values, typed contracts, edge-case table and checkable steps leave the implementer nothing to invent, then proves it with Tools/check_plan.py before handoff.
---

# Plan

The procedure is [`.agents/skills/plan.md`](../../../.agents/skills/plan.md). It is the middle third
of Research → Plan → Implement, and its output is `PLAN.md` in the shape
[`.agents/templates/execution_plan.md`](../../../.agents/templates/execution_plan.md) defines.

The handoff is the whole point: a brief that leaves the owning script, the exact values or the edge
cases unstated is implemented differently on every run, so `python Tools/check_plan.py PLAN.md` has
to print `OK` before Act mode starts.
