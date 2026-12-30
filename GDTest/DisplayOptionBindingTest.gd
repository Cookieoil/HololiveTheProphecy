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
	var size_now: Vector2i = Vector2i(1280, 720)
	var position_now: Vector2i = Vector2i(0, 0)
	var embedded: bool = false
	var primary_index: int = 0

	func primary_screen() -> int:
		return primary_index

	func is_embedded() -> bool:
		return embedded
	## What the binding asked the window to letterbox with, and the UI scale it asked for. These
	## are recorded rather than written: a headless runner has no real window to write to.
	var aspects: PackedStringArray = PackedStringArray()
	var ui_scales: PackedFloat32Array = PackedFloat32Array()
	var oversamplings: PackedFloat32Array = PackedFloat32Array()

	func set_content_aspect(_window: Window, aspect: String) -> void:
		aspects.append(aspect)

	func set_ui_scale(_window: Window, factor: float) -> void:
		ui_scales.append(factor)

	func set_oversampling(_window: Window, factor: float) -> void:
		oversamplings.append(factor)

	func is_headless() -> bool:
		return headless

	func screen_count() -> int:
		return maxi(monitors.size(), 1)

	func usable_rects() -> Array[Rect2i]:
		return monitors

	func usable_rect(screen: int) -> Rect2i:
		if screen < 0 or screen >= monitors.size():
			return Rect2i()
		return monitors[screen]

	func screen_size(screen: int) -> Vector2i:
		return usable_rect(screen).size

	func screen_scale(_screen: int) -> float:
		return 1.0

	func window_size() -> Vector2i:
		return size_now

	func window_position() -> Vector2i:
		return position_now

	func current_screen() -> int:
		return screen_now

	func is_fullscreen() -> bool:
		return fullscreen_now

	func set_mode(fullscreen: bool) -> void:
		if fullscreen_now == fullscreen:
			return
		calls.append("mode:fullscreen" if fullscreen else "mode:windowed")
		fullscreen_now = fullscreen

	func set_screen(screen: int) -> void:
		calls.append("screen:%d" % screen)
		screen_now = screen

	func set_size(size: Vector2i) -> void:
		calls.append("size:%dx%d" % [size.x, size.y])
		size_now = size

	func set_position(position: Vector2i) -> void:
		calls.append("position:%d,%d" % [position.x, position.y])
		position_now = position

	func set_resizable(resizable: bool) -> void:
		calls.append("resizable:%s" % resizable)

## Test double whose rendering device a headless runner can control, so both answers of the
## MSAA support probe are reachable without a GPU.
class FakeDeviceBinding extends DisplayOptionBinding:
	var device: Variant = null

	func _rendering_device() -> Variant:
		return device


const TEMP_DIR: String = "user://display_binding_test"


func before() -> void:
	_remove_dir(TEMP_DIR)


func after() -> void:
	_remove_dir(TEMP_DIR)


func _remove_dir(path: String) -> void:
	var absolute: String = ProjectSettings.globalize_path(path)
	if not DirAccess.dir_exists_absolute(absolute):
		return
	for entry_name: String in DirAccess.get_files_at(absolute):
		DirAccess.remove_absolute(absolute.path_join(entry_name))
	DirAccess.remove_absolute(absolute)


func _binding() -> DisplayOptionBinding:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TEMP_DIR))
	var binding: DisplayOptionBinding = DisplayOptionBinding.new()
	binding.settings = GraphicsSettings.new(TEMP_DIR.path_join("graphics.json"))
	binding.accessibility = AccessibilitySettings.new(TEMP_DIR.path_join("accessibility.json"))
	return binding


func _frames(count: int) -> void:
	for i: int in range(count):
		await get_tree().process_frame


func _window() -> Window:
	var window := Window.new()
	add_child(window)
	auto_free(window)
	return window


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


func _sizes(count: int) -> Array[Vector2i]:
	var sizes: Array[Vector2i] = []
	for index: int in range(maxi(count, 1)):
		sizes.append(Vector2i(1920, 1080) if index == 0 else Vector2i(1200, 1920))
	return sizes


