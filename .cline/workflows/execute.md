---
description: Run a linted PLAN.md to green without asking between steps - every box executed, every Check pasted, and only six named situations allowed to interrupt.
---

# Execute

`/plan` ends with a `PLAN.md` that a literal model cannot improvise past, and then the fast model
stops at the first box to ask whether to continue. That question is the tax this command removes:
the plan already settled the design, so the only thing left to decide is whether a `Check:` passed,
and that is a command's answer rather than a person's. What the agent still needs is the list of
situations where stopping *is* correct - because an Act model that never stops invents a fix for a
plan it was handed to follow.

## Before the first box

1. **Refuse to start on a plan that is not ready.** `python Tools/check_plan.py PLAN.md` must print
   `OK`. Red means the design is still being made; report the finding's line and hand back to
   `/plan`. Executing a red plan is how a missing locked value becomes an invented one.
2. **Re-read the two lists.** The File Touch Map is the whole writable surface and `Do Not Touch` is
   the fence. `context_pack.py` (or `Tools/hydrate.py`) refreshes what the plan was written against, so
   a stale anchor is caught here rather than three boxes in.
3. **State the plan back in three lines** - tier, box count, and the first box's `Check:` command.
   That recitation is the session's anchor if a compaction lands mid-run.

## The loop

For each unchecked box in file order, without asking for permission between boxes:

1. Say the two lines the plan's output protocol requires: what is changing, and which edge-case row
   it covers.
2. Make the edit inside the touch map. If the change needs a file the map does not list, stop - that
   is a plan defect, not an implementation detail.
3. Run that box's indented `Check:` command and paste the output. `pwsh -File Tools/devloop.ps1`
   is the edit loop for a step without a narrower check; `Tools/run_test.ps1 -Suite <name>` for one
   suite; `godot --headless --path . "res://Tools/validator.tscn" -- --strict` for anything that
   touched `Data/json/`.
4. Tick `- [x]` in `PLAN.md` **only** for a box whose command you watched pass, and paste that
   output as the proof. A box ticked without its output is the false proof `/review` exists to
   catch.
5. On red: diagnose and fix, then re-run the same `Check:`. The second identical failure is the
   two-strike breaker - see below. Never weaken a gate, delete a test or add a `@warning_ignore` to
   make a box pass; that trades a red check for a silent bug.

## The six reasons to stop

Everything else is handled in the loop. These are the interruptions that are correct:

1. `check_plan.py` is red at the start.
2. A `path:start-end` anchor in the plan does not match the file on disk.
3. A change would have to touch a `Do Not Touch` path, or a file outside the touch map.
4. A `Check:` command fails twice for the same reason (strike 2). Record it with
   `pwsh -File Tools/session_context.ps1 -DeadEnd "<approach> - <why it failed>"`, then escalate
   with the log, not with a retry.
5. A box needs a value the plan does not lock - a duration, a curve, a colour, a hotkey, a tie-break.
   That is a design decision, so it goes back to `/plan`; guessing it is what the plan exists to stop.
6. A player-facing box has no real-input proof (gate 13), or a `Data/json/` box has no validator
   step. Say what is missing instead of inventing a `GDTest/` case the plan never named.

## Finishing

1. `pwsh -File Tools/bg_run.ps1 -Run 'Tools/devloop.ps1 -Ready'` - the full sweep plus
   `Tools/verify_done.ps1 -Strict`. Poll with the numbered line it prints, and never hand-type a
   poll: a 300 s sweep does not fit a 30 s shell call, and the same call five times ends the turn.
2. Report one line per box: what changed, the command that proved it, `PASS`. Then the sweep's
   verdict and the `VERIFIED` line.
3. Hand the diff to `/review` **in plan mode**, so a different model family judges the
   implementation against the plan. Do not commit unless the task said to; the finish order
   (`verify_done` -> `git status --short` -> `git add .` -> commit) lives in `.clinerules`.

## Guardrails

- **No re-planning inside `/execute`.** A better design spotted mid-run goes into the plan's
  `Out of Scope`, in one line, for the next `/plan`. Re-planning while implementing is how a
  branch becomes two changes.
- **One box at a time.** Two boxes edited before either `Check:` runs turns one red line into two
  ambiguous ones.
- **The plan's step order is the dependency order.** Data and `Core/` before the scene, the binding
  after that, the test and the scenario last. A fast model that reorders gets a green suite over
  code the scene cannot call.
- **A skipped box is reported, never hidden.** If a box is genuinely out of scope, move it to
  `Out of Scope` and say so in the summary; leaving it unchecked and silent is the scope creep the
  checklist exists to prevent.
