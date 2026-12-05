<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Hooks/UnitValueModifier.gd` — `class_name UnitValueModifier` extends `CombatModifier`

`36` lines · [back to the map](../../../CODEBASE_MAP.md)

> One unit's `value_modifier` field, presented as a pipeline modifier. The field is what a debuff effect writes (`EffectBlock`'s `apply_modifier`) and what the di…

Sections: Lifecycle Methods · Public Methods

Public API:
- L21-22 `layer() -> int` — Resolves in the passive band: after a card's own effect and after a status, before a turn buff or an item.
- L27-34 `modify_flat(query: ModifierQuery) -> void` — Only the owner's own roll. A `value_modifier` on a unit says nothing about anybody else's dice, and a card's value is the card's, not the caster's.

Private:
- L12-15 `_init`

Uses: CombatModifier, ModifierQuery, Unit
Used by: Core/Hooks/HookPipeline.gd
Loads: —

