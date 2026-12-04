<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/CombatDamagePreviewTest.gd` — `class_name CombatDamagePreviewTest` extends `GdUnitTestSuite`

`253` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the projected damage a hover shows: the shield/HP split, true damage, a strip that unlocks a conditional bonus later in the same skill, and the promise th…

Sections: Helpers · Direct hits & absorption · Lethal · Effect order · Purity & card reads · Gains

Public API:
- L93-104 `test_a_plain_hit_takes_hp_when_there_is_no_shield() -> void`
- L107-118 `test_shield_absorbs_before_hp() -> void`
- L121-132 `test_true_damage_skips_the_shield() -> void`
- L137-146 `test_a_lethal_hit_is_reported_as_lethal() -> void`
- L149-160 `test_a_skill_that_draws_never_claims_a_kill() -> void`
- L167-182 `test_a_strip_then_hit_unlocks_the_conditional_bonus() -> void` — The read behind a merged buff_1 / boss_enemy_ult: the strip runs first, so the shield is already gone when the conditional hit behind it resolves.
- L185-200 `test_the_same_combo_skips_the_hit_when_the_shield_survives() -> void`
- L205-217 `test_the_preview_never_mutates_the_board() -> void`
- L220-231 `test_a_card_preview_adds_the_turn_bonus() -> void`
- L236-251 `test_shield_gain_and_heal_are_reported() -> void`

Private:
- L11-18 `_unit`
- L21-31 `_block`
- L34-48 `_skill`
- L51-57 `_state`
- L60-69 `_row`
- L72-80 `_int_of`
- L83-88 `_bool_of`

Uses: Card, CombatDamagePreview, EffectBlock, GameState, SkillData, SkillEffect, Unit, UnitData
Used by: —
Loads: —

