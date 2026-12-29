class_name SettingsStorageTest
extends GdUnitTestSuite
## Locks the shared settings file contract: schema-versioned write, read back, missing file
## and corrupt payload.

#region Constants
const TEMP_ROOT: String = "user://settings_storage_test"
#endregion

#region Private Variables
var _temp_dir: String = ""
var _settings_path: String = ""
#endregion

#region Lifecycle Methods
func before() -> void:
	_temp_dir = "%s/%s" % [TEMP_ROOT, TelemetrySchema.new_id()]


func after() -> void:
	_remove_tree(_temp_dir)
	_remove_tree(TEMP_ROOT)


func before_test() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_temp_dir))
	_settings_path = "%s/settings_%s.json" % [_temp_dir, TelemetrySchema.new_id()]
#endregion

#region Helpers
func _remove_tree(path: String) -> void:
	var dir: DirAccess = DirAccess.open(path)
	if dir != null:
		for file_name: String in dir.get_files():
			dir.remove(file_name)
		for sub_name: String in dir.get_directories():
			_remove_tree(path + "/" + sub_name)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _write_text(target: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(target, FileAccess.WRITE)
	file.store_string(text)
	file.close()
#endregion

#region Contracts
func test_write_adds_schema_version_without_mutating_the_source() -> void:
	var source: Dictionary = {"hand_size": 7, "muted": false}

	assert_bool(SettingsStorage.write_schema_json(_settings_path, source, 3)).is_true()
	assert_bool(source.has("schema_version")).is_false()
	var raw: Variant = SettingsStorage.read_json(_settings_path)
	assert_bool(raw is Dictionary).is_true()
	var parsed: Dictionary = raw
	assert_int(JsonCoerce.to_int(parsed["schema_version"])).is_equal(3)
	assert_int(JsonCoerce.to_int(parsed["hand_size"])).is_equal(7)
	assert_bool(JsonCoerce.to_bool(parsed["muted"], true)).is_false()


func test_write_schema_json_returns_false_when_the_target_cannot_be_opened() -> void:
	var missing_dir: String = "%s/missing/settings.json" % _temp_dir
	assert_bool(SettingsStorage.write_schema_json(missing_dir, {"hand_size": 7}, 1)).is_false()


func test_read_json_returns_null_for_a_missing_file() -> void:
	assert_object(SettingsStorage.read_json(_settings_path)).is_null()


func test_read_json_returns_null_for_corrupt_text() -> void:
	_write_text(_settings_path, "{not json")
	assert_object(SettingsStorage.read_json(_settings_path)).is_null()
#endregion
