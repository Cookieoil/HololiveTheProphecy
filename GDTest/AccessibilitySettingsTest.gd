class_name AccessibilitySettingsTest
extends GdUnitTestSuite
## Locks the accessibility record and the static profile a leaf widget reads: the
## colour-blind table, the strength clamp, the UI-scale stepper, the JSON round-trip,
## and the near-instant duration reduced motion asks a tween to use.

const TEMP_ROOT: String = "user://accessibility_settings_test"

var _settings_path: String = ""


func before() -> void:
	_remove_tree(TEMP_ROOT)


func after() -> void:
	_remove_tree(TEMP_ROOT)
	AccessibilityProfile.reset()
	BattleSpeedProfile.reset()


func before_test() -> void:
	_remove_tree(TEMP_ROOT)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TEMP_ROOT))
	_settings_path = TEMP_ROOT.path_join(TelemetrySchema.new_id() + ".json")
	AccessibilityProfile.reset()
	BattleSpeedProfile.reset()


func _remove_tree(path: String) -> void:
	var global: String = ProjectSettings.globalize_path(path)
	if not DirAccess.dir_exists_absolute(global):
		return
	for entry_name: String in DirAccess.get_files_at(global):
		DirAccess.remove_absolute(global.path_join(entry_name))
	for entry_name: String in DirAccess.get_directories_at(global):
		_remove_tree(path.path_join(entry_name))
	DirAccess.remove_absolute(global)


func _new_settings() -> AccessibilitySettings:
	return AccessibilitySettings.new(_settings_path)