func _laptop() -> RecordingWindowBackend:
	var backend: RecordingWindowBackend = RecordingWindowBackend.new()
	backend.monitors.append(Rect2i(0, 0, 1366, 768))
	return backend


func _bound_to(backend: RecordingWindowBackend) -> DisplayOptionBinding:
	var binding: DisplayOptionBinding = _binding()
	binding.window_backend = backend
	return binding


## Fullscreen on one monitor to fullscreen on another: the engine only honours a screen change
## for a windowed window, so the window has to come down before it goes back up - and be placed
## inside the new monitor while it is down, or the mode lands on the monitor it came from.
func test_a_fullscreen_monitor_move_drops_to_windowed_first() -> void:
	var backend: RecordingWindowBackend = _two_monitors()
	backend.fullscreen_now = true
	var binding: DisplayOptionBinding = _bound_to(backend)
	binding.settings.fullscreen = true
	binding.settings.resolution = Vector2i(1920, 1080)
	binding.settings.display_index = 1
	binding.apply_all()
	assert_array(backend.calls).contains_exactly([
		"mode:windowed", "screen:1", "size:1280x720", "position:1920,0",
		"mode:fullscreen", "resizable:true",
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
		"screen:1", "size:1280x720", "position:1920,0", "resizable:true",
	])


## A record that names a monitor this machine does not have must open on the one it does.
func test_a_monitor_that_is_not_plugged_in_clamps_to_the_one_that_is() -> void:
	var backend: RecordingWindowBackend = _laptop()
	var binding: DisplayOptionBinding = _bound_to(backend)
	binding.settings.display_index = 2
	binding.settings.resolution = Vector2i(1920, 1080)
	binding.apply_all()
	assert_array(backend.calls).contains_exactly([
		"screen:0", "size:1365x768", "resizable:true",
	])


## The desktop this was reported on: the 1200x1920 panel enumerates first and the 1920x1080 one
## is the primary monitor, so the shipped default used to open the game on the vertical panel and
## shrink its 1280x720 window to 1200x675 - a fractional scale that softens every glyph in it.
func test_the_default_record_opens_on_the_primary_monitor_at_its_own_size() -> void:
	var backend: RecordingWindowBackend = RecordingWindowBackend.new()
	backend.monitors.append(Rect2i(1920, 0, 1200, 1920))
	backend.monitors.append(Rect2i(0, 239, 1920, 1080))
	backend.primary_index = 1
	var binding: DisplayOptionBinding = _bound_to(backend)
	binding.apply_all()
	assert_array(backend.calls).contains_exactly([
		"screen:1", "size:1280x720", "position:320,419", "resizable:true",
	])
	assert_int(binding.settings.display_index).is_equal(GraphicsSettings.DISPLAY_INDEX_PRIMARY)


## A window that lands on the monitor the OS calls primary keeps following it, so a docked
## laptop that moves which panel is primary reopens the game where the desktop starts.
func test_a_window_that_lands_on_the_primary_monitor_keeps_following_it() -> void:
	var backend: RecordingWindowBackend = _two_monitors()
	backend.primary_index = 0
	backend.size_now = Vector2i(1280, 720)
	backend.position_now = Vector2i(320, 180)
	var binding: DisplayOptionBinding = _bound_to(backend)
	binding.resync()
	assert_int(binding.settings.display_index).is_equal(GraphicsSettings.DISPLAY_INDEX_PRIMARY)
	assert_array(backend.calls).is_empty()


