# Skill — diagnose

**Use when** a bug or a performance regression is reported. A discipline for hard bugs; skip
a phase only when you can say why.

## Phase 1 — build a tight feedback loop

This is the skill; everything else is mechanical. If you have a signal that goes **red** on
*this* bug, you will find the cause. Spend disproportionate effort here and refuse to give up.

Ways to build one, in rough order for this repo:

1. A failing `GDTest/` case at the lowest seam that reproduces it (a `Core/` pure function, or
   `BattleSimulator` for the loop).
2. A seeded replay: `godot --headless --path . res://Tools/simulate_runs.tscn -- --seeds 1`,
   with `BattleScene.fixed_seed_override` pinning the deal, rolls and intents.
3. A playtest scenario for a UI bug: a `Tools/scenarios/*.txt` script that reproduces it and
   `assert_blocked` / `shot` a step (`runbooks/ui-proof.md`).
4. A differential loop: same seed, old code vs new, diff the board.

**Tighten it** — faster, sharper (assert the specific symptom, not "did not crash"), more
deterministic (pin the seed, freeze time). A 2-second deterministic loop is a superpower; a
30-second flaky one is barely better than none. For a flaky bug, the goal is a higher
reproduce rate (loop it 100×), not a clean repro.

If you genuinely cannot build a loop, stop and say so — do not hypothesise without one.

## Phase 2 — reproduce and minimise

Watch the loop go red on the failure mode the *user* described (not a nearby one). Then cut
inputs, callers and steps one at a time, re-running after each, keeping only what is
load-bearing. A minimal repro shrinks the hypothesis space and becomes the regression test.

## Phase 3 — hypothesise

Generate 3–5 ranked, **falsifiable** hypotheses before testing any. State each as "if X is
the cause, then changing Y makes it disappear." A hypothesis you cannot phrase as a
prediction is a vibe — sharpen or drop it.

## Phase 4 — instrument

Each probe maps to one prediction; change one variable at a time. Tag every debug log with a
unique prefix (`[DEBUG-a4f2]`) so cleanup is one grep. For a perf regression, measure first
(profiler / a timing harness), do not log.

## Phase 5 — fix + regression test

Write the regression test **before** the fix, but only if a *correct* seam exists — one where
the test exercises the real bug pattern as it occurs at the call site. If no correct seam
exists, that is itself the finding: note it for `improve-architecture`. Watch the test fail,
apply the fix, watch it pass, then re-run the Phase 1 loop against the original scenario.

## Phase 6 — cleanup (required before done)

- Original repro no longer reproduces.
- Regression test passes (or the missing seam is documented).
- Every `[DEBUG-...]` probe removed (grep the prefix).
- Throwaway prototypes deleted.
- The hypothesis that turned out correct is stated in the commit message, so the next
  debugger learns.
