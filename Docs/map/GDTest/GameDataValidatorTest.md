<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/GameDataValidatorTest.gd` — `class_name GameDataValidatorTest` extends `GdUnitTestSuite`

`773` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks every rule the game-data gate enforces (Tools/validate_gameData.gd). The validator had no test of its own, so the only thing standing behind it was the ha…

Sections: Fixtures · Helpers · The anchor · Scalars and types · Effect structure · Effect numbers · Targeting, cards and statuses · Cross-effect and cross-file rules · (+4 more)

Public API:
- L179-183 `test_the_valid_bundle_is_clean() -> void` — If this fails, every "X is an error" assertion below it is meaningless: a bundle that is already dirty would satisfy them for the wrong reason.
- L188-196 `test_a_second_run_starts_from_a_clean_slate() -> void` — And the engine is idempotent: a second run over a dirty bundle must not accumulate the first run's diagnostics.
- L201-204 `test_a_boolean_where_a_number_belongs_is_an_error() -> void`
- L207-210 `test_a_fractional_number_is_an_error() -> void`
- L215-219 `test_a_numeric_string_is_a_warning_not_an_error() -> void` — A quoted number is almost always an authoring slip, but the value is usable, so it warns rather than blocks.
- L222-225 `test_an_unknown_key_is_a_warning() -> void`
- L228-233 `test_a_non_object_skill_entry_is_an_error() -> void`
- L236-239 `test_a_non_string_display_name_is_an_error() -> void`
- L246-254 `test_a_missing_required_effect_key_is_an_error() -> void` — DataLoader falls back to a default for a missing key, so an absent `action` would silently become `deal_damage` instead of failing.
- L257-260 `test_an_unknown_enum_value_is_an_error() -> void`
- L263-266 `test_an_invalid_trigger_is_an_error() -> void`
- L269-272 `test_a_duplicate_effect_id_inside_a_skill_is_an_error() -> void`
- L277-283 `test_a_duplicate_effect_id_across_skills_is_a_warning() -> void` — Across skills it is only a warning: the ids are global bookkeeping, not a rule the runtime enforces.
- L286-289 `test_a_duplicate_order_in_the_same_trigger_is_a_warning() -> void`
- L292-295 `test_a_negative_order_is_an_error() -> void`
- L300-303 `test_a_divisor_below_one_is_an_error() -> void`
- L306-309 `test_a_negative_multiplier_is_an_error() -> void`
- L312-315 `test_a_value_cap_below_minus_one_is_an_error() -> void`
- L318-321 `test_a_zero_value_cap_is_a_warning() -> void`
- L324-327 `test_a_negative_target_count_is_an_error() -> void`
- L330-333 `test_an_oversized_target_count_is_a_warning() -> void`
- L338-341 `test_a_targeted_action_without_a_target_mode_is_an_error() -> void`
- L344-347 `test_a_pick_n_mode_without_a_count_is_an_error() -> void`
- L350-353 `test_a_count_the_target_mode_ignores_is_a_warning() -> void`
- L356-361 `test_a_card_action_without_a_card_count_is_an_error() -> void`
- L364-367 `test_a_card_action_ignoring_unit_targets_is_a_warning() -> void`
- L370-373 `test_apply_status_with_an_unknown_status_is_an_error() -> void`
- L376-379 `test_apply_status_with_an_empty_status_is_an_error() -> void`
- L382-385 `test_a_status_id_outside_apply_status_is_a_warning() -> void`
- L388-391 `test_negating_a_none_condition_is_a_warning() -> void`
- L394-397 `test_a_fixed_value_action_with_no_amount_is_a_warning() -> void`
- L400-403 `test_a_negative_fixed_amount_is_a_warning() -> void`
- L409-412 `test_cached_targeting_without_a_producer_is_a_warning() -> void` — `cached` reads a target a previous effect cached; without a producer it reads nothing.
- L415-418 `test_stored_value_without_a_producer_is_a_warning() -> void`
- L421-426 `test_an_unreferenced_skill_is_a_warning() -> void`
- L431-436 `test_an_enemy_skill_with_merged_effects_and_no_threshold_is_a_warning() -> void` — An enemy skill with merged effects and no threshold can never reach them: EnemyIntent marks the merge condition from the roll.
- L439-442 `test_an_ally_skill_with_a_threshold_is_a_warning() -> void`
- L445-448 `test_merged_mode_or_without_merged_effects_is_a_warning() -> void`
- L451-454 `test_a_merged_effect_without_a_description_is_a_warning() -> void`
- L457-460 `test_an_unknown_card_category_is_a_warning() -> void`
- L465-468 `test_max_hp_below_one_is_an_error() -> void`
- L471-474 `test_max_moxie_below_one_is_an_error() -> void`
- L478-481 `test_an_is_enemy_mismatch_is_an_error() -> void` — The file the unit lives in decides `is_enemy`, so a contradicting field is a bug.
- L486-489 `test_is_boss_on_an_ally_is_an_error() -> void` — `is_boss` publishes the gold rail, and an ally wearing it would read as an enemy forever, so the validator refuses it in allies.json instead of letting the bar…
- L492-498 `test_a_missing_is_enemy_is_a_warning() -> void`
- L501-504 `test_a_unit_referencing_an_unknown_skill_is_an_error() -> void`
- L507-510 `test_a_unit_with_no_usable_skill_is_an_error() -> void`
- L515-520 `test_a_unit_id_in_both_files_is_an_error() -> void` — The two files share one `units` registry in GameDatabase, so the same id in both silently drops one of them.
- L523-528 `test_a_non_snake_case_unit_id_is_a_warning() -> void`
- L533-536 `test_an_empty_wave_is_an_error() -> void`
- L539-546 `test_a_wave_without_an_enemies_key_is_an_error() -> void`
- L549-552 `test_a_wave_spawning_an_ally_is_an_error() -> void`
- L555-558 `test_a_wave_spawning_an_unknown_unit_is_an_error() -> void`
- L561-570 `test_a_wave_hp_override_below_one_is_an_error() -> void`
- L575-578 `test_a_wave_index_mismatch_is_a_warning() -> void` — DataLoader uses array order, so a mismatched index means the author's intent and the game's behaviour disagree.
- L583-586 `test_hand_size_below_one_is_an_error() -> void`
- L589-592 `test_an_empty_decklist_is_an_error() -> void`
- L595-598 `test_a_decklist_pair_with_the_wrong_arity_is_an_error() -> void`
- L601-604 `test_a_decklist_value_below_one_is_an_error() -> void`
- L607-610 `test_a_decklist_count_below_one_is_an_error() -> void`
- L613-616 `test_a_deck_smaller_than_a_starting_hand_is_a_warning() -> void`
- L619-622 `test_an_empty_dice_progression_is_an_error() -> void`
- L625-628 `test_a_dice_size_below_one_is_an_error() -> void`
- L631-634 `test_a_dice_progression_that_shrinks_is_a_warning() -> void`
- L637-640 `test_a_duplicate_starting_ally_is_an_error() -> void`
- L643-646 `test_an_enemy_as_a_starting_ally_is_an_error() -> void`
- L649-652 `test_an_unknown_starting_ally_is_an_error() -> void`
- L655-658 `test_an_unknown_wave_transition_mode_is_an_error() -> void`
- L714-719 `test_the_diagnostic_file_maps_a_message_to_its_repo_path() -> void`
- L723-727 `test_a_diagnostic_that_names_no_file_has_no_path() -> void` — A loader failure names no file, so it must not be attributed to one.
- L730-736 `test_the_diagnostic_line_locates_a_skill_and_its_effect() -> void`
- L739-748 `test_the_diagnostic_line_locates_a_unit_and_a_wave() -> void`
- L751-756 `test_the_diagnostic_line_locates_a_config_key() -> void`
- L759-771 `test_the_step_summary_reports_the_result_and_the_counts() -> void`

Private:
- L16-39 `_effect`
- L42-54 `_skill`
- L57-68 `_unit`
- L71-89 `_valid_bundle`
- L95-98 `_report`
- L101-102 `_errors`
- L105-106 `_warnings`
- L109-114 `_lines`
- L117-121 `_has`
- L124-129 `_with_skill`
- L132-137 `_with_ally`
- L140-144 `_with_config`
- L147-153 `_with_wave`
- L156-163 `_with_effect`
- L166-172 `_with_extra_effect`
- L663-678 `_skills_text`
- L682-689 `_units_text`
- L693-702 `_waves_text`
- L706-710 `_config_text`

Uses: GameDataValidator, GameDataValidatorRunner, ValidationReporter
Used by: —
Loads: res://Data/json/skills.json, res://Data/json/allies.json, res://Data/json/waves.json, res://Data/json/config.json