## What the countdown's Revert really does to the window: fullscreen on the second monitor goes
## back to the windowed mode the player had on the first, centred there rather than wherever
## fullscreen left it. The window cannot be sent anywhere while it covers a monitor, so it comes
## down first - the rectangle the engine restores is the one from before fullscreen.
func test_a_revert_reopens_the_previous_window_on_the_previous_monitor() -> void:
	var backend: RecordingWindowBackend = _two_monitors()
	var binding: DisplayOptionBinding = _bound_to(backend)
	var previous: Dictionary = binding.settings.to_dict()
	binding.settings.fullscreen = true
	binding.settings.display_index = 1
	binding.apply_all()
	backend.calls.clear()
	backend.fullscreen_now = true
	binding.settings.apply_dict(previous)
	binding.apply_all()
	assert_array(backend.calls).contains_exactly([
		"mode:windowed", "screen:0", "size:1280x720", "position:320,180", "resizable:true",
	])


## Fullscreen on the second monitor, the monitor changed while it stays fullscreen: the window
## comes down, is placed inside the new monitor, and only then covers it.
func test_leaving_fullscreen_on_another_monitor_comes_down_before_the_move() -> void:
	var backend: RecordingWindowBackend = _two_monitors()
	backend.fullscreen_now = true
	backend.screen_now = 1
	var binding: DisplayOptionBinding = _bound_to(backend)
	binding.settings.display_index = 0
	binding.settings.resolution = Vector2i(1280, 720)
	binding.apply_all()
	assert_array(backend.calls).contains_exactly([
		"mode:windowed", "screen:0", "size:1280x720", "position:320,180", "resizable:true",
	])


## A windowed window asked to go fullscreen on another monitor is placed inside that monitor
## while it is still windowed: a window wider than the panel it is moving to would otherwise be
## resolved back to the monitor it came from when it goes fullscreen.
func test_going_fullscreen_on_another_monitor_places_the_window_first() -> void:
	var backend: RecordingWindowBackend = _two_monitors()
	var binding: DisplayOptionBinding = _bound_to(backend)
	binding.settings.fullscreen = true
	binding.settings.display_index = 1
	binding.settings.resolution = Vector2i(1920, 1080)
	binding.apply_all()
	assert_array(backend.calls).contains_exactly([
		"screen:1", "size:1280x720", "position:1920,0", "mode:fullscreen", "resizable:true",
	])


