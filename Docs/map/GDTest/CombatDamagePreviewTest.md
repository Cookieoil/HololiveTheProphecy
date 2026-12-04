<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/CombatDamagePreviewTest.gd` — `class_name CombatDamagePreviewTest` extends `GdUnitTestSuite`

`534` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the projected damage a hover shows: the shield/HP split, true damage, a strip that unlocks a conditional bonus later in the same skill, and the promise th…

Sections: Helpers · Direct hits & absorption · Lethal · Effect order · Purity & card reads · Gains · Target scoping · Uncertainty · (+3 more)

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
- L258-267 `test_only_the_targets_handed_in_are_scored() -> void` — A block only ever scores units the caller handed in, so a hover can never promise damage onto a portrait the player was not aiming at.
- L272-283 `test_a_caster_block_only_reaches_the_caster() -> void` — The caster-only block reaches the caster and nothing else, so a self-buff never reads as damage on the other side.
- L288-299 `test_an_all_enemies_block_reads_the_far_side() -> void` — ALL_ENEMIES is read from the caster's side, so an enemy skill reaches the allies even though the rows were built from whichever units were passed.
- L304-315 `test_a_dead_or_missing_target_is_dropped() -> void` — A dead unit or a hole in the row set is dropped instead of scored, so a hover never paints a bar that is already shattered.
- L335-339 `test_a_discard_marks_the_preview_uncertain() -> void`
- L342-345 `test_a_highest_card_in_hand_draw_marks_the_preview_uncertain() -> void`
- L348-351 `test_a_lowest_card_in_hand_draw_marks_the_preview_uncertain() -> void`
- L354-357 `test_a_stored_value_marks_the_preview_uncertain() -> void`
- L361-374 `test_an_added_bonus_is_scored_and_stays_certain() -> void` — A bonus that is paid for on the spot is not a draw, so the hit it adds to stays certain.
- L380-390 `test_a_skill_that_takes_no_hp_never_claims_a_kill() -> void` — Nothing that took no HP can be called lethal, however low the target already is.
- L394-404 `test_a_strip_on_an_empty_shield_takes_nothing() -> void` — A strip through an empty shield takes nothing, so it can never read as a kill either.
- L411-423 `test_a_plain_hit_matches_what_the_unit_really_loses() -> void` — The projection has to agree with the board, so the same numbers are run through `Unit` itself: a preview that drifts from what a hit really does is worse than n…
- L428-440 `test_absorption_matches_what_the_unit_really_loses() -> void` — Shield soaks first in the projection exactly as it does on the board, and what is left over is the only HP the bar should promise.
- L445-457 `test_true_damage_matches_what_the_unit_really_loses() -> void` — True damage leaves the shield standing and takes the whole amount off HP, in the projection and on the board.
- L464-480 `test_an_intent_plays_the_skill_its_roll_selects() -> void` — An enemy's intent is scored on the half its roll actually fires: an odd roll plays skill 1, whatever skill 2 would have done.
- L485-511 `test_an_intent_that_meets_its_threshold_fires_the_merged_half() -> void` — A roll that meets the threshold fires the merged half instead, so the projection follows the conditional too.
- L516-524 `test_a_missing_intent_previews_nothing() -> void` — Nothing to preview is an empty row set, not a crash: a hover on an enemy whose skill slot is unset simply shows no numbers.

Private:
- L11-18 `_unit`
- L21-31 `_block`
- L34-48 `_skill`
- L51-57 `_state`
- L60-69 `_row`
- L72-80 `_int_of`
- L83-88 `_bool_of`
- L322-332 `_assert_uncertain`
- L528-533 `_row_count`

Uses: Card, CombatDamagePreview, EffectBlock, EnemyIntent, GameState, SkillData, SkillEffect, Unit, UnitData
Used by: —
Loads: —

