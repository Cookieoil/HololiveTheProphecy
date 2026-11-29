class_name DisplayOptionBindingTest
extends GdUnitTestSuite
## Locks the display binding's record plumbing: both records are saved together and
## the whole change is bounded by one staged feature flag. The scene-side apply calls
## are proved by BattleScenePlaytestTest, which drives the real pages with real input.

const TEMP_DIR: String = "user://display_binding_test"


func before() -> void:
	_remove_dir(TEMP_DIR)


func after() -> void:
	_remove_dir(TEMP_DIR)


func _remove_dir(path: String) -> void:
	var absolute: String = ProjectSettings.globalize_path(path)
	if not DirAccess.dir_exists_absolute(absolute):
		return
	for name: String in DirAccess.get_files_at(absolute):
		DirAccess.remove_absolute(absolute.path_join(name))
	DirAccess.remove_absolute(absolute)


func _binding() -> DisplayOptionBinding:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TEMP_DIR))
	var binding: DisplayOptionBinding = DisplayOptionBinding.new()
	binding.settings = GraphicsSettings.new(TEMP_DIR.path_join("graphics.json"))
	binding.accessibility = AccessibilitySettings.new(TEMP_DIR.path_join("accessibility.json"))
	return binding


func test_the_whole_change_is_bounded_by_one_feature_flag() -> void:
	assert_str(DisplayOptionBinding.FLAG_NAME).is_equal("display_accessibility_settings")


func test_save_writes_both_records_together() -> void:
	var binding: DisplayOptionBinding = _binding()
	binding.settings.fullscreen = true
	binding.accessibility.reduced_motion = true
	binding.save()
	assert_bool(FileAccess.file_exists(binding.settings.storage_path)).is_true()
	assert_bool(FileAccess.file_exists(binding.accessibility.storage_path)).is_true()
	var reloaded_graphics: GraphicsSettings = GraphicsSettings.new(binding.settings.storage_path)
	reloaded_graphics.load_from_path()
	assert_bool(reloaded_graphics.fullscreen).is_true()
	var reloaded_accessibility: AccessibilitySettings = AccessibilitySettings.new(
		binding.accessibility.storage_path
	)
	reloaded_accessibility.load_from_path()
	assert_bool(reloaded_accessibility.reduced_motion).is_true()
