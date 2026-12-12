<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/GraphicsSettingsTest.gd` — `class_name GraphicsSettingsTest` extends `GdUnitTestSuite`

`281` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L77-84 `test_picking_an_aspect_keeps_the_resolution_in_that_ratios_list() -> void`
- L87-103 `test_the_steppers_wrap_in_both_directions() -> void`
- L106-119 `test_the_titles_read_the_way_the_page_shows_them() -> void`
- L122-132 `test_a_copy_is_detached_from_the_record_it_came_from() -> void`
- L135-155 `test_a_record_round_trips_through_the_file() -> void`
- L158-165 `test_a_corrupt_file_leaves_the_shipped_defaults_alone() -> void`
- L168-184 `test_a_hand_edited_file_cannot_describe_an_impossible_window() -> void`
- L190-195 `test_the_default_record_follows_the_primary_monitor() -> void` — The shipped default names the monitor the OS calls primary rather than index 0: a desktop enumerates its panels in no useful order, and the panel that happens t…
- L201-209 `test_the_primary_row_stores_the_primary_choice() -> void` — The row that opens the game on the monitor the OS calls primary stores "primary" rather than that monitor's number, so the choice survives the desktop being rea…
- L214-220 `test_picking_the_monitor_the_record_already_follows_is_not_a_change() -> void` — Picking the row the record already follows is not a move, so it must not raise the countdown that asks a player to judge a window which did not change.
- L223-236 `test_a_snapshot_rolls_every_edit_back() -> void`
- L241-254 `test_every_display_mode_field_is_a_change_that_has_to_be_confirmed() -> void` — The four fields the confirmation exists for, one at a time: each one can put the window somewhere the player cannot see or reach it, so each has to reach the co…
- L259-267 `test_a_rendering_option_is_not_a_display_mode_change() -> void` — Drawing options cannot hide the window - a wrong VSync, frame cap or MSAA level still leaves the picture - so they must not interrupt the player with a countdow…
- L273-279 `test_an_unplugged_monitor_does_not_read_as_a_move() -> void` — A record written on a two-monitor desktop still names monitor 2 after the second screen is unplugged. The page clamps its dropdown to the monitors that exist, s…

Private:
- L27-35 `_remove_tree`
- L38-39 `_new_settings`
- L42-46 `_write_file`

Uses: GraphicsSettings, TelemetrySchema
Used by: —
Loads: —

