---
description: Turn a resolved design into a PLAN.md a fast, literal Act model cannot improvise past - persona, anchored touch map, locked values, typed contracts, edge cases, checkable steps - and lint it before handoff.
---

# Plan

The handoff between a model that understands and a model that builds. The procedure is
[`.agents/skills/plan.md`](../../.agents/skills/plan.md); the shape is
[`.agents/templates/execution_plan.md`](../../.agents/templates/execution_plan.md).

`/research` says what is there, `/spec` says what done means, and neither stops the implementer
from choosing the owning script, the exact curve, the input lock and the tests. When the next turn
is a fast model, those choices get made by whoever knows least: it invents a new script, an
untyped signature, a `create_timer`, or a comment this repository's anti-slop gate rejects. The
plan removes the freedom instead of trusting judgement, and `Tools/check_plan.py` is what proves
the removal happened.

## Steps

1. **Hydrate.** `repo_hydrate` or `python Tools/hydrate.py --feature "<query>"`, then
   `python Tools/context_pack.py <symbol or path>` for each file the change touches. No path in the
   plan may be one you did not open.
2. **Close every blank with the user.** `ask_question` for each value the code cannot answer —
   duration, curve, offset, hotkey, copy, tie-break. A blank left in the plan is a design decision
   handed to the model with the least context.
3. **Choose the tier.** `standard` for a feature or more than two files; `micro` for a one- or
   two-file fix. Two things change with the tier — the edge-case table and the still-required,
   empty `Open Questions` heading — and nothing else. The linter refuses a third file under
   `micro`, so a growing plan is promoted instead of slipping through.
4. **Write `PLAN.md`** from the template's block, at the repository root, so
   `Tools/session_context.ps1` reads its open boxes beside `HANDOFF.md`.
5. **Lint, and do not hand off red.** `python Tools/check_plan.py PLAN.md` (add `--tier micro`).
   Every finding names its line; `OK:` prints the step and anchor counts.
6. **Stop.** Report the tier and the `OK:` line. Implementation is Act mode reading `PLAN.md`, not
   this turn extending it.
