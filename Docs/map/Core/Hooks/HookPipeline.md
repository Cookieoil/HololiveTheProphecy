<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Hooks/HookPipeline.gd` — `class_name HookPipeline` extends `RefCounted`

`97` lines · [back to the map](../../../CODEBASE_MAP.md)

> The one place a combat number is modified and a combat event is observed. Items, passives, turn buffs and statuses reach combat through this pipeline instead of…

Sections: Constants · Private Variables · Public Methods · Private Methods

Constants:
- L25 `FLAG: String = "hook_pipeline"` — The staged flag that switches the pipeline on for a run. Off is the legacy arithmetic, so flipping it off is a rollback rather than a rewrite.
- L28 `MAX_DEPTH: int = 8` — How deep a chain of hooks may nest before it stops. A modifier that reacts to an event it caused would otherwise loop for ever; the cap turns that into a bounde…

State:
- L32 `_depth: int = 0`

Public API:
- L38-48 `modifiers_for(state: GameState) -> Array[CombatModifier]` — Every modifier currently in force, in resolution order: the run-level ones first, then each living unit's own, sorted by layer, priority, board slot and finally…
- L52-62 `evaluate(query: ModifierQuery) -> int` — Runs one number through the three passes and returns what the effect should use.
- L70-80 `dispatch(event: HookEvent) -> Array[Dictionary]` — Runs one lifecycle hook and returns the lines its observers wrote. The observer list is built before the first call and iterated as it stands, so a modifier tha…

Private:
- L84-91 `_collect`
- L94-95 `_sorts_before`

Uses: CombatModifier, GameState, HookEvent, ModifierQuery, StatusModifierAdapter, Unit, UnitValueModifier
Used by: Core/GameState.gd, GDTest/GridInventoryTest.gd, GDTest/HookPipelineParityTest.gd, GDTest/HookPipelineTest.gd, GDTest/ItemStoneSocketTest.gd
Loads: —