func _write_file(text: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TEMP_ROOT))
	var file: FileAccess = FileAccess.open(_settings_path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func test_the_shipped_defaults_change_nothing() -> void:
	var settings: AccessibilitySettings = _new_settings()
	assert_str(settings.colorblind_mode).is_equal(AccessibilitySettings.COLORBLIND_OFF)
	assert_float(settings.colorblind_intensity).is_equal(1.0)
	assert_int(settings.ui_scale_percent).is_equal(100)
	assert_bool(settings.reduced_motion).is_false()
	assert_bool(settings.reduce_flashes).is_false()
	assert_bool(settings.high_contrast_text).is_false()
	assert_bool(settings.colorblind_enabled()).is_false()
	assert_int(AccessibilitySettings.ALL_COLORBLIND_MODES.size()).is_equal(4)
	assert_int(AccessibilitySettings.SCALE_CHOICES.size()).is_equal(4)


func test_a_correction_needs_both_a_mode_and_a_strength() -> void:
	var settings: AccessibilitySettings = _new_settings()
	settings.colorblind_mode = AccessibilitySettings.COLORBLIND_PROTANOPIA
	assert_bool(settings.colorblind_enabled()).is_true()
	settings.colorblind_intensity = AccessibilitySettings.MIN_INTENSITY
	assert_bool(settings.colorblind_enabled()).is_false()
	settings.colorblind_intensity = 0.5
	settings.colorblind_mode = AccessibilitySettings.COLORBLIND_OFF
	assert_bool(settings.colorblind_enabled()).is_false()


func test_each_mode_maps_to_the_shader_index_the_overlay_uploads() -> void:
	var settings: AccessibilitySettings = _new_settings()
	assert_int(settings.shader_mode()).is_equal(AccessibilitySettings.SHADER_OFF)
	settings.colorblind_mode = AccessibilitySettings.COLORBLIND_PROTANOPIA
	assert_int(settings.shader_mode()).is_equal(AccessibilitySettings.SHADER_PROTANOPIA)
	settings.colorblind_mode = AccessibilitySettings.COLORBLIND_DEUTERANOPIA
	assert_int(settings.shader_mode()).is_equal(AccessibilitySettings.SHADER_DEUTERANOPIA)
	settings.colorblind_mode = AccessibilitySettings.COLORBLIND_TRITANOPIA
	assert_int(settings.shader_mode()).is_equal(AccessibilitySettings.SHADER_TRITANOPIA)


func test_the_steppers_wrap_in_both_directions() -> void:
	var settings: AccessibilitySettings = _new_settings()
	settings.colorblind_mode = AccessibilitySettings.COLORBLIND_OFF
	settings.cycle_colorblind(-1)
	assert_str(settings.colorblind_mode).is_equal(AccessibilitySettings.COLORBLIND_TRITANOPIA)
	settings.cycle_colorblind(1)
	assert_str(settings.colorblind_mode).is_equal(AccessibilitySettings.COLORBLIND_OFF)
	settings.ui_scale_percent = 100
	settings.cycle_scale(-1)
	assert_int(settings.ui_scale_percent).is_equal(150)
	settings.cycle_scale(1)
	assert_int(settings.ui_scale_percent).is_equal(100)


func test_the_titles_and_scale_read_the_way_the_page_shows_them() -> void:
	var settings: AccessibilitySettings = _new_settings()
	assert_str(settings.colorblind_title()).is_equal("Off")
	assert_str(settings.scale_title()).is_equal("100%")
	assert_float(settings.scale_factor()).is_equal(1.0)
	settings.colorblind_mode = AccessibilitySettings.COLORBLIND_DEUTERANOPIA
	settings.ui_scale_percent = 150
	assert_str(settings.colorblind_title()).is_equal("Deuteranopia")
	assert_str(settings.scale_title()).is_equal("150%")
	assert_float(settings.scale_factor()).is_equal(1.5)


func test_a_strength_outside_the_range_is_clamped() -> void:
	var settings: AccessibilitySettings = _new_settings()
	settings.apply_dict({"colorblind_intensity": 4.0})
	assert_float(settings.colorblind_intensity).is_equal(AccessibilitySettings.MAX_INTENSITY)
	settings.apply_dict({"colorblind_intensity": -2.0})
	assert_float(settings.colorblind_intensity).is_equal(AccessibilitySettings.MIN_INTENSITY)


func test_a_copy_is_detached_from_the_record_it_came_from() -> void:
	var settings: AccessibilitySettings = _new_settings()
	var copy: AccessibilitySettings = settings.copy()
	copy.colorblind_mode = AccessibilitySettings.COLORBLIND_PROTANOPIA
	copy.reduced_motion = true
	copy.ui_scale_percent = 130
	assert_str(settings.colorblind_mode).is_equal(AccessibilitySettings.COLORBLIND_OFF)
	assert_bool(settings.reduced_motion).is_false()
	assert_int(settings.ui_scale_percent).is_equal(100)


func test_a_record_round_trips_through_the_file() -> void:
	var settings: AccessibilitySettings = _new_settings()
	settings.colorblind_mode = AccessibilitySettings.COLORBLIND_TRITANOPIA
	settings.colorblind_intensity = 0.6
	settings.ui_scale_percent = 130
	settings.reduced_motion = true
	settings.reduce_flashes = true
	settings.high_contrast_text = true
	assert_bool(settings.save_to_path()).is_true()

	var reloaded: AccessibilitySettings = _new_settings()
	reloaded.load_from_path()
	assert_str(reloaded.colorblind_mode).is_equal(AccessibilitySettings.COLORBLIND_TRITANOPIA)
	assert_float(absf(reloaded.colorblind_intensity - 0.6)).is_less(0.001)
	assert_int(reloaded.ui_scale_percent).is_equal(130)
	assert_bool(reloaded.reduced_motion).is_true()
	assert_bool(reloaded.reduce_flashes).is_true()
	assert_bool(reloaded.high_contrast_text).is_true()


func test_a_corrupt_file_leaves_the_shipped_defaults_alone() -> void:
	_write_file("{ this is not json")
	var settings: AccessibilitySettings = _new_settings()
	settings.load_from_path()
	assert_str(settings.colorblind_mode).is_equal(AccessibilitySettings.COLORBLIND_OFF)
	assert_bool(settings.reduced_motion).is_false()
	assert_int(settings.ui_scale_percent).is_equal(100)


func test_a_hand_edited_file_cannot_name_a_mode_or_scale_that_does_not_exist() -> void:
	_write_file(JSON.stringify({
		"colorblind_mode": "achromatopsia",
		"ui_scale_percent": 40,
		"reduced_motion": "yes",
	}))
	var settings: AccessibilitySettings = _new_settings()
	settings.load_from_path()
	assert_str(settings.colorblind_mode).is_equal(AccessibilitySettings.COLORBLIND_OFF)
	assert_int(settings.ui_scale_percent).is_equal(100)
	assert_bool(settings.reduced_motion).is_false()


func test_the_profile_mirrors_the_record_it_is_handed() -> void:
	var settings: AccessibilitySettings = _new_settings()
	settings.reduced_motion = true
	settings.reduce_flashes = true
	settings.high_contrast_text = true
	settings.ui_scale_percent = 130
	AccessibilityProfile.apply(settings)
	assert_bool(AccessibilityProfile.reduced_motion).is_true()
	assert_bool(AccessibilityProfile.reduce_flashes).is_true()
	assert_bool(AccessibilityProfile.high_contrast_text).is_true()
	assert_float(AccessibilityProfile.ui_scale).is_equal(1.3)


func test_the_profile_starts_at_the_shipped_behaviour() -> void:
	AccessibilityProfile.reset()
	BattleSpeedProfile.reset()
	assert_bool(AccessibilityProfile.reduced_motion).is_false()
	assert_bool(AccessibilityProfile.reduce_flashes).is_false()
	assert_bool(AccessibilityProfile.high_contrast_text).is_false()
	assert_float(AccessibilityProfile.ui_scale).is_equal(1.0)


func test_reduced_motion_shortens_a_tween_without_erasing_it() -> void:
	AccessibilityProfile.reset()
	BattleSpeedProfile.reset()
	assert_float(AccessibilityProfile.motion_duration(0.4)).is_equal(0.4)
	AccessibilityProfile.reduced_motion = true
	assert_float(AccessibilityProfile.motion_duration(0.4)).is_equal(AccessibilityProfile.NEAR_INSTANT)
	assert_bool(AccessibilityProfile.motion_duration(0.4) > 0.0).is_true()


## A stagger is a wait, not a duration: a near-instant flight that still sat out the deal
## stagger would arrive as late as the full-length one. It is dropped to zero instead.
func test_reduced_motion_removes_the_wait_before_an_animation() -> void:
	AccessibilityProfile.reset()
	BattleSpeedProfile.reset()
	assert_float(AccessibilityProfile.motion_delay(0.068)).is_equal(0.068)
	AccessibilityProfile.reduced_motion = true
	assert_float(AccessibilityProfile.motion_delay(0.068)).is_equal(0.0)
