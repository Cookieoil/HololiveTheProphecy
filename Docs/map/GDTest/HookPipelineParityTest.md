<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/HookPipelineParityTest.gd` — `class_name HookPipelineParityTest` extends `GdUnitTestSuite`

`53` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the promise the hook pipeline ships on: with nothing installed it changes no outcome at all, so installing it is a refactor rather than a balance change.…

Sections: Constants · Helpers · Parity

Constants:
- L14 `SEEDS: Array[int] = [20260101, 424242, 9001]` — Seeded runs replayed on both arms, the same count the CLI replay uses.

Public API:
- L26-42 `test_a_shipped_battle_is_identical_with_the_pipeline_on_and_off() -> void`
- L45-51 `test_the_shipped_run_resolves_the_pipeline_on_and_installs_nothing() -> void`

Private:
- L18-22 `_simulator`

Uses: BattleSimulator, HookPipeline
Used by: —
Loads: —

