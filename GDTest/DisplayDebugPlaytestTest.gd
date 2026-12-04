class_name DisplayDebugPlaytestTest
extends GdUnitTestSuite
## Locks the tester's own route to a vertical-monitor reproduction.
##
## The point of the Screen tab's display tools is that somebody with a second, differently
## shaped monitor has to be able to see what the picture does there - and the person writing
## that tool usually has one monitor. "Portrait test" opens a screen-shaped window, which gives
## the canvas the same sub-1.0 scale a vertical monitor produces, so the thing that makes text
## look soft is reproducible on a landscape machine.
##
## The shipped scene is mounted, the palette is opened with a real click on the Debug button,
## the Screen tab is clicked, and the tools are clicked. Nothing here calls `pressed.emit()` or
## a handler directly: a tool buried under the board, or one whose hit box collapsed to
## nothing, fails here and nowhere else.

const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
const SEED: int = 424242
const MAX_WAIT_FRAMES: int = 900
const SETTLE_FRAMES: int = 24
## Throwaway records, so a playtest never overwrites a real answer on the machine running it.
const CONSENT_PATH: String = "user://_display_debug_consent.json"
const AUDIO_PATH: String = "user://_display_debug_audio.json"
const DISPLAY_DIR: String = "user://_display_debug_display"
const TIME_SCALE: float = 8.0

var _scene: BattleScene
var _driver: UiInteractionDriver
var _window_size: Vector2i = Vector2i.ZERO
var _window_position: Vector2i = Vector2i.ZERO


## Stands in for the engine's display so a click's effect can be read back on a headless runner,
## where there is no window to move. It reports one 1920x1080 monitor and records every call the
## binding makes, so the chain a player starts with a click is proven from end to end.
class SpyBackend extends DisplayWindowBackend:
	var calls: PackedStringArray = PackedStringArray()
	var fullscreen_now: bool = false

	func is_headless() -> bool:
		return false

	func screen_count() -> int:
		return 1

	func usable_rects() -> Array[Rect2i]:
		var rects: Array[Rect2i] = [Rect2i(0, 0, 1920, 1080)]
		return rects

	func usable_rect(_screen: int) -> Rect2i:
		return Rect2i(0, 0, 1920, 1080)

	func screen_size(_screen: int) -> Vector2i:
		return Vector2i(1920, 1080)

	func current_screen() -> int:
		return 0

	func is_fullscreen() -> bool:
		return fullscreen_now

	func window_size() -> Vector2i:
		return Vector2i(1280, 720)

	func window_position() -> Vector2i:
		return Vector2i(320, 180)

	func set_mode(fullscreen: bool) -> void:
		if fullscreen_now == fullscreen:
			return
		calls.append("mode:fullscreen" if fullscreen else "mode:windowed")
		fullscreen_now = fullscreen

	func set_screen(screen: int) -> void:
		calls.append("screen:%d" % screen)

	func set_size(size: Vector2i) -> void:
		calls.append("size:%dx%d" % [size.x, size.y])

	func set_position(position: Vector2i) -> void:
		calls.append("position:%d,%d" % [position.x, position.y])

	func set_resizable(resizable: bool) -> void:
		calls.append("resizable:%s" % resizable)


func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DISPLAY_DIR))
	_window_size = get_tree().root.size
	_window_position = get_tree().root.position


func after_test() -> void:
	Engine.time_scale = 1.0
	# The tools really move the window, so the runner's own window is put back: a suite that
	# left it screen-shaped would change what every later capture sees.
	get_tree().root.size = _window_size
	get_tree().root.position = _window_position
	get_tree().root.oversampling_override = 0.0
	AccessibilityProfile.reset()
	BattleSpeedProfile.reset()
	if FileAccess.file_exists(CONSENT_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CONSENT_PATH))
	_remove_tree(DISPLAY_DIR)



## The readout has to describe the display the game is on, because it is the thing a tester
## reads to tell a small soft picture from a wrong one.
func test_the_screen_tab_reports_the_monitor_the_window_is_on() -> void:
	var scene: BattleScene = await _open()
	var popup: DebugMenuPopup = await _open_screen_tab(scene)
	assert_object(popup).is_not_null()
	if popup == null:
		return
	var readout: Label = popup.display_label
	assert_object(readout).is_not_null()
	if readout == null:
		return
	assert_str(readout.text).contains("Monitor")
	assert_str(readout.text).contains("oversampling")
	var snapshot: Dictionary = scene.display_options.display_snapshot()
	var canvas_scale: float = _canvas_scale(scene.display_options)
	assert_float(canvas_scale).is_greater(0.0)
	assert_bool(snapshot.has("oversampling")).is_true()


## The density row is the tester's own comparison - two atlases on one surface - and it sits at
## the bottom of the Screen tab, so a collapsed hit box or a popup footer drawn over it is
## invisible to every gate but this one. The clicks are real pointer events and the factor is
## read back from the window the engine is drawing.
func test_the_density_row_forces_the_factor_and_returns_to_the_policy() -> void:
	var scene: BattleScene = await _open()
	var popup: DebugMenuPopup = await _open_screen_tab(scene)
	assert_object(popup).is_not_null()
	if popup == null:
		return
	var display: DisplayOptionBinding = scene.display_options
	display.window_backend = SpyBackend.new()
	var forced: Button = _oversampling_button(popup, 1.0)
	var automatic: Button = _oversampling_button(popup, 0.0)
	assert_object(forced).is_not_null()
	assert_object(automatic).is_not_null()
	if forced == null or automatic == null:
		return

	assert_bool(UiInteractionDriver.report_ok(_driver.interactable(forced))).is_true()
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(forced))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_float(get_tree().root.oversampling_override).is_equal(1.0)
	assert_str(popup.display_label.text).contains("forced")

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(automatic))).is_true()
	await _frames(SETTLE_FRAMES)
	var expected: float = FontOversampling.for_scale(
		get_tree().root.get_final_transform().get_scale().x
	)
	assert_float(get_tree().root.oversampling_override).is_equal(expected)
	assert_str(popup.display_label.text).contains("auto")


