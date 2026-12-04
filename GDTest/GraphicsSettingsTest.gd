class_name GraphicsSettingsTest
extends GdUnitTestSuite
## Locks the display record: the shipped defaults, the resolution table every aspect
## ratio offers, the stepper maths that must wrap instead of running off the end, the
## titles the Graphics page renders, and the JSON round-trip a restart depends on.
## A hand-edited file may not describe a window the engine cannot make.

const TEMP_ROOT: String = "user://graphics_settings_test"

var _settings_path: String = ""


func before() -> void:
	_remove_tree(TEMP_ROOT)


func after() -> void:
	_remove_tree(TEMP_ROOT)


func before_test() -> void:
	_remove_tree(TEMP_ROOT)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TEMP_ROOT))
	_settings_path = TEMP_ROOT.path_join(TelemetrySchema.new_id() + ".json")


func _remove_tree(path: String) -> void:
	var global: String = ProjectSettings.globalize_path(path)
	if not DirAccess.dir_exists_absolute(global):
		return
	for entry_name: String in DirAccess.get_files_at(global):
		DirAccess.remove_absolute(global.path_join(entry_name))
	for entry_name: String in DirAccess.get_directories_at(global):
		_remove_tree(path.path_join(entry_name))
	DirAccess.remove_absolute(global)


func _new_settings() -> GraphicsSettings:
	return GraphicsSettings.new(_settings_path)


