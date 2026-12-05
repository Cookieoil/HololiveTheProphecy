class_name HotkeySettingsTest
extends GdUnitTestSuite
## Locks the keyboard-bindings model (Core/Input/HotkeySettings.gd) directly:
##   - the shipped defaults, the keycap labels and the keycap tooltip
##   - binding, unbinding and the conflict rule that takes a key over instead of
##     leaving a slot silently dead
##   - the reserved-key refusal (F1 is the tester palette, and a bind must not
##     strand it)
##   - key lookup from a real InputEventKey, including echo and release
##   - the per-slot quick-cast flags and the two bulk buttons behind them
##   - the JSON record: a round trip, a corrupt file, and a snapshot rollback
##
## Nothing here mounts a scene: the model is pure, which is exactly what lets the
## options window stay a thin view over it.

const TEMP_ROOT: String = "user://hotkey_test"
const BOARD: String = HotkeySettings.ACTION_END_TURN
const CARD_1: String = HotkeySettings.ACTION_CARD_1
const ALLY_1: String = HotkeySettings.ACTION_ALLY_1
const ALLY_2: String = HotkeySettings.ACTION_ALLY_2

var _temp_dir: String = ""
var _settings_path: String = ""


func before() -> void:
	_temp_dir = "%s/%s" % [TEMP_ROOT, TelemetrySchema.new_id()]


func after() -> void:
	_remove_tree(_temp_dir)
	_remove_tree(TEMP_ROOT)


func before_test() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_temp_dir))
	_settings_path = "%s/hotkeys_%s.json" % [_temp_dir, TelemetrySchema.new_id()]


