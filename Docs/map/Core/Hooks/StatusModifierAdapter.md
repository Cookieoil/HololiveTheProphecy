<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Hooks/StatusModifierAdapter.gd` — `class_name StatusModifierAdapter` extends `CombatModifier`

`118` lines · [back to the map](../../../CODEBASE_MAP.md)

> One unit's active statuses, presented as pipeline modifiers. A status that only counts down or ticks needs nothing here - `Unit.STATUS_DEFS` already drives that…

Sections: Private Variables · Lifecycle Methods · Public Methods · Private Methods

State:
- L21 `_defs: Dictionary = {}`

Public API:
- L35-36 `layer() -> int` — Statuses resolve after a card's own effect and before an item, so an item sees the number the status produced.
- L42-43 `modify_flat(query: ModifierQuery) -> void` — Adds whatever flat keys the owner's statuses declare (`damage_dealt_flat`, `damage_taken_flat`, `shield_flat`), scaled by the stack count where the definition a…
- L49-50 `modify_multiplier(query: ModifierQuery) -> void` — Scales by whatever ratio keys the owner's statuses declare (`damage_dealt_multiplier`, `damage_taken_multiplier`, `heal_multiplier`), compounding when the defin…

Private:
- L25-29 `_init`
- L54-62 `_apply`
- L66-69 `_on_side`
- L72-89 `_apply_stage`
- L94-108 `_active`
- L111-116 `_flag`

Uses: CombatModifier, ModifierKeys, ModifierQuery, TelemetrySchema, Unit
Used by: Core/Hooks/HookPipeline.gd, GDTest/HookPipelineTest.gd
Loads: —

