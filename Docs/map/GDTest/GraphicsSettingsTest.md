<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/GraphicsSettingsTest.gd` — `class_name GraphicsSettingsTest` extends `GdUnitTestSuite`

`202` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the display record: the shipped defaults, the resolution table every aspect ratio offers, the stepper maths that must wrap instead of running off the end,…

Constants:
- L8 `TEMP_ROOT: String = "user://graphics_settings_test"`

State:
- L10 `_settings_path: String = ""`

Public API:
- L13-14 `before() -> void`
- L17-18 `after() -> void`
- L21-24 `before_test() -> void`
- L49-61 `test_the_shipped_defaults_are_the_ones_the_page_shows() -> void`
- L64-74 `test_every_aspect_ratio_offers_at_least_one_windowed_resolution() -> void`
- L77-85 `test_picking_an_aspect_keeps_the_resolution_in_that_ratios_list() -> void`
- L88-104 `test_the_steppers_wrap_in_both_directions() -> void`
- L107-120 `test_the_titles_read_the_way_the_page_shows_them() -> void`
- L123-133 `test_a_copy_is_detached_from_the_record_it_came_from() -> void`
- L136-156 `test_a_record_round_trips_through_the_file() -> void`
- L159-166 `test_a_corrupt_file_leaves_the_shipped_defaults_alone() -> void`
- L169-185 `test_a_hand_edited_file_cannot_describe_an_impossible_window() -> void`
- L188-201 `test_a_snapshot_rolls_every_edit_back() -> void`

Private:
- L27-35 `_remove_tree`
- L38-39 `_new_settings`
- L42-46 `_write_file`

Uses: GraphicsSettings, TelemetrySchema
Used by: —
Loads: —