## The reproduction: the click reaches the tool and the window is asked to become screen-shaped,
## which is what gives the canvas the sub-1.0 scale a vertical monitor produces. The display is
## a spy rather than the engine's own, so this holds on a headless runner and still proves the
## whole chain - real click, palette signal, binding, window calls.
func test_the_portrait_tool_asks_for_a_screen_shaped_window_and_a_reset() -> void:
	var scene: BattleScene = await _open()
	var popup: DebugMenuPopup = await _open_screen_tab(scene)
	assert_object(popup).is_not_null()
	if popup == null:
		return
	var display: DisplayOptionBinding = scene.display_options
	var spy_backend: SpyBackend = SpyBackend.new()
	display.window_backend = spy_backend
	assert_bool(UiInteractionDriver.report_ok(_driver.interactable(popup.portrait_button))).is_true()

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(popup.portrait_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_array(spy_backend.calls).contains_exactly([
		"screen:0", "size:608x1080", "position:656,0",
	])
	assert_str(popup.display_label.text).contains("oversampling")

	spy_backend.calls.clear()
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(popup.reset_window_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_array(spy_backend.calls).contains_exactly([
		"screen:0", "size:1280x720", "resizable:true",
	])


## Every display tool must stay usable while the board is still animating: the moment somebody
## wants to look at a monitor hop is not the moment the turn loop happens to be idle.
func test_the_display_tools_are_not_gated_by_the_turn_loop() -> void:
	var scene: BattleScene = await _open()
	var popup: DebugMenuPopup = await _open_screen_tab(scene)
	assert_object(popup).is_not_null()
	if popup == null:
		return
	popup.set_gameplay_enabled(false)
	assert_bool(popup.portrait_button.disabled).is_false()
	assert_bool(popup.reset_window_button.disabled).is_false()


func _open() -> BattleScene:
	TelemetryConsent.reset_launch_flag()
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	var scene: BattleScene = packed.instantiate() as BattleScene
	scene.fixed_seed_override = SEED
	scene.consent_path_override = CONSENT_PATH
	scene.audio_settings_path_override = AUDIO_PATH
	scene.display_settings_dir_override = DISPLAY_DIR
	# Redirected so a stored pace or language on the developer's machine cannot reach this run.
	scene.language_settings_path_override = DISPLAY_DIR.path_join("language.json")
	add_child(scene)
	auto_free(scene)
	_scene = scene
	_driver = UiInteractionDriver.for_scene(scene)
	await _dismiss_consent()
	await _wait_for_player_action()
	await _frames(SETTLE_FRAMES)
	return scene


func _dismiss_consent() -> void:
	if _scene.consent_popup == null or not _scene.consent_popup.is_open():
		return
	await _driver.click_control(_scene.consent_popup.decline_button)
	await _frames(2)


func _open_screen_tab(scene: BattleScene) -> DebugMenuPopup:
	_driver.press_key(KEY_F1)
	await _frames(SETTLE_FRAMES)
	var popup: DebugMenuPopup = scene.debug_menu
	if popup == null or not popup.is_open():
		return null
	var tabs: TabContainer = _tab_container(popup)
	if tabs == null:
		return null
	var report: Dictionary = _driver.click_tab(tabs, "Screen")
	assert_bool(UiInteractionDriver.report_ok(report)).override_failure_message(
		UiInteractionDriver.report_reason(report)
	).is_true()
	await _frames(SETTLE_FRAMES)
	return popup


func _frames(count: int) -> void:
	for i: int in range(count):
		await get_tree().process_frame


# The canvas scale the readout shows, read back the way the readout reads it.
func _canvas_scale(display: DisplayOptionBinding) -> float:
	var raw: Variant = display.display_snapshot().get("canvas_scale")
	if raw is float:
		var value: float = raw
		return value
	return 0.0


# The real button the Screen tab built for a factor, so the test clicks what a tester clicks
# instead of reconstructing one from the payload.
func _oversampling_button(popup: DebugMenuPopup, factor: float) -> Button:
	var raw: Variant = popup.oversampling_buttons.get(factor)
	if raw is Button:
		var button: Button = raw
		return button
	return null


func _wait_for_player_action() -> void:
	for i: int in range(MAX_WAIT_FRAMES):
		var state: GameState = _scene.game_manager.state
		if state != null and state.hand.size() > 0 and state.actions_left > 0:
			return
		await get_tree().process_frame


func _tab_container(root: Node) -> TabContainer:
	for node: Node in root.find_children("*", "TabContainer", true, false):
		return node as TabContainer
	return null


func _remove_tree(path: String) -> void:
	var global: String = ProjectSettings.globalize_path(path)
	if not DirAccess.dir_exists_absolute(global):
		return
	for entry_name: String in DirAccess.get_files_at(global):
		DirAccess.remove_absolute(global.path_join(entry_name))
	DirAccess.remove_absolute(global)
