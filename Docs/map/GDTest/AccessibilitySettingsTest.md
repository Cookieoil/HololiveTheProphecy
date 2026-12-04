<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/AccessibilitySettingsTest.gd` — `class_name AccessibilitySettingsTest` extends `GdUnitTestSuite`

`213` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the accessibility record and the static profile a leaf widget reads: the colour-blind table, the strength clamp, the UI-scale stepper, the JSON round-trip…

Constants:
- L7 `TEMP_ROOT: String = "user://accessibility_settings_test"`

State:
- L9 `_settings_path: String = ""`

Public API:
- L12-13 `before() -> void`
- L16-19 `after() -> void`
- L22-27 `before_test() -> void`
- L52-62 `test_the_shipped_defaults_change_nothing() -> void`
- L65-73 `test_a_correction_needs_both_a_mode_and_a_strength() -> void`
- L76-84 `test_each_mode_maps_to_the_shader_index_the_overlay_uploads() -> void`
- L87-98 `test_the_steppers_wrap_in_both_directions() -> void`
- L101-110 `test_the_titles_and_scale_read_the_way_the_page_shows_them() -> void`
- L113-118 `test_a_strength_outside_the_range_is_clamped() -> void`
- L121-129 `test_a_copy_is_detached_from_the_record_it_came_from() -> void`
- L132-149 `test_a_record_round_trips_through_the_file() -> void`
- L152-158 `test_a_corrupt_file_leaves_the_shipped_defaults_alone() -> void`
- L161-171 `test_a_hand_edited_file_cannot_name_a_mode_or_scale_that_does_not_exist() -> void`
- L174-184 `test_the_profile_mirrors_the_record_it_is_handed() -> void`
- L187-193 `test_the_profile_starts_at_the_shipped_behaviour() -> void`
- L196-202 `test_reduced_motion_shortens_a_tween_without_erasing_it() -> void`
- L207-212 `test_reduced_motion_removes_the_wait_before_an_animation() -> void` — A stagger is a wait, not a duration: a near-instant flight that still sat out the deal stagger would arrive as late as the full-length one. It is dropped to zer…

Private:
- L30-38 `_remove_tree`
- L41-42 `_new_settings`
- L45-49 `_write_file`

Uses: AccessibilityProfile, AccessibilitySettings, BattleSpeedProfile, TelemetrySchema
Used by: —
Loads: —

