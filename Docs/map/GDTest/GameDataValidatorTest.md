<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/GameDataValidatorTest.gd` — `class_name GameDataValidatorTest` extends `GdUnitTestSuite`

`804` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks every rule the game-data gate enforces (Tools/validate_gameData.gd). The validator had no test of its own, so the only thing standing behind it was the ha…

Sections: Fixtures · Helpers · The anchor · Scalars and types · Effect structure · Effect numbers · Targeting, cards and statuses · Cross-effect and cross-file rules · (+4 more)

Public API:
- L183-187 `test_the_valid_bundle_is_clean() -> void` — If this fails, every "X is an error" assertion below it is meaningless: a bundle that is already dirty would satisfy them for the wrong reason.
- L192-200 `test_a_second_run_starts_from_a_clean_slate() -> void` — And the engine is idempotent: a second run over a dirty bundle must not accumulate the first run's diagnostics.
- L205-208 `test_a_boolean_where_a_number_belongs_is_an_error() -> void`
- L211-214 `test_a_fractional_number_is_an_error() -> void`
- L219-223 `test_a_numeric_string_is_a_warning_not_an_error() -> void` — A quoted number is almost always an authoring slip, but the value is usable, so it warns rather than blocks.
- L226-229 `test_an_unknown_key_is_a_warning() -> void`
- L232-237 `test_a_non_object_skill_entry_is_an_error() -> void`
- L240-243 `test_a_non_string_display_name_is_an_error() -> void`
- L250-258 `test_a_missing_required_effect_key_is_an_error() -> void` — DataLoader falls back to a default for a missing key, so an absent `action` would silently become `deal_damage` instead of failing.
- L261-264 `test_an_unknown_enum_value_is_an_error() -> void`
- L267-270 `test_an_invalid_trigger_is_an_error() -> void`
- L273-276 `test_a_duplicate_effect_id_inside_a_skill_is_an_error() -> void`
- L281-287 `test_a_duplicate_effect_id_across_skills_is_a_warning() -> void` — Across skills it is only a warning: the ids are global bookkeeping, not a rule the runtime enforces.
- L290-293 `test_a_duplicate_order_in_the_same_trigger_is_a_warning() -> void`
- L296-299 `test_a_negative_order_is_an_error() -> void`
- L304-307 `test_a_divisor_below_one_is_an_error() -> void`
- L310-313 `test_a_negative_multiplier_is_an_error() -> void`
- L316-319 `test_a_value_cap_below_minus_one_is_an_error() -> void`
- L322-325 `test_a_zero_value_cap_is_a_warning() -> void`
- L328-331 `test_a_negative_target_count_is_an_error() -> void`
- L334-337 `test_an_oversized_target_count_is_a_warning() -> void`
- L342-345 `test_a_targeted_action_without_a_target_mode_is_an_error() -> void`
- L348-351 `test_a_pick_n_mode_without_a_count_is_an_error() -> void`
- L354-357 `test_a_count_the_target_mode_ignores_is_a_warning() -> void`
- L360-365 `test_a_card_action_without_a_card_count_is_an_error() -> void`
- L368-371 `test_a_card_action_ignoring_unit_targets_is_a_warning() -> void`
- L374-377 `test_apply_status_with_an_unknown_status_is_an_error() -> void`
- L382-386 `test_a_status_carried_by_the_bundle_is_accepted() -> void` — A bundle that carries its own status table is judged against it: a fixture or a content pack can name a status that statuses.json on disk does not.
- L391-395 `test_a_status_only_on_disk_is_unknown_to_a_bundle_with_its_own_table() -> void` — The converse: once a bundle declares a status table, a status that only exists on disk is unknown to it - the bundle, not the catalog, is the source of truth fo…
- L400-404 `test_an_explicit_empty_status_table_makes_every_status_unknown() -> void` — An explicit empty table is still a table: declaring one means no status exists, and the catalog on disk must not leak in behind it.
- L407-410 `test_apply_status_with_an_empty_status_is_an_error() -> void`
- L413-416 `test_a_status_id_outside_apply_status_is_a_warning() -> void`
- L419-422 `test_negating_a_none_condition_is_a_warning() -> void`
- L425-428 `test_a_fixed_value_action_with_no_amount_is_a_warning() -> void`
- L431-434 `test_a_negative_fixed_amount_is_a_warning() -> void`
- L440-443 `test_cached_targeting_without_a_producer_is_a_warning() -> void` — `cached` reads a target a previous effect cached; without a producer it reads nothing.
- L446-449 `test_stored_value_without_a_producer_is_a_warning() -> void`
- L452-457 `test_an_unreferenced_skill_is_a_warning() -> void`
- L462-467 `test_an_enemy_skill_with_merged_effects_and_no_threshold_is_a_warning() -> void` — An enemy skill with merged effects and no threshold can never reach them: EnemyIntent marks the merge condition from the roll.
- L470-473 `test_an_ally_skill_with_a_threshold_is_a_warning() -> void`
- L476-479 `test_merged_mode_or_without_merged_effects_is_a_warning() -> void`
- L482-485 `test_a_merged_effect_without_a_description_is_a_warning() -> void`
- L488-491 `test_an_unknown_card_category_is_a_warning() -> void`
- L496-499 `test_max_hp_below_one_is_an_error() -> void`
- L502-505 `test_max_moxie_below_one_is_an_error() -> void`
- L509-512 `test_an_is_enemy_mismatch_is_an_error() -> void` — The file the unit lives in decides `is_enemy`, so a contradicting field is a bug.
- L517-520 `test_is_boss_on_an_ally_is_an_error() -> void` — `is_boss` publishes the gold rail, and an ally wearing it would read as an enemy forever, so the validator refuses it in allies.json instead of letting the bar…
- L523-529 `test_a_missing_is_enemy_is_a_warning() -> void`
- L532-535 `test_a_unit_referencing_an_unknown_skill_is_an_error() -> void`
- L538-541 `test_a_unit_with_no_usable_skill_is_an_error() -> void`
- L546-551 `test_a_unit_id_in_both_files_is_an_error() -> void` — The two files share one `units` registry in GameDatabase, so the same id in both silently drops one of them.
- L554-559 `test_a_non_snake_case_unit_id_is_a_warning() -> void`
- L564-567 `test_an_empty_wave_is_an_error() -> void`
- L570-577 `test_a_wave_without_an_enemies_key_is_an_error() -> void`
- L580-583 `test_a_wave_spawning_an_ally_is_an_error() -> void`
- L586-589 `test_a_wave_spawning_an_unknown_unit_is_an_error() -> void`
- L592-601 `test_a_wave_hp_override_below_one_is_an_error() -> void`
- L606-609 `test_a_wave_index_mismatch_is_a_warning() -> void` — DataLoader uses array order, so a mismatched index means the author's intent and the game's behaviour disagree.
- L614-617 `test_hand_size_below_one_is_an_error() -> void`
- L620-623 `test_an_empty_decklist_is_an_error() -> void`
- L626-629 `test_a_decklist_pair_with_the_wrong_arity_is_an_error() -> void`
- L632-635 `test_a_decklist_value_below_one_is_an_error() -> void`
- L638-641 `test_a_decklist_count_below_one_is_an_error() -> void`
- L644-647 `test_a_deck_smaller_than_a_starting_hand_is_a_warning() -> void`
- L650-653 `test_an_empty_dice_progression_is_an_error() -> void`
- L656-659 `test_a_dice_size_below_one_is_an_error() -> void`
- L662-665 `test_a_dice_progression_that_shrinks_is_a_warning() -> void`
- L668-671 `test_a_duplicate_starting_ally_is_an_error() -> void`
- L674-677 `test_an_enemy_as_a_starting_ally_is_an_error() -> void`
- L680-683 `test_an_unknown_starting_ally_is_an_error() -> void`
- L686-689 `test_an_unknown_wave_transition_mode_is_an_error() -> void`
- L745-750 `test_the_diagnostic_file_maps_a_message_to_its_repo_path() -> void`
- L754-758 `test_a_diagnostic_that_names_no_file_has_no_path() -> void` — A loader failure names no file, so it must not be attributed to one.
- L761-767 `test_the_diagnostic_line_locates_a_skill_and_its_effect() -> void`
- L770-779 `test_the_diagnostic_line_locates_a_unit_and_a_wave() -> void`
- L782-787 `test_the_diagnostic_line_locates_a_config_key() -> void`
- L790-802 `test_the_step_summary_reports_the_result_and_the_counts() -> void`

Private:
- L16-17 `_status_entry`
- L20-43 `_effect`
- L46-58 `_skill`
- L61-72 `_unit`
- L75-93 `_valid_bundle`
- L99-102 `_report`
- L105-106 `_errors`
- L109-110 `_warnings`
- L113-118 `_lines`
- L121-125 `_has`
- L128-133 `_with_skill`
- L136-141 `_with_ally`
- L144-148 `_with_config`
- L151-157 `_with_wave`
- L160-167 `_with_effect`
- L170-176 `_with_extra_effect`
- L694-709 `_skills_text`
- L713-720 `_units_text`
- L724-733 `_waves_text`
- L737-741 `_config_text`

Uses: GameDataValidator, GameDataValidatorRunner, StatusRegistry, ValidationReporter
Used by: —
Loads: res://Data/json/skills.json, res://Data/json/allies.json, res://Data/json/waves.json, res://Data/json/config.json

