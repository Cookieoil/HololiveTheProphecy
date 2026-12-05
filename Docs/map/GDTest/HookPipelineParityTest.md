<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/HookPipelineParityTest.gd` — `class_name HookPipelineParityTest` extends `GdUnitTestSuite`

`64` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the promise the hook pipeline ships on: with nothing installed it changes no outcome at all, so installing it is a refactor rather than a balance change.…

Sections: Constants · Helpers · Parity

Constants:
- L16 `SEEDS: Array[int] = [20260101, 424242, 9001]` — Seeded runs replayed on both arms, the same count the CLI replay uses.
- L18 `LEGACY: Dictionary` — The control arm: legacy arithmetic, nothing installed.
- L20 `PIPELINE: Dictionary` — The arm under test: every number through the pipeline, still nothing installed.

Public API:
- L32-48 `test_a_battle_is_identical_with_the_pipeline_on_and_off() -> void`
- L51-62 `test_the_shipped_run_resolves_the_pipeline_and_installs_the_starting_kit() -> void`

Private:
- L24-28 `_simulator`

Uses: BattleSimulator, HookPipeline, InventoryLoadout
Used by: —
Loads: —

