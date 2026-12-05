<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Hooks/StatusModifierAdapter.gd` — `class_name StatusModifierAdapter` extends `CombatModifier`

`159` lines · [back to the map](../../../CODEBASE_MAP.md)

> One unit's active statuses, presented as pipeline modifiers. A status that only counts down or ticks needs nothing here - `Unit.STATUS_DEFS` already drives that…

Sections: Constants · Private Variables · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L23 `PREFIX_DAMAGE_DEALT: String = "damage_dealt"`
- L24 `PREFIX_DAMAGE_TAKEN: String = "damage_taken"`
- L25 `PREFIX_HEAL: String = "heal"`
- L26 `PREFIX_SHIELD: String = "shield"`
- L27 `KEY_FLAT: String = "flat"`
- L28 `KEY_MULTIPLIER: String = "multiplier"`
- L29 `KEY_SCALE_PER_STACK: String = "scale_per_stack"`
- L30 `SIDE_SOURCE: String = "source"`
- L31 `SIDE_TARGET: String = "target"`

State:
- L38 `_defs: Dictionary = {}`

Public API:
- L52-53 `layer() -> int` — Statuses resolve after a card's own effect and before a relic, so a relic sees the number the status produced.
- L59-60 `modify_flat(query: ModifierQuery) -> void` — Adds whatever flat keys the owner's statuses declare (`damage_dealt_flat`, `damage_taken_flat`, `shield_flat`), scaled by the stack count where the definition a…
- L66-67 `modify_multiplier(query: ModifierQuery) -> void` — Scales by whatever ratio keys the owner's statuses declare (`damage_dealt_multiplier`, `damage_taken_multiplier`, `heal_multiplier`), compounding when the defin…

Private:
- L42-46 `_init`
- L73-83 `_prefixes`
- L86-94 `_apply`
- L97-100 `_on_side`
- L103-120 `_apply_stage`
- L125-139 `_active`
- L142-149 `_number`
- L152-157 `_flag`

Uses: CombatModifier, ModifierQuery, TelemetrySchema, Unit
Used by: Core/Hooks/HookPipeline.gd, GDTest/HookPipelineTest.gd
Loads: —

