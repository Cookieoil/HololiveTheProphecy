<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/AccessibilitySettingsTest.gd` — `class_name AccessibilitySettingsTest` extends `GdUnitTestSuite`

`208` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the accessibility record and the static profile a leaf widget reads: the colour-blind table, the strength clamp, the UI-scale stepper, the JSON round-trip…

Constants:
- L7 `TEMP_ROOT: String = "user://accessibility_settings_test"`

State:
- L9 `_settings_path: String = ""`

Public API:
- L12-13 `before() -> void`
- L16-18 `after() -> void`
- L21-25 `before_test() -> void`
- L50-60 `test_the_shipped_defaults_change_nothing() -> void`
- L63-71 `test_a_correction_needs_both_a_mode_and_a_strength() -> void`
- L74-82 `test_each_mode_maps_to_the_shader_index_the_overlay_uploads() -> void`
- L85-96 `test_the_steppers_wrap_in_both_directions() -> void`
- L99-108 `test_the_titles_and_scale_read_the_way_the_page_shows_them() -> void`
- L111-116 `test_a_strength_outside_the_range_is_clamped() -> void`
- L119-127 `test_a_copy_is_detached_from_the_record_it_came_from() -> void`
- L130-147 `test_a_record_round_trips_through_the_file() -> void`
- L150-156 `test_a_corrupt_file_leaves_the_shipped_defaults_alone() -> void`
- L159-169 `test_a_hand_edited_file_cannot_name_a_mode_or_scale_that_does_not_exist() -> void`
- L172-182 `test_the_profile_mirrors_the_record_it_is_handed() -> void`
- L185-190 `test_the_profile_starts_at_the_shipped_behaviour() -> void`
- L193-198 `test_reduced_motion_shortens_a_tween_without_erasing_it() -> void`
- L203-207 `test_reduced_motion_removes_the_wait_before_an_animation() -> void` — A stagger is a wait, not a duration: a near-instant flight that still sat out the deal stagger would arrive as late as the full-length one. It is dropped to zer…

Private:
- L28-36 `_remove_tree`
- L39-40 `_new_settings`
- L43-47 `_write_file`

Uses: AccessibilityProfile, AccessibilitySettings, TelemetrySchema
Used by: —
Loads: —

