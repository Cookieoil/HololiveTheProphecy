<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/ControllerSettingsTest.gd` — `class_name ControllerSettingsTest` extends `GdUnitTestSuite`

`191` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the gamepad-bindings model (Core/Input/ControllerSettings.gd) directly: - the shipped defaults, the chip labels and the deadzone - binding, unbinding and…

Constants:
- L16 `TEMP_ROOT: String = "user://controller_test"`
- L17 `CONFIRM: String = ControllerSettings.ACTION_CONFIRM`
- L18 `CANCEL: String = ControllerSettings.ACTION_CANCEL`
- L19 `MERGE: String = ControllerSettings.ACTION_MERGE`
- L20 `NAV_LEFT: String = ControllerSettings.ACTION_NAV_LEFT`

State:
- L22 `_temp_dir: String = ""`
- L23 `_settings_path: String = ""`

Public API:
- L26-27 `before() -> void`
- L30-32 `after() -> void`
- L35-37 `before_test() -> void`
- L75-90 `test_the_shipped_bindings_are_the_ones_the_page_shows() -> void`
- L93-102 `test_a_chip_label_names_the_button_or_shows_the_dash() -> void`
- L105-110 `test_a_conflicting_bind_takes_the_button_over_and_names_the_old_owner() -> void`
- L113-118 `test_unbinding_keeps_the_action_without_a_button() -> void`
- L121-128 `test_button_lookup_ignores_a_release() -> void`
- L131-151 `test_the_left_stick_moves_the_cursor_only_past_the_deadzone() -> void`
- L154-164 `test_a_record_round_trips_through_the_file() -> void`
- L167-171 `test_a_corrupt_file_leaves_the_shipped_bindings_alone() -> void`
- L174-181 `test_a_snapshot_rolls_every_edit_back() -> void`
- L184-190 `test_a_deadzone_from_a_hand_edited_file_is_clamped() -> void`

Private:
- L40-47 `_remove_tree`
- L50-54 `_write_file`
- L57-58 `_new_settings`
- L61-65 `_button_event`
- L68-72 `_axis_event`

Uses: ControllerSettings, TelemetrySchema
Used by: —
Loads: —

