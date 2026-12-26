<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Hooks/StatusModifierAdapter.gd` — `class_name StatusModifierAdapter` extends `CombatModifier`

`110` lines · [back to the map](../../../CODEBASE_MAP.md)

> One unit's active statuses, presented as pipeline modifiers. A status that only counts down or ticks needs nothing here - `StatusRegistry` already drives that.…

Sections: Private Variables · Lifecycle Methods · Public Methods · Private Methods

State:
- L18 `_defs: Dictionary = {}`

Public API:
- L32-33 `layer() -> int` — Statuses resolve after a card's own effect and before an item, so an item sees the number the status produced.
- L39-40 `modify_flat(query: ModifierQuery) -> void` — Adds whatever flat keys the owner's statuses declare (`damage_dealt_flat`, `damage_taken_flat`, `shield_flat`), scaled by the stack count where the definition a…
- L46-47 `modify_multiplier(query: ModifierQuery) -> void` — Scales by whatever ratio keys the owner's statuses declare (`damage_dealt_multiplier`, `damage_taken_multiplier`, `heal_multiplier`), compounding when the defin…

Private:
- L22-26 `_init`
- L51-59 `_apply`
- L62-65 `_on_side`
- L68-83 `_apply_stage`
- L86-100 `_active`
- L103-108 `_flag`

Uses: CombatModifier, ModifierKeys, ModifierQuery, StatusRegistry, TelemetrySchema, Unit
Used by: Core/Hooks/HookPipeline.gd, GDTest/HookPipelineTest.gd
Loads: —

