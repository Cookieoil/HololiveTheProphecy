<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/AllyKitTest.gd` — `class_name AllyKitTest` extends `GdUnitTestSuite`

`361` lines · [back to the map](../../CODEBASE_MAP.md)

> Tests for the MOBA-style pure-skill rework of all ally kits. Covers: shield-slam, hand-scaling, value-positive buff, self-shield cleave, and the corrected Skill…

Sections: Helpers · EffectBlock: CASTER_SHIELD value source · EffectBlock: _add_bonus skips zero values · GameState: get_highest_card_in_hand with exclude · SkillPreviewFormatter: token substitution · SkillPreviewFormatter: build_card_on_ally_data with new kits · SkillPreviewFormatter: build_unit_kit

Public API:
- L62-68 `test_caster_shield_computes_shield_value() -> void`
- L70-76 `test_caster_shield_zero_shield_returns_zero() -> void`
- L78-83 `test_caster_shield_with_null_caster_returns_zero() -> void`
- L87-96 `test_add_bonus_skips_zero_value_log_spam() -> void`
- L100-110 `test_highest_card_excludes_dragged_card() -> void`
- L114-125 `test_formatter_replaces_shield_token_with_clean_number() -> void`
- L127-135 `test_formatter_shield_token_teaches_the_rule_at_zero_shield() -> void`
- L137-147 `test_formatter_replaces_highest_card_token_with_clean_number() -> void`
- L149-157 `test_formatter_highest_card_token_teaches_the_rate_at_zero() -> void`
- L159-169 `test_formatter_highest_card_token_excludes_dragged_card() -> void`
- L171-180 `test_formatter_replaces_div_add_token_with_clean_number() -> void`
- L182-191 `test_formatter_replaces_multiply_token_with_clean_number() -> void`
- L195-204 `test_formatter_places_rule_at_end_of_sentence() -> void` — Style A: the resolved number stays glued to "damage" and the rule sits at the end of the sentence. This is the exact sentence the player reads.
- L206-214 `test_formatter_inks_the_rule_it_places() -> void`
- L218-242 `test_build_healer_1_shows_shield_slam_preview() -> void`
- L244-268 `test_build_buff_2_shows_value_positive_preview() -> void`
- L270-293 `test_build_striker_2_shows_shield_category() -> void`
- L298-313 `test_unit_kit_lists_one_entry_per_filled_slot() -> void`
- L316-324 `test_unit_kit_ultimate_carries_no_bonus_block() -> void`
- L327-337 `test_unit_kit_splits_a_merged_rule_out_of_the_base_prose() -> void`
- L340-353 `test_unit_kit_reads_an_enemy_threshold_bonus() -> void`
- L356-358 `test_unit_kit_of_a_skill_less_or_absent_unit_is_empty() -> void`

Private:
- L8-9 `_make_enemy_skill`
- L11-19 `_make_ally_data`
- L21-24 `_make_ally`
- L26-50 `_make_effect_block`
- L52-58 `_make_context`

Uses: Card, DataLoader, EffectBlock, GameState, SkillContext, SkillData, SkillEffect, SkillPreviewFormatter, TooltipIconCatalog, Unit, UnitData
Used by: —
Loads: —

