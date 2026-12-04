<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Skills/CombatDamagePreview.gd` — `class_name CombatDamagePreview` extends `RefCounted`

`228` lines · [back to the map](../../CODEBASE_MAP.md)

> What one skill would take off a set of targets if it resolved right now. Pure: it reads `Unit`, `SkillData`, `EffectBlock` and `GameState` and writes nothing ba…

Sections: Public Methods · Private Methods

Public API:
- L23-59 `static preview(skill: SkillData, caster: Unit, card_val: int, is_merged: bool, state: GameState, targets: Array[Unit]) -> Dictionary` — Simulates `skill` cast by `caster` at `card_val` onto `targets`. hp_damage, shield_damage, total_damage, remaining_hp, remaining_shield, heal_amount, shield_gai…
- L63-70 `static preview_card(skill: SkillData, caster: Unit, card: Card, state: GameState, targets: Array[Unit]) -> Dictionary` — Simulates a card played onto `caster`: its own effective value plus the turn's bonus.
- L74-79 `static preview_intent(intent: EnemyIntent, state: GameState, targets: Array[Unit]) -> Dictionary` — Simulates the enemy intent `intent` against `targets` (the attacker's opponents).

Private:
- L84-96 `_row`
- L101-112 `_result`
- L115-128 `_is_uncertain`
- L134-146 `_affected`
- L149-155 `_side_pool`
- L158-166 `_append_pool`
- L169-176 `_condition_met`
- L179-190 `_resolve`
- L195-207 `_absorb`
- L210-213 `_strip`
- L218-226 `_field_int`

Uses: Card, EffectBlock, EnemyIntent, GameState, SkillData, SkillEffect, Unit
Used by: GDTest/CombatDamagePreviewTest.gd, GDTest/UnitHealthBarTest.gd, Scenes/HUD/DamagePreviewBinding.gd
Loads: —