func _write_file(text: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TEMP_ROOT))
	var file: FileAccess = FileAccess.open(_settings_path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func test_the_shipped_defaults_are_the_ones_the_page_shows() -> void:
	var settings: GraphicsSettings = _new_settings()
	assert_bool(settings.fullscreen).is_false()
	assert_int(settings.display_index).is_equal(GraphicsSettings.DISPLAY_INDEX_PRIMARY)
	assert_bool(settings.resolution == GraphicsSettings.DEFAULT_RESOLUTION).is_true()
	assert_str(settings.aspect_ratio).is_equal(GraphicsSettings.ASPECT_WIDE)
	assert_bool(settings.window_resizing).is_true()
	assert_str(settings.vsync_mode).is_equal(GraphicsSettings.VSYNC_ON)
	assert_int(settings.fps_limit).is_equal(GraphicsSettings.FPS_UNLIMITED)
	assert_str(settings.msaa).is_equal(GraphicsSettings.MSAA_OFF)
	assert_int(GraphicsSettings.ALL_ASPECTS.size()).is_equal(5)
	assert_int(GraphicsSettings.ALL_VSYNC.size()).is_equal(4)
	assert_int(GraphicsSettings.ALL_MSAA.size()).is_equal(4)


func test_every_aspect_ratio_offers_at_least_one_windowed_resolution() -> void:
	for aspect: String in GraphicsSettings.ALL_ASPECTS:
		var presets: Array[Vector2i] = GraphicsSettings.resolutions_for(aspect)
		assert_bool(presets.is_empty()).is_false()
		for preset: Vector2i in presets:
			assert_bool(preset.x > 0 and preset.y > 0).is_true()
	var wide: Array[Vector2i] = GraphicsSettings.resolutions_for(GraphicsSettings.ASPECT_WIDE)
	assert_bool(wide.has(Vector2i(1280, 720))).is_true()
	assert_bool(wide.has(Vector2i(2560, 1440))).is_true()
	var cinema: Array[Vector2i] = GraphicsSettings.resolutions_for(GraphicsSettings.ASPECT_CINEMA)
	assert_bool(cinema.has(Vector2i(2560, 1080))).is_true()


func test_picking_an_aspect_keeps_the_resolution_in_that_ratios_list() -> void:
	var settings: GraphicsSettings = _new_settings()
	settings.set_aspect(GraphicsSettings.ASPECT_CINEMA)
	assert_str(settings.aspect_ratio).is_equal(GraphicsSettings.ASPECT_CINEMA)
	var presets: Array[Vector2i] = GraphicsSettings.resolutions_for(settings.aspect_ratio)
	assert_bool(presets.has(settings.resolution)).is_true()
	# An unknown ratio is refused rather than leaving the two describing different windows.
	settings.set_aspect("9:16")
	assert_str(settings.aspect_ratio).is_equal(GraphicsSettings.ASPECT_CINEMA)


func test_the_steppers_wrap_in_both_directions() -> void:
	var settings: GraphicsSettings = _new_settings()
	settings.vsync_mode = GraphicsSettings.VSYNC_OFF
	settings.cycle_vsync(-1)
	assert_str(settings.vsync_mode).is_equal(GraphicsSettings.VSYNC_MAILBOX)
	settings.cycle_vsync(1)
	assert_str(settings.vsync_mode).is_equal(GraphicsSettings.VSYNC_OFF)
	settings.fps_limit = GraphicsSettings.FPS_UNLIMITED
	settings.cycle_fps(1)
	assert_int(settings.fps_limit).is_equal(30)
	settings.cycle_fps(-1)
	assert_int(settings.fps_limit).is_equal(GraphicsSettings.FPS_UNLIMITED)
	settings.msaa = GraphicsSettings.MSAA_OFF
	settings.cycle_msaa(-1)
	assert_str(settings.msaa).is_equal(GraphicsSettings.MSAA_8X)
	settings.cycle_msaa(1)
	assert_str(settings.msaa).is_equal(GraphicsSettings.MSAA_OFF)


func test_the_titles_read_the_way_the_page_shows_them() -> void:
	var settings: GraphicsSettings = _new_settings()
	assert_str(settings.vsync_title()).is_equal("On")
	assert_str(settings.fps_title()).is_equal("Unlimited")
	assert_str(settings.msaa_title()).is_equal("Off")
	assert_str(settings.resolution_title()).is_equal("1280 x 720")
	settings.vsync_mode = GraphicsSettings.VSYNC_ADAPTIVE
	settings.fps_limit = 144
	settings.msaa = GraphicsSettings.MSAA_4X
	settings.resolution = Vector2i(2560, 1440)
	assert_str(settings.vsync_title()).is_equal("Adaptive")
	assert_str(settings.fps_title()).is_equal("144")
	assert_str(settings.msaa_title()).is_equal("4x")
	assert_str(settings.resolution_title()).is_equal("2560 x 1440")


func test_a_copy_is_detached_from_the_record_it_came_from() -> void:
	var settings: GraphicsSettings = _new_settings()
	var copy: GraphicsSettings = settings.copy()
	copy.fullscreen = true
	copy.resolution = Vector2i(1920, 1080)
	copy.vsync_mode = GraphicsSettings.VSYNC_OFF
	copy.msaa = GraphicsSettings.MSAA_2X
	assert_bool(settings.fullscreen).is_false()
	assert_bool(settings.resolution == GraphicsSettings.DEFAULT_RESOLUTION).is_true()
	assert_str(settings.vsync_mode).is_equal(GraphicsSettings.VSYNC_ON)
	assert_str(settings.msaa).is_equal(GraphicsSettings.MSAA_OFF)


func test_a_record_round_trips_through_the_file() -> void:
	var settings: GraphicsSettings = _new_settings()
	settings.fullscreen = true
	settings.display_index = 2
	settings.resolution = Vector2i(2560, 1440)
	settings.aspect_ratio = GraphicsSettings.ASPECT_WIDE
	settings.window_resizing = false
	settings.vsync_mode = GraphicsSettings.VSYNC_MAILBOX
	settings.fps_limit = 144
	settings.msaa = GraphicsSettings.MSAA_4X
	assert_bool(settings.save_to_path()).is_true()

	var reloaded: GraphicsSettings = _new_settings()
	reloaded.load_from_path()
	assert_bool(reloaded.fullscreen).is_true()
	assert_int(reloaded.display_index).is_equal(2)
	assert_bool(reloaded.resolution == Vector2i(2560, 1440)).is_true()
	assert_bool(reloaded.window_resizing).is_false()
	assert_str(reloaded.vsync_mode).is_equal(GraphicsSettings.VSYNC_MAILBOX)
	assert_int(reloaded.fps_limit).is_equal(144)
	assert_str(reloaded.msaa).is_equal(GraphicsSettings.MSAA_4X)


func test_a_corrupt_file_leaves_the_shipped_defaults_alone() -> void:
	_write_file("{ this is not json")
	var settings: GraphicsSettings = _new_settings()
	settings.load_from_path()
	assert_bool(settings.fullscreen).is_false()
	assert_str(settings.vsync_mode).is_equal(GraphicsSettings.VSYNC_ON)
	assert_bool(settings.resolution == GraphicsSettings.DEFAULT_RESOLUTION).is_true()
	assert_int(settings.fps_limit).is_equal(GraphicsSettings.FPS_UNLIMITED)


func test_a_hand_edited_file_cannot_describe_an_impossible_window() -> void:
	_write_file(JSON.stringify({
		"vsync_mode": "sometimes",
		"msaa": "16x",
		"fps_limit": 999,
		"aspect_ratio": "9:16",
		"resolution": [0, -4],
		"display_index": -3,
	}))
	var settings: GraphicsSettings = _new_settings()
	settings.load_from_path()
	assert_str(settings.vsync_mode).is_equal(GraphicsSettings.VSYNC_ON)
	assert_str(settings.msaa).is_equal(GraphicsSettings.MSAA_OFF)
	assert_int(settings.fps_limit).is_equal(GraphicsSettings.FPS_UNLIMITED)
	assert_str(settings.aspect_ratio).is_equal(GraphicsSettings.ASPECT_WIDE)
	assert_bool(settings.resolution == GraphicsSettings.DEFAULT_RESOLUTION).is_true()
	assert_int(settings.display_index).is_equal(GraphicsSettings.DISPLAY_INDEX_PRIMARY)


## The shipped default names the monitor the OS calls primary rather than index 0: a desktop
## enumerates its panels in no useful order, and the panel that happens to come first can be
## the vertical one the game window is then shrunk onto.
func test_the_default_record_follows_the_primary_monitor() -> void:
	var settings: GraphicsSettings = _new_settings()
	assert_int(settings.display_index).is_equal(GraphicsSettings.DISPLAY_INDEX_PRIMARY)
	assert_int(settings.resolved_display_index(1)).is_equal(1)
	settings.display_index = 0
	assert_int(settings.resolved_display_index(1)).is_equal(0)


## The row that opens the game on the monitor the OS calls primary stores "primary" rather than
## that monitor's number, so the choice survives the desktop being rearranged - and it comes back
## from the file as the same choice.
func test_the_primary_row_stores_the_primary_choice() -> void:
	assert_int(GraphicsSettings.stored_index(1, 1)).is_equal(GraphicsSettings.DISPLAY_INDEX_PRIMARY)
	assert_int(GraphicsSettings.stored_index(0, 1)).is_equal(0)
	var settings: GraphicsSettings = _new_settings()
	settings.display_index = GraphicsSettings.DISPLAY_INDEX_PRIMARY
	assert_bool(settings.save_to_path()).is_true()
	var reloaded: GraphicsSettings = _new_settings()
	reloaded.load_from_path()
	assert_int(reloaded.display_index).is_equal(GraphicsSettings.DISPLAY_INDEX_PRIMARY)


## Picking the row the record already follows is not a move, so it must not raise the countdown
## that asks a player to judge a window which did not change.
func test_picking_the_monitor_the_record_already_follows_is_not_a_change() -> void:
	var previous: Dictionary = {
		"display_index": GraphicsSettings.DISPLAY_INDEX_PRIMARY, "fullscreen": false,
	}
	var current: Dictionary = {"display_index": 1, "fullscreen": false}
	assert_bool(GraphicsSettings.is_display_mode_change(previous, current, 2, 1)).is_false()
	assert_bool(GraphicsSettings.is_display_mode_change(previous, current, 2, 0)).is_true()


func test_a_snapshot_rolls_every_edit_back() -> void:
	var settings: GraphicsSettings = _new_settings()
	var snapshot: Dictionary = settings.to_dict()
	settings.fullscreen = true
	settings.resolution = Vector2i(2560, 1440)
	settings.vsync_mode = GraphicsSettings.VSYNC_OFF
	settings.fps_limit = 30
	settings.msaa = GraphicsSettings.MSAA_8X
	settings.apply_dict(snapshot)
	assert_bool(settings.fullscreen).is_false()
	assert_bool(settings.resolution == GraphicsSettings.DEFAULT_RESOLUTION).is_true()
	assert_str(settings.vsync_mode).is_equal(GraphicsSettings.VSYNC_ON)
	assert_int(settings.fps_limit).is_equal(GraphicsSettings.FPS_UNLIMITED)
	assert_str(settings.msaa).is_equal(GraphicsSettings.MSAA_OFF)


## The four fields the confirmation exists for, one at a time: each one can put the window
## somewhere the player cannot see or reach it, so each has to reach the countdown on its own.
func test_every_display_mode_field_is_a_change_that_has_to_be_confirmed() -> void:
	var settings: GraphicsSettings = _new_settings()
	var previous: Dictionary = settings.to_dict()
	settings.fullscreen = not settings.fullscreen
	assert_bool(GraphicsSettings.is_display_mode_change(previous, settings.to_dict())).is_true()
	settings.apply_dict(previous)
	settings.display_index = 1
	assert_bool(GraphicsSettings.is_display_mode_change(previous, settings.to_dict())).is_true()
	settings.apply_dict(previous)
	settings.resolution = Vector2i(1600, 900)
	assert_bool(GraphicsSettings.is_display_mode_change(previous, settings.to_dict())).is_true()
	settings.apply_dict(previous)
	settings.aspect_ratio = GraphicsSettings.ASPECT_CLASSIC
	assert_bool(GraphicsSettings.is_display_mode_change(previous, settings.to_dict())).is_true()


## Drawing options cannot hide the window - a wrong VSync, frame cap or MSAA level still
## leaves the picture - so they must not interrupt the player with a countdown either.
func test_a_rendering_option_is_not_a_display_mode_change() -> void:
	var settings: GraphicsSettings = _new_settings()
	var previous: Dictionary = settings.to_dict()
	settings.vsync_mode = GraphicsSettings.VSYNC_OFF
	settings.fps_limit = 30
	settings.msaa = GraphicsSettings.MSAA_8X
	settings.window_resizing = false
	assert_bool(GraphicsSettings.is_display_mode_change(previous, settings.to_dict())).is_false()
	assert_bool(GraphicsSettings.is_display_mode_change(previous, previous)).is_false()


## A record written on a two-monitor desktop still names monitor 2 after the second screen is
## unplugged. The page clamps its dropdown to the monitors that exist, so comparing the saved
## index as-is would raise a countdown for an edit that never touched the monitor.
func test_an_unplugged_monitor_does_not_read_as_a_move() -> void:
	var previous: Dictionary = {"display_index": 1, "fullscreen": false}
	var current: Dictionary = previous.duplicate()
	current["display_index"] = 0
	assert_bool(GraphicsSettings.is_display_mode_change(previous, current, 1)).is_false()
	assert_bool(GraphicsSettings.is_display_mode_change(previous, current, 2)).is_true()
	assert_bool(GraphicsSettings.is_display_mode_change(previous, current)).is_true()

