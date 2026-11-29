<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/GameDataValidatorTest.gd` — `class_name GameDataValidatorTest` extends `GdUnitTestSuite`

`774` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks every rule the game-data gate enforces (Tools/validate_gameData.gd). The validator had no test of its own, so the only thing standing behind it was the ha…

Sections: Fixtures · Helpers · The anchor · Scalars and types · Effect structure · Effect numbers · Targeting, cards and statuses · Cross-effect and cross-file rules · (+4 more)

Public API:
- L181-185 `test_the_valid_bundle_is_clean() -> void` — If this fails, every "X is an error" assertion below it is meaningless: a bundle that is already dirty would satisfy them for the wrong reason.
- L190-199 `test_a_second_run_starts_from_a_clean_slate() -> void` — And the engine is idempotent: a second run over a dirty bundle must not accumulate the first run's diagnostics.
- L204-207 `test_a_boolean_where_a_number_belongs_is_an_error() -> void`
- L210-213 `test_a_fractional_number_is_an_error() -> void`
- L218-222 `test_a_numeric_string_is_a_warning_not_an_error() -> void` — A quoted number is almost always an authoring slip, but the value is usable, so it warns rather than blocks.
- L225-228 `test_an_unknown_key_is_a_warning() -> void`
- L231-236 `test_a_non_object_skill_entry_is_an_error() -> void`
- L239-242 `test_a_non_string_display_name_is_an_error() -> void`
- L249-257 `test_a_missing_required_effect_key_is_an_error() -> void` — DataLoader falls back to a default for a missing key, so an absent `action` would silently become `deal_damage` instead of failing.
- L260-263 `test_an_unknown_enum_value_is_an_error() -> void`
- L266-269 `test_an_invalid_trigger_is_an_error() -> void`
- L272-275 `test_a_duplicate_effect_id_inside_a_skill_is_an_error() -> void`
- L280-286 `test_a_duplicate_effect_id_across_skills_is_a_warning() -> void` — Across skills it is only a warning: the ids are global bookkeeping, not a rule the runtime enforces.
- L289-292 `test_a_duplicate_order_in_the_same_trigger_is_a_warning() -> void`
- L295-298 `test_a_negative_order_is_an_error() -> void`
- L303-306 `test_a_divisor_below_one_is_an_error() -> void`
- L309-312 `test_a_negative_multiplier_is_an_error() -> void`
- L315-318 `test_a_value_cap_below_minus_one_is_an_error() -> void`
- L321-324 `test_a_zero_value_cap_is_a_warning() -> void`
- L327-330 `test_a_negative_target_count_is_an_error() -> void`
- L333-336 `test_an_oversized_target_count_is_a_warning() -> void`
- L341-344 `test_a_targeted_action_without_a_target_mode_is_an_error() -> void`
- L347-350 `test_a_pick_n_mode_without_a_count_is_an_error() -> void`
- L353-356 `test_a_count_the_target_mode_ignores_is_a_warning() -> void`
- L359-364 `test_a_card_action_without_a_card_count_is_an_error() -> void`
- L367-370 `test_a_card_action_ignoring_unit_targets_is_a_warning() -> void`
- L373-376 `test_apply_status_with_an_unknown_status_is_an_error() -> void`
- L379-382 `test_apply_status_with_an_empty_status_is_an_error() -> void`
- L385-388 `test_a_status_id_outside_apply_status_is_a_warning() -> void`
- L391-394 `test_negating_a_none_condition_is_a_warning() -> void`
- L397-400 `test_a_fixed_value_action_with_no_amount_is_a_warning() -> void`
- L403-406 `test_a_negative_fixed_amount_is_a_warning() -> void`
- L412-415 `test_cached_targeting_without_a_producer_is_a_warning() -> void` — `cached` reads a target a previous effect cached; without a producer it reads nothing.
- L418-421 `test_stored_value_without_a_producer_is_a_warning() -> void`
- L424-429 `test_an_unreferenced_skill_is_a_warning() -> void`
- L434-439 `test_an_enemy_skill_with_merged_effects_and_no_threshold_is_a_warning() -> void` — An enemy skill with merged effects and no threshold can never reach them: EnemyIntent marks the merge condition from the roll.
- L442-445 `test_an_ally_skill_with_a_threshold_is_a_warning() -> void`
- L448-451 `test_merged_mode_or_without_merged_effects_is_a_warning() -> void`
- L454-457 `test_a_merged_effect_without_a_description_is_a_warning() -> void`
- L460-463 `test_an_unknown_card_category_is_a_warning() -> void`
- L468-471 `test_max_hp_below_one_is_an_error() -> void`
- L474-477 `test_max_moxie_below_one_is_an_error() -> void`
- L481-484 `test_an_is_enemy_mismatch_is_an_error() -> void` — The file the unit lives in decides `is_enemy`, so a contradicting field is a bug.
- L487-493 `test_a_missing_is_enemy_is_a_warning() -> void`
- L496-499 `test_a_unit_referencing_an_unknown_skill_is_an_error() -> void`
- L502-505 `test_a_unit_with_no_usable_skill_is_an_error() -> void`
- L510-515 `test_a_unit_id_in_both_files_is_an_error() -> void` — The two files share one `units` registry in GameDatabase, so the same id in both silently drops one of them.
- L518-523 `test_a_non_snake_case_unit_id_is_a_warning() -> void`
- L528-531 `test_an_empty_wave_is_an_error() -> void`
- L534-541 `test_a_wave_without_an_enemies_key_is_an_error() -> void`
- L544-547 `test_a_wave_spawning_an_ally_is_an_error() -> void`
- L550-553 `test_a_wave_spawning_an_unknown_unit_is_an_error() -> void`
- L556-565 `test_a_wave_hp_override_below_one_is_an_error() -> void`
- L570-573 `test_a_wave_index_mismatch_is_a_warning() -> void` — DataLoader uses array order, so a mismatched index means the author's intent and the game's behaviour disagree.
- L578-581 `test_hand_size_below_one_is_an_error() -> void`
- L584-587 `test_an_empty_decklist_is_an_error() -> void`
- L590-593 `test_a_decklist_pair_with_the_wrong_arity_is_an_error() -> void`
- L596-599 `test_a_decklist_value_below_one_is_an_error() -> void`
- L602-605 `test_a_decklist_count_below_one_is_an_error() -> void`
- L608-611 `test_a_deck_smaller_than_a_starting_hand_is_a_warning() -> void`
- L614-617 `test_an_empty_dice_progression_is_an_error() -> void`
- L620-623 `test_a_dice_size_below_one_is_an_error() -> void`
- L626-629 `test_a_dice_progression_that_shrinks_is_a_warning() -> void`
- L632-635 `test_a_duplicate_starting_ally_is_an_error() -> void`
- L638-641 `test_an_enemy_as_a_starting_ally_is_an_error() -> void`
- L644-647 `test_an_unknown_starting_ally_is_an_error() -> void`
- L650-653 `test_an_unknown_wave_transition_mode_is_an_error() -> void`
- L710-715 `test_the_diagnostic_file_maps_a_message_to_its_repo_path() -> void`
- L719-723 `test_a_diagnostic_that_names_no_file_has_no_path() -> void` — A loader failure names no file, so it must not be attributed to one.
- L726-735 `test_the_diagnostic_line_locates_a_skill_and_its_effect() -> void`
- L738-748 `test_the_diagnostic_line_locates_a_unit_and_a_wave() -> void`
- L751-757 `test_the_diagnostic_line_locates_a_config_key() -> void`
- L760-772 `test_the_step_summary_reports_the_result_and_the_counts() -> void`

Private:
- L16-39 `_effect`
- L44-56 `_skill`
- L59-70 `_unit`
- L73-91 `_valid_bundle`
- L97-100 `_report`
- L103-104 `_errors`
- L107-108 `_warnings`
- L111-116 `_lines`
- L119-123 `_has`
- L126-131 `_with_skill`
- L134-139 `_with_ally`
- L142-146 `_with_config`
- L149-155 `_with_wave`
- L158-165 `_with_effect`
- L168-174 `_with_extra_effect`
- L659-674 `_skills_text`
- L678-685 `_units_text`
- L689-698 `_waves_text`
- L702-706 `_config_text`

Uses: GameDataValidator, GameDataValidatorRunner, ValidationReporter
Used by: —
Loads: res://Data/json/skills.json, res://Data/json/allies.json, res://Data/json/waves.json, res://Data/json/config.json