func _remove_tree(path: String) -> void:
	var dir: DirAccess = DirAccess.open(path)
	if dir != null:
		for file_name: String in dir.get_files():
			dir.remove(file_name)
		for sub_name: String in dir.get_directories():
			_remove_tree(path + "/" + sub_name)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _write_file(text: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_temp_dir))
	var file: FileAccess = FileAccess.open(_settings_path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _new_settings() -> HotkeySettings:
	return HotkeySettings.new(_settings_path)


func _key_event(keycode: Key, pressed: bool = true, echo: bool = false) -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	event.pressed = pressed
	event.echo = echo
	return event


func test_the_shipped_bindings_are_the_ones_the_page_shows() -> void:
	var settings: HotkeySettings = _new_settings()
	assert_int(int(settings.get_key(ALLY_1))).is_equal(int(KEY_Q))
	assert_int(int(settings.get_key(ALLY_2))).is_equal(int(KEY_W))
	assert_int(int(settings.get_key(HotkeySettings.ACTION_ALLY_3))).is_equal(int(KEY_E))
	assert_int(int(settings.get_key(HotkeySettings.ACTION_CONVERT))).is_equal(int(KEY_D))
	assert_int(int(settings.get_key(BOARD))).is_equal(int(KEY_F))
	assert_int(int(settings.get_key(HotkeySettings.ACTION_SETTINGS))).is_equal(int(KEY_ESCAPE))
	assert_int(int(settings.get_key(HotkeySettings.ACTION_BAG))).is_equal(int(KEY_I))
	assert_int(int(settings.get_key(CARD_1))).is_equal(int(KEY_1))
	assert_int(int(settings.get_key(HotkeySettings.ACTION_CARD_7))).is_equal(int(KEY_7))
	assert_int(HotkeySettings.ACTIONS.size()).is_equal(14)
	assert_bool(settings.any_quick_cast()).is_false()
	assert_bool(settings.show_cast_indicator).is_true()
	assert_bool(settings.switch_card_on_press).is_true()


func test_a_keycap_label_is_the_digit_the_letter_or_a_short_name() -> void:
	assert_str(HotkeySettings.format_keycode(KEY_1)).is_equal("1")
	assert_str(HotkeySettings.format_keycode(KEY_Q)).is_equal("Q")
	assert_str(HotkeySettings.format_keycode(KEY_SPACE)).is_equal("Spc")
	assert_str(HotkeySettings.format_keycode(KEY_ESCAPE)).is_equal("Esc")
	assert_str(HotkeySettings.format_keycode(KEY_BACKSPACE)).is_equal("Bksp")
	assert_str(HotkeySettings.format_keycode(KEY_F1)).is_equal("F1")
	assert_str(HotkeySettings.format_keycode(KEY_NONE)).is_equal(HotkeySettings.UNBOUND_LABEL)


func test_a_conflicting_bind_takes_the_key_over_and_names_the_old_owner() -> void:
	var settings: HotkeySettings = _new_settings()
	var displaced: String = settings.bind_key(BOARD, KEY_Q)
	assert_str(displaced).is_equal(ALLY_1)
	assert_int(int(settings.get_key(BOARD))).is_equal(int(KEY_Q))
	# The old owner is unbound rather than left claiming a key it no longer gets.
	assert_bool(settings.is_bound(ALLY_1)).is_false()


func test_a_reserved_key_is_refused_and_changes_nothing() -> void:
	var settings: HotkeySettings = _new_settings()
	var displaced: String = settings.bind_key(BOARD, KEY_F1)
	assert_str(displaced).is_empty()
	assert_int(int(settings.get_key(BOARD))).is_equal(int(KEY_F))
	assert_bool(HotkeySettings.is_bindable(KEY_F1)).is_false()
	assert_bool(HotkeySettings.is_bindable(KEY_Q)).is_true()
	assert_bool(HotkeySettings.is_bindable(KEY_NONE)).is_false()


func test_unbinding_keeps_the_slot_without_a_key() -> void:
	var settings: HotkeySettings = _new_settings()
	settings.unbind(ALLY_2)
	assert_bool(settings.is_bound(ALLY_2)).is_false()
	assert_int(int(settings.get_key(ALLY_2))).is_equal(int(KEY_NONE))
	settings.bind_key(ALLY_1, KEY_NONE)
	assert_bool(settings.is_bound(ALLY_1)).is_false()


func test_a_pressed_key_resolves_to_its_action_and_echo_does_not() -> void:
	var settings: HotkeySettings = _new_settings()
	assert_str(settings.action_for_event(_key_event(KEY_Q))).is_equal(ALLY_1)
	assert_str(settings.action_for_event(_key_event(KEY_3))).is_equal(HotkeySettings.ACTION_CARD_3)
	assert_str(settings.action_for_event(_key_event(KEY_Q, false))).is_empty()
	assert_str(settings.action_for_event(_key_event(KEY_Q, true, true))).is_empty()
	assert_str(settings.action_for_event(_key_event(KEY_Z))).is_empty()
	assert_str(settings.action_for_event(null)).is_empty()

	settings.unbind(ALLY_1)
	assert_str(settings.action_for_event(_key_event(KEY_Q))).is_empty()


## A real keyboard does not send `KEY_1` for `Shift+1`: it sends `KEY_EXCLAM` with
## `physical_keycode = KEY_1`. Reading only `keycode` made the shift-merge chord work
## in a synthetic test and do nothing on real hardware.
func test_a_shifted_digit_resolves_through_its_physical_key() -> void:
	var settings: HotkeySettings = _new_settings()
	var shifted: InputEventKey = InputEventKey.new()
	shifted.keycode = KEY_EXCLAM
	shifted.physical_keycode = KEY_1
	shifted.pressed = true
	shifted.shift_pressed = true
	assert_str(settings.action_for_event(shifted)).is_equal(CARD_1)


func test_an_explicit_binding_wins_over_the_physical_fallback() -> void:
	var settings: HotkeySettings = _new_settings()
	settings.bind_key(BOARD, KEY_EXCLAM)
	var shifted: InputEventKey = InputEventKey.new()
	shifted.keycode = KEY_EXCLAM
	shifted.physical_keycode = KEY_1
	shifted.pressed = true
	shifted.shift_pressed = true
	assert_str(settings.action_for_event(shifted)).is_equal(BOARD)


func test_quick_cast_is_per_slot_and_every_listed_action_has_one() -> void:
	assert_int(HotkeySettings.CAST_ACTIONS.size()).is_equal(HotkeySettings.ACTIONS.size())
	var settings: HotkeySettings = _new_settings()
	settings.set_quick_cast(CARD_1, true)
	assert_bool(settings.is_quick_cast(CARD_1)).is_true()
	assert_bool(settings.is_quick_cast(HotkeySettings.ACTION_CARD_2)).is_false()
	assert_bool(settings.any_quick_cast()).is_true()
	# The options window draws a bolt under every keycap, so a turn action has one too.
	settings.set_quick_cast(BOARD, true)
	assert_bool(settings.is_quick_cast(BOARD)).is_true()
	assert_bool(HotkeySettings.has_quick_cast(BOARD)).is_true()
	assert_bool(HotkeySettings.has_quick_cast(ALLY_1)).is_true()

	settings.set_all_quick_cast(true)
	for action_id: String in HotkeySettings.CAST_ACTIONS:
		assert_bool(settings.is_quick_cast(action_id)).is_true()
	settings.set_all_quick_cast(false)
	assert_bool(settings.any_quick_cast()).is_false()


## A turn action's toggle is stored with the slot, but it must never reach the keycap tooltip:
## "Quick Cast: on" under End Turn would promise a second press the key never takes.
func test_a_turn_action_stores_its_toggle_without_claiming_a_cast_mode() -> void:
	var settings: HotkeySettings = _new_settings()
	settings.set_quick_cast(BOARD, true)
	assert_bool(settings.is_quick_cast(BOARD)).is_true()
	var tooltip: String = HotkeySettings.action_tooltip(BOARD, settings.get_key(BOARD), true)
	assert_bool(tooltip.contains("[F]")).is_true()
	assert_bool(tooltip.contains("Quick Cast")).is_false()

	var snapshot: Dictionary = settings.to_dict()
	settings.set_quick_cast(BOARD, false)
	settings.apply_dict(snapshot)
	assert_bool(settings.is_quick_cast(BOARD)).is_true()


func test_a_slot_action_id_round_trips_through_its_index() -> void:
	assert_str(HotkeySettings.slot_action(0, true)).is_equal(ALLY_1)
	assert_str(HotkeySettings.slot_action(2, true)).is_equal(HotkeySettings.ACTION_ALLY_3)
	assert_str(HotkeySettings.slot_action(6, false)).is_equal(HotkeySettings.ACTION_CARD_7)
	assert_str(HotkeySettings.slot_action(3, true)).is_empty()
	assert_str(HotkeySettings.slot_action(-1, false)).is_empty()
	assert_int(HotkeySettings.slot_of(ALLY_2)).is_equal(1)
	assert_int(HotkeySettings.slot_of(HotkeySettings.ACTION_CARD_5)).is_equal(4)
	assert_int(HotkeySettings.slot_of(BOARD)).is_equal(-1)


func test_the_keycap_tooltip_names_the_action_its_key_and_its_cast_mode() -> void:
	var tooltip: String = HotkeySettings.action_tooltip(CARD_1, KEY_1, true)
	assert_bool(tooltip.contains("Hand Slot 1")).is_true()
	assert_bool(tooltip.contains("[1]")).is_true()
	assert_bool(tooltip.contains("Quick Cast: on")).is_true()
	var unbound: String = HotkeySettings.action_tooltip(BOARD, KEY_NONE, false)
	assert_bool(unbound.contains(HotkeySettings.UNBOUND_TITLE)).is_true()
	# A turn action has no cast mode to report.
	assert_bool(unbound.contains("Quick Cast")).is_false()


func test_a_rebind_and_a_toggle_survive_a_save_and_a_reload() -> void:
	var settings: HotkeySettings = _new_settings()
	settings.bind_key(BOARD, KEY_SPACE)
	settings.set_quick_cast(CARD_1, true)
	settings.show_cast_indicator = false
	assert_bool(settings.save_to_path()).is_true()

	var reloaded: HotkeySettings = _new_settings()
	assert_int(int(reloaded.get_key(BOARD))).is_equal(int(KEY_SPACE))
	assert_bool(reloaded.is_quick_cast(CARD_1)).is_true()
	assert_bool(reloaded.show_cast_indicator).is_false()
	assert_bool(reloaded.switch_card_on_press).is_true()


func test_an_unbound_slot_stays_unbound_across_a_save_and_a_reload() -> void:
	var settings: HotkeySettings = _new_settings()
	settings.unbind(CARD_1)
	assert_bool(settings.save_to_path()).is_true()
	var reloaded: HotkeySettings = _new_settings()
	assert_bool(reloaded.is_bound(CARD_1)).is_false()


func test_a_snapshot_rolls_every_edit_back() -> void:
	var settings: HotkeySettings = _new_settings()
	var snapshot: Dictionary = settings.to_dict()
	settings.bind_key(CARD_1, KEY_Z)
	settings.set_all_quick_cast(true)
	settings.show_cast_indicator = false
	settings.switch_card_on_press = false

	settings.apply_dict(snapshot)
	assert_int(int(settings.get_key(CARD_1))).is_equal(int(KEY_1))
	assert_bool(settings.any_quick_cast()).is_false()
	assert_bool(settings.show_cast_indicator).is_true()
	assert_bool(settings.switch_card_on_press).is_true()


func test_a_partial_snapshot_keeps_everything_it_does_not_carry() -> void:
	var settings: HotkeySettings = _new_settings()
	settings.bind_key(CARD_1, KEY_Z)
	settings.apply_dict({"bindings": {BOARD: int(KEY_SPACE)}})
	assert_int(int(settings.get_key(BOARD))).is_equal(int(KEY_SPACE))
	assert_int(int(settings.get_key(CARD_1))).is_equal(int(KEY_Z))
	assert_bool(settings.show_cast_indicator).is_true()


func test_a_corrupt_file_leaves_the_shipped_bindings_alone() -> void:
	_write_file("{ this is not json")
	var settings: HotkeySettings = _new_settings()
	assert_int(int(settings.get_key(ALLY_1))).is_equal(int(KEY_Q))
	assert_int(int(settings.get_key(BOARD))).is_equal(int(KEY_F))

	_write_file("[]")
	var list_root: HotkeySettings = _new_settings()
	assert_int(int(list_root.get_key(BOARD))).is_equal(int(KEY_F))


func test_restore_defaults_puts_every_key_and_toggle_back() -> void:
	var settings: HotkeySettings = _new_settings()
	settings.bind_key(ALLY_1, KEY_Z)
	settings.set_all_quick_cast(true)
	settings.show_cast_indicator = false
	settings.switch_card_on_press = false

	settings.restore_defaults()
	assert_int(int(settings.get_key(ALLY_1))).is_equal(int(KEY_Q))
	assert_bool(settings.any_quick_cast()).is_false()
	assert_bool(settings.show_cast_indicator).is_true()
	assert_bool(settings.switch_card_on_press).is_true()
