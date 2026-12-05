<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/HotkeySettingsTest.gd` — `class_name HotkeySettingsTest` extends `GdUnitTestSuite`

`289` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L70-84 `test_the_shipped_bindings_are_the_ones_the_page_shows() -> void`
- L87-94 `test_a_keycap_label_is_the_digit_the_letter_or_a_short_name() -> void`
- L97-103 `test_a_conflicting_bind_takes_the_key_over_and_names_the_old_owner() -> void`
- L106-113 `test_a_reserved_key_is_refused_and_changes_nothing() -> void`
- L116-122 `test_unbinding_keeps_the_slot_without_a_key() -> void`
- L125-135 `test_a_pressed_key_resolves_to_its_action_and_echo_does_not() -> void`
- L141-148 `test_a_shifted_digit_resolves_through_its_physical_key() -> void` — A real keyboard does not send `KEY_1` for `Shift+1`: it sends `KEY_EXCLAM` with `physical_keycode = KEY_1`. Reading only `keycode` made the shift-merge chord wo…
- L151-159 `test_an_explicit_binding_wins_over_the_physical_fallback() -> void`
- L162-179 `test_quick_cast_is_per_slot_and_every_listed_action_has_one() -> void`
- L184-195 `test_a_turn_action_stores_its_toggle_without_claiming_a_cast_mode() -> void` — A turn action's toggle is stored with the slot, but it must never reach the keycap tooltip: "Quick Cast: on" under End Turn would promise a second press the key…
- L198-206 `test_a_slot_action_id_round_trips_through_its_index() -> void`
- L209-217 `test_the_keycap_tooltip_names_the_action_its_key_and_its_cast_mode() -> void`
- L220-231 `test_a_rebind_and_a_toggle_survive_a_save_and_a_reload() -> void`
- L234-239 `test_an_unbound_slot_stays_unbound_across_a_save_and_a_reload() -> void`
- L242-254 `test_a_snapshot_rolls_every_edit_back() -> void`
- L257-263 `test_a_partial_snapshot_keeps_everything_it_does_not_carry() -> void`
- L266-274 `test_a_corrupt_file_leaves_the_shipped_bindings_alone() -> void`
- L277-288 `test_restore_defaults_puts_every_key_and_toggle_back() -> void`

Private:
- L40-47 `_remove_tree`
- L50-54 `_write_file`
- L57-58 `_new_settings`
- L61-67 `_key_event`

Uses: HotkeySettings, TelemetrySchema
Used by: —
Loads: —

