<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/KitProseFormatterTest.gd` — `class_name KitProseFormatterTest` extends `GdUnitTestSuite`

`217` lines · [back to the map](../../CODEBASE_MAP.md)

> Tests for the kit-panel prose: human math glyphs, a grouped formula, the scaling rule as a muted sentence-end hint, one signed-delta ink, and a bonus badge that…

Sections: Helpers · Humanize · Bonus label · Kit entry · Shipped Buff kit

Constants:
- L8 `NUM_INK: String = "#FFD966"`

Public API:
- L55-59 `test_div_add_formula_is_grouped_and_glyphed() -> void`
- L62-66 `test_highest_card_formula_keeps_its_core_and_moves_the_rule_to_the_sentence_end() -> void`
- L69-75 `test_a_flat_highest_card_bonus_states_its_rate() -> void`
- L78-82 `test_a_multiplier_reads_as_a_glyph() -> void`
- L85-87 `test_a_shield_sum_is_grouped() -> void`
- L90-92 `test_a_minus_one_reads_as_a_minus_sign() -> void`
- L95-97 `test_a_signed_delta_takes_the_number_ink() -> void`
- L100-104 `test_a_half_value_formula_is_not_welded_to_its_sign() -> void`
- L105-110 `test_a_resolved_penalty_reads_as_a_minus_sign() -> void`
- L115-119 `test_strip_bonus_label_drops_the_authored_rule_label() -> void`
- L122-123 `test_strip_bonus_label_keeps_prose_that_carries_no_label() -> void`
- L128-139 `test_a_replacing_merge_says_instead() -> void`
- L142-153 `test_an_adding_merge_says_merged() -> void`
- L156-169 `test_the_bonus_line_is_label_free_and_readable_on_its_own() -> void`
- L172-184 `test_no_code_operator_survives_the_kit_prose() -> void`
- L189-196 `test_the_shipped_buff_skill_1_reads_as_one_core_number_and_its_rate() -> void`
- L199-207 `test_the_shipped_buff_skill_2_groups_its_formula_behind_its_sign() -> void`
- L210-215 `test_the_shipped_buff_ultimate_states_its_fixed_numbers_once() -> void`

Private:
- L10-13 `_plain`
- L16-23 `_skill`
- L26-32 `_unit_with`
- L35-39 `_shipped`
- L42-50 `_buff_kit`

Uses: DataLoader, GameState, KitProseFormatter, SkillData, SkillPreviewFormatter, Unit, UnitData
Used by: —
Loads: —

