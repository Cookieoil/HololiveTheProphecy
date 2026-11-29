<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/HotkeySettingsTest.gd` — `class_name HotkeySettingsTest` extends `GdUnitTestSuite`

`247` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the keyboard-bindings model (Core/Input/HotkeySettings.gd) directly: - the shipped defaults, the keycap labels and the keycap tooltip - binding, unbinding…

Constants:
- L16 `TEMP_ROOT: String = "user://hotkey_test"`
- L17 `BOARD: String = HotkeySettings.ACTION_END_TURN`
- L18 `CARD_1: String = HotkeySettings.ACTION_CARD_1`
- L19 `ALLY_1: String = HotkeySettings.ACTION_ALLY_1`
- L20 `ALLY_2: String = HotkeySettings.ACTION_ALLY_2`

State:
- L22 `_temp_dir: String = ""`
- L23 `_settings_path: String = ""`

Public API:
- L26-27 `before() -> void`
- L30-32 `after() -> void`
- L35-37 `before_test() -> void`
- L70-83 `test_the_shipped_bindings_are_the_ones_the_page_shows() -> void`
- L86-93 `test_a_keycap_label_is_the_digit_the_letter_or_a_short_name() -> void`
- L96-102 `test_a_conflicting_bind_takes_the_key_over_and_names_the_old_owner() -> void`
- L105-112 `test_a_reserved_key_is_refused_and_changes_nothing() -> void`
- L115-121 `test_unbinding_keeps_the_slot_without_a_key() -> void`
- L124-134 `test_a_pressed_key_resolves_to_its_action_and_echo_does_not() -> void`
- L137-153 `test_quick_cast_is_per_slot_and_only_the_cast_slots_have_one() -> void`
- L156-164 `test_a_slot_action_id_round_trips_through_its_index() -> void`
- L167-175 `test_the_keycap_tooltip_names_the_action_its_key_and_its_cast_mode() -> void`
- L178-189 `test_a_rebind_and_a_toggle_survive_a_save_and_a_reload() -> void`
- L192-197 `test_an_unbound_slot_stays_unbound_across_a_save_and_a_reload() -> void`
- L200-212 `test_a_snapshot_rolls_every_edit_back() -> void`
- L215-221 `test_a_partial_snapshot_keeps_everything_it_does_not_carry() -> void`
- L224-232 `test_a_corrupt_file_leaves_the_shipped_bindings_alone() -> void`
- L235-246 `test_restore_defaults_puts_every_key_and_toggle_back() -> void`

Private:
- L40-47 `_remove_tree`
- L50-54 `_write_file`
- L57-58 `_new_settings`
- L61-67 `_key_event`

Uses: HotkeySettings, TelemetrySchema
Used by: —
Loads: —

