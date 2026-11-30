class_name DisplayOptionBindingTest
extends GdUnitTestSuite
## Locks the display binding: both records are saved together, the whole change is bounded by
## one staged feature flag, and the window calls a monitor move makes are sent in an order a
## real machine survives. The pages themselves are proved by BattleScenePlaytestTest, which
## drives them with real input.


## Test double that records the window calls a monitor move makes, and pretends to have as
## many monitors as a test needs. A headless runner has one screen and never leaves windowed
## mode, so overriding these primitives is the only way to see the sequence at all.
class RecordingWindowBackend extends DisplayWindowBackend:
	var calls: PackedStringArray = PackedStringArray()
	var monitors: Array[Rect2i] = []
	var fullscreen_now: bool = false
	var screen_now: int = 0
	var headless: bool = false

	func is_headless() -> bool:
		return headless

	func screen_count() -> int:
		return maxi(monitors.size(), 1)

	func usable_rects() -> Array[Rect2i]:
		return monitors

	func current_screen() -> int:
		return screen_now

	func is_fullscreen() -> bool:
		return fullscreen_now

	func set_mode(fullscreen: bool) -> void:
		calls.append("mode:fullscreen" if fullscreen else "mode:windowed")

	func set_screen(screen: int) -> void:
		calls.append("screen:%d" % screen)
		screen_now = screen

	func set_size(size: Vector2i) -> void:
		calls.append("size:%dx%d" % [size.x, size.y])

	func set_position(position: Vector2i) -> void:
		calls.append("position:%d,%d" % [position.x, position.y])

	func set_resizable(resizable: bool) -> void:
		calls.append("resizable:%s" % resizable)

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


func _two_monitors() -> RecordingWindowBackend:
	var backend: RecordingWindowBackend = RecordingWindowBackend.new()
	backend.monitors.append(Rect2i(0, 0, 1920, 1080))
	backend.monitors.append(Rect2i(1920, 0, 1280, 720))
	return backend


func _laptop() -> RecordingWindowBackend:
	var backend: RecordingWindowBackend = RecordingWindowBackend.new()
	backend.monitors.append(Rect2i(0, 0, 1366, 768))
	return backend


func _bound_to(backend: RecordingWindowBackend) -> DisplayOptionBinding:
	var binding: DisplayOptionBinding = _binding()
	binding.window_backend = backend
	return binding


## Fullscreen on one monitor to fullscreen on another: the engine only honours a screen change
## for a windowed window, so the window has to come down before it goes back up.
func test_a_fullscreen_monitor_move_drops_to_windowed_first() -> void:
	var backend: RecordingWindowBackend = _two_monitors()
	backend.fullscreen_now = true
	var binding: DisplayOptionBinding = _bound_to(backend)
	binding.settings.fullscreen = true
	binding.settings.resolution = Vector2i(1920, 1080)
	binding.settings.display_index = 1
	binding.apply_all()
	assert_array(backend.calls).contains_exactly([
		"mode:windowed", "screen:1", "mode:fullscreen", "resizable:true",
	])


## A windowed monitor move reopens the window inside the new monitor at a size that monitor can
## show - the record asked for 1920x1080, which the second screen does not have.
func test_a_windowed_move_reopens_the_window_inside_the_new_monitor() -> void:
	var backend: RecordingWindowBackend = _two_monitors()
	var binding: DisplayOptionBinding = _bound_to(backend)
	binding.settings.resolution = Vector2i(1920, 1080)
	binding.settings.display_index = 1
	binding.apply_all()
	assert_array(backend.calls).contains_exactly([
		"screen:1", "mode:windowed", "size:1280x720", "position:1920,0", "resizable:true",
	])


## A record that names a monitor this machine does not have must open on the one it does.
func test_a_monitor_that_is_not_plugged_in_clamps_to_the_one_that_is() -> void:
	var backend: RecordingWindowBackend = _laptop()
	var binding: DisplayOptionBinding = _bound_to(backend)
	binding.settings.display_index = 2
	binding.settings.resolution = Vector2i(1920, 1080)
	binding.apply_all()
	assert_array(backend.calls).contains_exactly([
		"screen:0", "mode:windowed", "size:1366x768", "resizable:true",
	])


## What the countdown's Revert really does to the window: fullscreen on the second monitor goes
## back to the windowed mode the player had on the first, centred there rather than wherever
## fullscreen left it.
func test_a_revert_reopens_the_previous_window_on_the_previous_monitor() -> void:
	var backend: RecordingWindowBackend = _two_monitors()
	var binding: DisplayOptionBinding = _bound_to(backend)
	var before: Dictionary = binding.settings.to_dict()
	binding.settings.fullscreen = true
	binding.settings.display_index = 1
	binding.apply_all()
	backend.calls.clear()
	backend.fullscreen_now = true
	binding.settings.apply_dict(before)
	binding.apply_all()
	assert_array(backend.calls).contains_exactly([
		"screen:0", "mode:windowed", "size:1280x720", "position:320,180", "resizable:true",
	])


## A rendering edit cannot move the window, and must not: the player put it where it is.
func test_an_edit_that_does_not_touch_the_monitor_leaves_the_window_alone() -> void:
	var backend: RecordingWindowBackend = _two_monitors()
	var binding: DisplayOptionBinding = _bound_to(backend)
	binding.settings.vsync_mode = GraphicsSettings.VSYNC_OFF
	binding.apply_all()
	assert_array(backend.calls).contains_exactly([
		"screen:0", "mode:windowed", "size:1280x720", "resizable:true",
	])


## A headless runner's window is pinned by the tooling, and a record that resized it would make
## two runs of the same seed render differently.
func test_a_headless_runner_is_never_resized() -> void:
	var backend: RecordingWindowBackend = _two_monitors()
	backend.headless = true
	var binding: DisplayOptionBinding = _bound_to(backend)
	binding.settings.resolution = Vector2i(1280, 720)
	binding.apply_all()
	assert_array(backend.calls).is_empty()