## A rendering edit cannot move the window, and must not: the player put it where it is.
func test_an_edit_that_does_not_touch_the_monitor_leaves_the_window_alone() -> void:
	var backend: RecordingWindowBackend = _two_monitors()
	var binding: DisplayOptionBinding = _bound_to(backend)
	binding.settings.vsync_mode = GraphicsSettings.VSYNC_OFF
	binding.apply_all()
	assert_array(backend.calls).contains_exactly([
		"screen:0", "size:1280x720", "resizable:true",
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


## The canvas contract lands on the Window, not on the DisplayServer: a fixed ratio letterboxes
## the design frame inside whatever shape the window has.
func test_a_fixed_ratio_letterboxes_the_canvas() -> void:
	var backend: RecordingWindowBackend = _two_monitors()
	var binding: DisplayOptionBinding = _bound_to(backend)
	binding.window_override = _window()
	binding.settings.aspect_ratio = GraphicsSettings.ASPECT_WIDE
	binding.apply_all()
	assert_array(backend.aspects).contains_exactly([DisplayModePlan.ASPECT_KEEP])
	assert_array(backend.ui_scales).contains_exactly([1.0])


## "Unconstrained" is the player asking for the canvas to fill the window instead.
func test_unconstrained_fills_the_window() -> void:
	var backend: RecordingWindowBackend = _two_monitors()
	var binding: DisplayOptionBinding = _bound_to(backend)
	binding.window_override = _window()
	binding.settings.aspect_ratio = GraphicsSettings.ASPECT_FREE
	binding.apply_all()
	assert_array(backend.aspects).contains_exactly([DisplayModePlan.ASPECT_EXPAND])


## The complaint this covers: the window is dragged onto a monitor that is narrower than it is,
## the OS resizes nothing, and the game keeps a scale factor worked out for the old surface.
## The resync adopts the monitor the window is really on and pulls it back inside.
func test_a_window_dragged_onto_a_narrower_monitor_is_pulled_inside_it() -> void:
	var backend: RecordingWindowBackend = _two_monitors()
	var binding: DisplayOptionBinding = _bound_to(backend)
	backend.screen_now = 1
	backend.size_now = Vector2i(1920, 1080)
	binding.resync()
	assert_int(binding.settings.display_index).is_equal(1)
	assert_array(backend.calls).contains_exactly(["size:1280x720", "position:1920,0"])


## A window that still fits where the player left it is not tidied up after: a resync is not a
## reason to move somebody's window.
func test_a_window_that_still_fits_is_left_where_the_player_put_it() -> void:
	var backend: RecordingWindowBackend = _two_monitors()
	var binding: DisplayOptionBinding = _bound_to(backend)
	backend.size_now = Vector2i(1280, 720)
	backend.position_now = Vector2i(320, 180)
	binding.resync()
	assert_array(backend.calls).is_empty()


## The complaint this covers: the options window opened with part of itself - and with it Apply,
## Cancel and the X - off the screen. The record keeps its monitor and its mode, so the plan says
## nothing about where the window sits, and the window was still parked at a corner from a bigger
## desktop. Opening the game pulls it back inside the monitor, because a window nobody can see is
## a window nobody can fix.
func test_a_window_parked_outside_its_monitor_is_pulled_inside_on_startup() -> void:
	var backend: RecordingWindowBackend = _two_monitors()
	backend.position_now = Vector2i(4000, 3000)
	var binding: DisplayOptionBinding = _bound_to(backend)
	binding.apply_all()
	assert_array(backend.calls).contains_exactly([
		"screen:0", "size:1280x720", "position:640,360", "resizable:true",
	])


## The same apply on a window that already sits inside its monitor writes no position at all, so
## a placement the player chose survives every launch.
func test_a_window_that_already_fits_keeps_its_place_when_the_record_is_applied() -> void:
	var backend: RecordingWindowBackend = _two_monitors()
	backend.position_now = Vector2i(320, 180)
	var binding: DisplayOptionBinding = _bound_to(backend)
	binding.apply_all()
	assert_array(backend.calls).contains_exactly([
		"screen:0", "size:1280x720", "resizable:true",
	])


## A fullscreen window's rectangle belongs to the monitor, so the startup apply must not drag it
## inside the usable rect and fight the mode it is in.
func test_a_fullscreen_window_is_not_pulled_by_the_startup_apply() -> void:
	var backend: RecordingWindowBackend = _two_monitors()
	backend.fullscreen_now = true
	backend.position_now = Vector2i(4000, 3000)
	var binding: DisplayOptionBinding = _bound_to(backend)
	binding.settings.fullscreen = true
	binding.apply_all()
	assert_array(backend.calls).contains_exactly(["screen:0", "resizable:true"])


## A fullscreen window's size belongs to the monitor, not to the record: a resync while it
## covers the screen must not cut it down to the usable rect and fight the mode.
func test_a_fullscreen_window_is_never_resized_by_a_resync() -> void:
	var backend: RecordingWindowBackend = _two_monitors()
	backend.fullscreen_now = true
	backend.size_now = Vector2i(1920, 1080)
	var binding: DisplayOptionBinding = _bound_to(backend)
	binding.resync()
	assert_array(backend.calls).is_empty()


func test_the_next_monitor_tool_cycles_and_wraps() -> void:
	var backend: RecordingWindowBackend = _two_monitors()
	var binding: DisplayOptionBinding = _bound_to(backend)
	binding.handle_display_tool(DebugMenuPopup.CMD_DISPLAY_NEXT_MONITOR, {})
	assert_array(backend.calls).contains_exactly([
		"screen:1", "size:1280x720", "position:1920,0", "resizable:true",
	])
	backend.calls.clear()
	binding.handle_display_tool(DebugMenuPopup.CMD_DISPLAY_NEXT_MONITOR, {})
	assert_array(backend.calls).contains_exactly([
		"screen:0", "size:1280x720", "position:320,180", "resizable:true",
	])


## The portrait test is the reproduction a single-monitor machine needs: a screen-shaped window
## gives the canvas the sub-1.0 scale a vertical monitor produces.
func test_the_portrait_tool_opens_a_screen_shaped_window() -> void:
	var backend: RecordingWindowBackend = _two_monitors()
	var binding: DisplayOptionBinding = _bound_to(backend)
	binding.handle_display_tool(DebugMenuPopup.CMD_DISPLAY_PORTRAIT, {})
	assert_array(backend.calls).contains_exactly([
		"screen:0", "size:608x1080", "position:656,0",
	])


func test_the_oversampling_tool_forces_a_factor_and_clears_it_again() -> void:
	var backend: RecordingWindowBackend = _two_monitors()
	var binding: DisplayOptionBinding = _bound_to(backend)
	binding.window_override = _window()
	binding.handle_display_tool(DebugMenuPopup.CMD_DISPLAY_OVERSAMPLING, {"value": 1.5})
	binding.handle_display_tool(DebugMenuPopup.CMD_DISPLAY_OVERSAMPLING, {"value": 0.0})
	assert_array(backend.oversamplings).contains_exactly([
		1.5, FontOversampling.for_scale(binding.window_override.get_final_transform().get_scale().x),
	])


## The density is derived from the surface, not remembered: the same binding asks for a denser
## atlas on a big canvas and a lighter one on a small canvas. This is the half of the portrait
## monitor bug a headless runner can still see - the factor the window is asked for.
func test_the_atlas_density_follows_the_canvas_scale() -> void:
	var backend: RecordingWindowBackend = _two_monitors()
	var binding: DisplayOptionBinding = _bound_to(backend)
	var window: Window = _window()
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_size = Vector2i(1280, 720)
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	binding.window_override = window

	window.size = Vector2i(2880, 1620)
	await _frames(2)
	binding.handle_display_tool(DebugMenuPopup.CMD_DISPLAY_OVERSAMPLING, {"value": 0.0})
	assert_array(backend.oversamplings).contains_exactly([4.0])

	window.size = Vector2i(1200, 675)
	await _frames(2)
	binding.handle_display_tool(DebugMenuPopup.CMD_DISPLAY_OVERSAMPLING, {"value": 0.0})
	assert_array(backend.oversamplings).contains_exactly([4.0, 2.0])


## The readout is what a tester judges a monitor hop by, so it has to describe the display the
## binding is really attached to.
func test_the_readout_describes_the_monitor_the_window_is_on() -> void:
	var backend: RecordingWindowBackend = _two_monitors()
	var binding: DisplayOptionBinding = _bound_to(backend)
	backend.screen_now = 1
	var snapshot: Dictionary = binding.display_snapshot()
	assert_that(snapshot.get("monitor_index")).is_equal(1)
	assert_that(snapshot.get("monitors")).is_equal(2)
	assert_str(str(snapshot.get("monitor_shape"))).is_equal("landscape")
	assert_str(str(snapshot.get("content_aspect"))).is_equal(DisplayModePlan.ASPECT_KEEP)


## A portrait panel is reported as one - the shape the readout exists to name, because that is
## the monitor whose scale is below 1.0.
func test_the_readout_names_a_portrait_monitor() -> void:
	var backend: RecordingWindowBackend = RecordingWindowBackend.new()
	backend.monitors.append(Rect2i(0, 0, 1080, 1920))
	var binding: DisplayOptionBinding = _bound_to(backend)
	var shape: String = str(binding.display_snapshot().get("monitor_shape"))
	assert_str(shape).is_equal("portrait")


## The engine refuses every window call inside the editor's embedded game window. Writing them
## anyway filled the log with `Embedded window can't be resized.` while the player watched a
## page that appeared to do nothing, so nothing is written at all.
func test_a_window_the_engine_will_not_move_is_never_moved() -> void:
	var backend: RecordingWindowBackend = _two_monitors()
	backend.embedded = true
	var binding: DisplayOptionBinding = _bound_to(backend)
	binding.settings.resolution = Vector2i(1920, 1080)
	binding.settings.display_index = 1
	binding.apply_all()
	assert_array(backend.calls).is_empty()


func test_the_readout_says_when_the_window_is_locked_by_the_editor() -> void:
	var backend: RecordingWindowBackend = _two_monitors()
	var binding: DisplayOptionBinding = _bound_to(backend)
	assert_bool(binding.display_snapshot().get("embedded", false) == true).is_false()
	backend.embedded = true
	assert_bool(binding.display_snapshot().get("embedded", false) == true).is_true()


func test_a_resync_is_skipped_while_the_window_cannot_move() -> void:
	var backend: RecordingWindowBackend = _two_monitors()
	backend.embedded = true
	var binding: DisplayOptionBinding = _bound_to(backend)
	backend.size_now = Vector2i(1920, 1080)
	binding.resync()
	assert_array(backend.calls).is_empty()


func test_the_display_tools_do_nothing_while_the_window_cannot_move() -> void:
	var backend: RecordingWindowBackend = _two_monitors()
	backend.embedded = true
	var binding: DisplayOptionBinding = _bound_to(backend)
	binding.handle_display_tool(DebugMenuPopup.CMD_DISPLAY_NEXT_MONITOR, {})
	binding.handle_display_tool(DebugMenuPopup.CMD_DISPLAY_PORTRAIT, {})
	assert_array(backend.calls).is_empty()


## Changing the record writes the window, and that write raises a size notification a frame
## later. The resync that notification causes is the echo of our own call, not the player
## dragging the window, so it is spent instead of sizing the window a second time.
func test_the_echo_of_the_records_own_change_is_not_re_applied() -> void:
	var backend: RecordingWindowBackend = _two_monitors()
	var binding: DisplayOptionBinding = _bound_to(backend)
	binding.apply_all()
	backend.calls.clear()
	backend.screen_now = 1
	backend.size_now = Vector2i(1920, 1080)
	binding.resync()
	assert_array(backend.calls).is_empty()
	binding.resync()
	assert_array(backend.calls).contains_exactly(["size:1280x720", "position:1920,0"])


## The echo is also the first frame the new surface's scale can be read from, so it re-derives
## the canvas contract even though it leaves the placement alone. Without that a monitor hop
## keeps the letterbox and the UI scale the monitor the window came from needed.
func test_the_echo_of_the_records_own_change_re_derives_the_canvas_contract() -> void:
	var backend: RecordingWindowBackend = _two_monitors()
	var binding: DisplayOptionBinding = _bound_to(backend)
	var window: Window = _window()
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_size = Vector2i(1280, 720)
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	binding.window_override = window
	binding.settings.aspect_ratio = GraphicsSettings.ASPECT_WIDE
	binding.apply_all()
	backend.calls.clear()
	backend.aspects.clear()
	backend.ui_scales.clear()
	backend.screen_now = 1
	binding.resync()
	assert_array(backend.calls).is_empty()
	assert_array(backend.aspects).contains_exactly([DisplayModePlan.ASPECT_KEEP])
	assert_array(backend.ui_scales).contains_exactly([1.0])


## The page the player is looking at has to say why its window options are locked, instead of
## rendering four controls that appear to do nothing. The driver is asked as a player's pointer
## would find out: a locked control must report itself unusable, with the reason.
func test_the_graphics_page_explains_the_lock_the_editor_puts_on_the_window() -> void:
	var view: GraphicsTabView = GraphicsTabView.new()
	add_child(view)
	auto_free(view)
	var settings: GraphicsSettings = GraphicsSettings.new(TEMP_DIR.path_join("page.json"))
	view.refresh(settings, _sizes(2), 0, true)
	await _frames(2)
	assert_object(view.editor_notice).is_not_null()
	assert_bool(view.editor_notice.visible).is_true()
	assert_bool(view.fullscreen_check.disabled).is_true()
	assert_bool(view.display_option.disabled).is_true()
	assert_bool(view.resolution_option.disabled).is_true()
	assert_bool(view.resizing_check.disabled).is_true()
	var driver: UiInteractionDriver = UiInteractionDriver.for_scene(view)
	var locked: Dictionary = driver.interactable(view.fullscreen_check)
	assert_bool(UiInteractionDriver.report_ok(locked)).is_false()
	assert_str(UiInteractionDriver.report_reason(locked)).contains("disabled")

	view.refresh(settings, _sizes(2), 0, false)
	await _frames(2)
	assert_bool(view.editor_notice.visible).is_false()
	assert_bool(view.fullscreen_check.disabled).is_false()
	assert_bool(view.display_option.disabled).is_false()
	assert_bool(view.resolution_option.disabled).is_false()
	assert_bool(view.resizing_check.disabled).is_false()


## The other switch that did nothing when clicked: this project ships on the GL Compatibility
## renderer, which cannot anti-alias 2D - `2D MSAA is not yet supported for GLES3.` The stepper
## says so and stops stepping rather than offering four values the renderer ignores.
func test_a_renderer_that_cannot_antialias_says_so_instead_of_offering_it() -> void:
	var view: GraphicsTabView = GraphicsTabView.new()
	add_child(view)
	auto_free(view)
	var settings: GraphicsSettings = GraphicsSettings.new(TEMP_DIR.path_join("msaa.json"))
	view.refresh(settings, _sizes(1), 0, false, false)
	assert_bool(view.msaa_next.disabled).is_true()
	assert_bool(view.msaa_prev.disabled).is_true()
	assert_str(view.msaa_label.text).is_equal(GraphicsTabView.MSAA_UNAVAILABLE_TEXT)

	view.refresh(settings, _sizes(1), 0, false, true)
	assert_bool(view.msaa_next.disabled).is_false()
	assert_bool(view.msaa_prev.disabled).is_false()
	assert_str(view.msaa_label.text).is_equal(settings.msaa_title())


## The probe itself: a headless runner has no RenderingDevice, so MSAA reports unavailable; the
## method exists on the desktop engine under the same constant production looks up (a typo would
## otherwise pass here and fail on desktop), and an injected device makes the positive path
## reachable. The lookup is dynamic because the Web engine build compiles RenderingDevice out,
## where a static call is a parse error that stops the battle scene compiling at all.
func test_the_msaa_probe_reads_the_renderer_device() -> void:
	assert_bool(RenderingServer.has_method(DisplayOptionBinding.RENDERING_DEVICE_METHOD)).is_true()
	var binding: DisplayOptionBinding = _binding()
	assert_bool(binding.supports_msaa()).is_false()
	var fake: FakeDeviceBinding = FakeDeviceBinding.new()
	fake.device = null
	assert_bool(fake.supports_msaa()).is_false()
	fake.device = RefCounted.new()
	assert_bool(fake.supports_msaa()).is_true()


## The row a player reads: "Monitor (1)" said nothing about which panel that was, so each row now
## names its own size and the one the OS calls primary says so. The marked row is the row the
## record follows, even though the record stores "primary" rather than a number.
func test_the_display_row_names_each_monitors_size_and_the_primary_one() -> void:
	var view: GraphicsTabView = GraphicsTabView.new()
	add_child(view)
	auto_free(view)
	var settings: GraphicsSettings = GraphicsSettings.new(TEMP_DIR.path_join("rows.json"))
	view.refresh(settings, _sizes(2), 1)
	await _frames(2)
	assert_object(view.display_option).is_not_null()
	if view.display_option == null:
		return
	assert_int(view.display_option.item_count).is_equal(2)
	assert_str(view.display_option.get_item_text(0)).is_equal("Monitor 1 (1920 x 1080)")
	assert_str(view.display_option.get_item_text(1)).is_equal("Monitor 2 (1200 x 1920, Primary)")
	assert_int(view.display_option.selected).is_equal(1)

