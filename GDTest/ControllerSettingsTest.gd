class_name ControllerSettingsTest
extends GdUnitTestSuite
## Locks the gamepad-bindings model (Core/Input/ControllerSettings.gd) directly:
##   - the shipped defaults, the chip labels and the deadzone
##   - binding, unbinding and the conflict rule that takes a button over instead of
##     leaving a battle action silently dead
##   - the refusal of the Steam overlay's Guide button
##   - button lookup from a real InputEventJoypadButton, including release
##   - the left stick's four directions and the deadzone that keeps a resting stick
##     from drifting the cursor
##   - the JSON record: a round trip, a corrupt file, and a snapshot rollback
##
## Nothing here mounts a scene: the model is pure, which is exactly what lets the
## options window stay a thin view over it.

const TEMP_ROOT: String = "user://controller_test"
const CONFIRM: String = ControllerSettings.ACTION_CONFIRM
const CANCEL: String = ControllerSettings.ACTION_CANCEL
const MERGE: String = ControllerSettings.ACTION_MERGE
const NAV_LEFT: String = ControllerSettings.ACTION_NAV_LEFT

var _temp_dir: String = ""
var _settings_path: String = ""


func before() -> void:
	_temp_dir = "%s/%s" % [TEMP_ROOT, TelemetrySchema.new_id()]


func after() -> void:
	_remove_tree(_temp_dir)
	_remove_tree(TEMP_ROOT)


func before_test() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_temp_dir))
	_settings_path = "%s/controller_%s.json" % [_temp_dir, TelemetrySchema.new_id()]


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


func _new_settings() -> ControllerSettings:
	return ControllerSettings.new(_settings_path)


func _button_event(button: JoyButton, pressed: bool = true) -> InputEventJoypadButton:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	return event


func _axis_event(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	return event


func test_the_shipped_bindings_are_the_ones_the_page_shows() -> void:
	var settings: ControllerSettings = _new_settings()
	assert_int(int(settings.get_button(CONFIRM))).is_equal(int(JOY_BUTTON_A))
	assert_int(int(settings.get_button(CANCEL))).is_equal(int(JOY_BUTTON_B))
	assert_int(int(settings.get_button(MERGE))).is_equal(int(JOY_BUTTON_X))
	assert_int(int(settings.get_button(ControllerSettings.ACTION_ULTIMATE))).is_equal(int(JOY_BUTTON_Y))
	assert_int(int(settings.get_button(
		ControllerSettings.ACTION_END_TURN
	))).is_equal(int(JOY_BUTTON_RIGHT_SHOULDER))
	assert_int(int(settings.get_button(
		ControllerSettings.ACTION_SETTINGS
	))).is_equal(int(JOY_BUTTON_START))
	assert_int(ControllerSettings.ACTIONS.size()).is_equal(11)
	assert_int(ControllerSettings.NAVIGATION_ACTIONS.size()).is_equal(4)
	assert_bool(settings.controller_enabled).is_true()
	assert_float(settings.stick_deadzone).is_equal(ControllerSettings.DEFAULT_DEADZONE)


func test_a_chip_label_names_the_button_or_shows_the_dash() -> void:
	assert_str(ControllerSettings.format_button(JOY_BUTTON_A)).is_equal("A")
	assert_str(ControllerSettings.format_button(JOY_BUTTON_X)).is_equal("X")
	assert_str(ControllerSettings.format_button(JOY_BUTTON_LEFT_SHOULDER)).is_equal("LB")
	assert_str(ControllerSettings.format_button(JOY_BUTTON_DPAD_UP)).is_equal("D-Up")
	assert_str(ControllerSettings.format_button(
		JOY_BUTTON_INVALID
	)).is_equal(ControllerSettings.UNBOUND_LABEL)
	assert_bool(ControllerSettings.is_bindable(JOY_BUTTON_GUIDE)).is_false()
	assert_bool(ControllerSettings.is_bindable(JOY_BUTTON_A)).is_true()


func test_a_conflicting_bind_takes_the_button_over_and_names_the_old_owner() -> void:
	var settings: ControllerSettings = _new_settings()
	var displaced: String = settings.bind_button(CANCEL, JOY_BUTTON_A)
	assert_str(displaced).is_equal(CONFIRM)
	assert_int(int(settings.get_button(CANCEL))).is_equal(int(JOY_BUTTON_A))
	assert_bool(settings.is_bound(CONFIRM)).is_false()


func test_unbinding_keeps_the_action_without_a_button() -> void:
	var settings: ControllerSettings = _new_settings()
	settings.unbind(MERGE)
	assert_bool(settings.is_bound(MERGE)).is_false()
	assert_int(int(settings.get_button(MERGE))).is_equal(int(JOY_BUTTON_INVALID))
	assert_str(settings.action_for_button(JOY_BUTTON_X)).is_empty()


func test_button_lookup_ignores_a_release() -> void:
	var settings: ControllerSettings = _new_settings()
	assert_str(settings.action_for_event(_button_event(JOY_BUTTON_A))).is_equal(CONFIRM)
	assert_str(settings.action_for_event(_button_event(JOY_BUTTON_A, false))).is_empty()
	assert_str(settings.action_for_button(JOY_BUTTON_INVALID)).is_empty()
	assert_str(settings.action_for_button(JOY_BUTTON_Y)).is_equal(
		ControllerSettings.ACTION_ULTIMATE
	)


func test_the_left_stick_moves_the_cursor_only_past_the_deadzone() -> void:
	var settings: ControllerSettings = _new_settings()
	var limit: float = settings.stick_deadzone
	assert_str(settings.nav_action_for_axis(_axis_event(JOY_AXIS_LEFT_X, -limit))).is_equal(
		NAV_LEFT
	)
	assert_str(settings.nav_action_for_axis(_axis_event(JOY_AXIS_LEFT_X, limit))).is_equal(
		ControllerSettings.ACTION_NAV_RIGHT
	)
	assert_str(settings.nav_action_for_axis(_axis_event(JOY_AXIS_LEFT_Y, -limit))).is_equal(
		ControllerSettings.ACTION_NAV_UP
	)
	assert_str(settings.nav_action_for_axis(_axis_event(JOY_AXIS_LEFT_Y, limit))).is_equal(
		ControllerSettings.ACTION_NAV_DOWN
	)
	assert_str(settings.nav_action_for_axis(
		_axis_event(JOY_AXIS_LEFT_X, limit * 0.5)
	)).is_empty()
	assert_str(settings.nav_action_for_axis(
		_axis_event(JOY_AXIS_TRIGGER_RIGHT, limit)
	)).is_empty()


func test_a_record_round_trips_through_the_file() -> void:
	var settings: ControllerSettings = _new_settings()
	settings.bind_button(CONFIRM, JOY_BUTTON_BACK)
	settings.controller_enabled = false
	settings.stick_deadzone = 0.7
	assert_bool(settings.save_to_path()).is_true()

	var reloaded: ControllerSettings = _new_settings()
	assert_int(int(reloaded.get_button(CONFIRM))).is_equal(int(JOY_BUTTON_BACK))
	assert_bool(reloaded.controller_enabled).is_false()
	assert_float(absf(reloaded.stick_deadzone - 0.7)).is_less(0.001)


func test_a_corrupt_file_leaves_the_shipped_bindings_alone() -> void:
	_write_file("{ this is not json")
	var settings: ControllerSettings = _new_settings()
	assert_int(int(settings.get_button(CONFIRM))).is_equal(int(JOY_BUTTON_A))
	assert_bool(settings.controller_enabled).is_true()


func test_a_snapshot_rolls_every_edit_back() -> void:
	var settings: ControllerSettings = _new_settings()
	var snapshot: Dictionary = settings.to_dict()
	settings.bind_button(CONFIRM, JOY_BUTTON_BACK)
	settings.controller_enabled = false
	settings.apply_dict(snapshot)
	assert_int(int(settings.get_button(CONFIRM))).is_equal(int(JOY_BUTTON_A))
	assert_bool(settings.controller_enabled).is_true()


func test_a_deadzone_from_a_hand_edited_file_is_clamped() -> void:
	_write_file('{"stick_deadzone": 0.0, "controller_enabled": 1}')
	var settings: ControllerSettings = _new_settings()
	settings.load_from_path()
	assert_float(settings.stick_deadzone).is_equal(ControllerSettings.MIN_DEADZONE)
	assert_bool(settings.controller_enabled).is_true()
	assert_float(ControllerSettings.clamp_deadzone(9.0)).is_equal(ControllerSettings.MAX_DEADZONE)
