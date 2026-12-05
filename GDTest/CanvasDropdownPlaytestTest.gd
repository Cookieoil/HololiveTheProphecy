class_name CanvasDropdownPlaytestTest
extends GdUnitTestSuite
## Locks the drop-down that is drawn on the board instead of inside an embedded popup.
##
## `OptionButton` puts its list in a `PopupMenu` - a `Window` with a render target of its own, laid
## out at the canvas scale and then composited onto the board. That is the resampling `f31b66e`
## measured for hover tooltips, and it is what softens the list on a monitor whose size is not the
## 1280x720 design frame. `Scenes/HUD/CanvasDropdown.gd` draws the list on the board's own canvas
## instead, on a layer above the options window and below the result cutscene.
##
## Everything here is a real pointer or a real key pushed through `Tools/UiInteractionDriver.gd`:
## the trigger is clicked, the list is read off the layer it is really on, an entry is chosen with a
## click and with the keyboard, and both Escape and a click outside dismiss it. A `pressed.emit()`
## would prove none of that - it would not even build the list.

const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
const SEED: int = 424242
const MAX_WAIT_FRAMES: int = 900
const SETTLE_FRAMES: int = 24
const CONSENT_PATH: String = "user://_dropdown_consent.json"
const AUDIO_PATH: String = "user://_dropdown_audio.json"
const HOTKEY_PATH: String = "user://_dropdown_hotkeys.json"
const DISPLAY_DIR: String = "user://_dropdown_display"
const TIME_SCALE: float = 8.0

var _scene: BattleScene
var _driver: UiInteractionDriver


func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DISPLAY_DIR))


func after_test() -> void:
	Engine.time_scale = 1.0
	get_tree().root.content_scale_factor = 1.0
	BattleSpeedProfile.reset()
	AccessibilityProfile.reset()
	if FileAccess.file_exists(HOTKEY_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(HOTKEY_PATH))
	_remove_tree(DISPLAY_DIR)


## The list is drawn on the board's canvas, so the engine never builds a popup window for it - and
## the entry the pointer lands on really is the entry that was chosen.
func test_the_list_opens_on_the_board_and_a_click_chooses_an_entry() -> void:
	var scene: BattleScene = await _open()
	var option: CanvasDropdown = await _open_aspect_dropdown(scene)
	assert_object(option).is_not_null()
	if option == null:
		return
	assert_int(option.item_count).is_equal(GraphicsSettings.ALL_ASPECTS.size())
	assert_array(_engine_popups(scene)).is_empty()

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(option))).is_true()
	await _frames(2)
	assert_bool(option.is_open()).is_true()
	assert_array(_engine_popups(scene)).is_empty()

	var rows: Node = option.list_rows()
	assert_object(rows).is_not_null()
	if rows == null:
		return
	assert_int(rows.get_child_count()).is_equal(option.item_count)
	var wanted: int = posmod(option.selected + 1, option.item_count)
	var target: Control = rows.get_child(wanted) as Control
	assert_object(target).is_not_null()
	if target == null:
		return
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(target))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_int(option.selected).is_equal(wanted)
	assert_bool(option.is_open()).is_false()
	assert_str(scene.display_options.settings.aspect_ratio).is_equal(option.get_item_text(wanted))


## The list is a menu while it is open: Escape and a click anywhere else both put it away, and the
## page behind is left exactly as it was.
func test_escape_and_a_click_outside_dismiss_the_list_without_choosing() -> void:
	var scene: BattleScene = await _open()
	var option: CanvasDropdown = await _open_aspect_dropdown(scene)
	assert_object(option).is_not_null()
	if option == null:
		return
	var original_aspect: String = scene.display_options.settings.aspect_ratio
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(option))).is_true()
	await _frames(2)
	assert_bool(option.is_open()).is_true()

	_driver.press_key(KEY_ESCAPE)
	await _frames(2)
	assert_bool(option.is_open()).is_false()

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(option))).is_true()
	await _frames(2)
	assert_bool(option.is_open()).is_true()
	_driver.click_at(Vector2(4.0, 4.0))
	await _frames(SETTLE_FRAMES)
	assert_bool(option.is_open()).is_false()
	assert_str(scene.display_options.settings.aspect_ratio).is_equal(original_aspect)


## A pad or a keyboard reaches the list without a pointer: the arrows walk the highlight and the
## accept key takes the entry the highlight is on.
func test_the_keyboard_walks_the_list_and_accept_takes_the_entry() -> void:
	var scene: BattleScene = await _open()
	var option: CanvasDropdown = await _open_aspect_dropdown(scene)
	assert_object(option).is_not_null()
	if option == null:
		return
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(option))).is_true()
	await _frames(2)
	assert_bool(option.is_open()).is_true()
	var wanted: int = posmod(option.selected + 1, option.item_count)

	_driver.press_key(KEY_DOWN)
	_driver.press_key(KEY_ENTER)
	await _frames(SETTLE_FRAMES)
	assert_bool(option.is_open()).is_false()
	assert_int(option.selected).is_equal(wanted)
	assert_str(scene.display_options.settings.aspect_ratio).is_equal(option.get_item_text(wanted))



# Every embedded window under the options window: an OptionButton would have built one, and a list
# drawn on the board must build none.
func _engine_popups(scene: BattleScene) -> Array[Node]:
	var found: Array[Node] = []
	found.append_array(scene.settings_popup.find_children("*", "PopupMenu", true, false))
	found.append_array(scene.settings_popup.find_children("*", "Window", true, false))
	return found


func _open_aspect_dropdown(scene: BattleScene) -> CanvasDropdown:
	assert_bool(await _open_options(scene)).is_true()
	var tabs: TabContainer = _tab_container(scene.settings_popup)
	assert_object(tabs).is_not_null()
	if tabs == null:
		return null
	assert_bool(
		UiInteractionDriver.report_ok(_driver.click_tab(tabs, GraphicsTabView.TAB_TITLE))
	).is_true()
	await _frames(SETTLE_FRAMES)
	return scene.settings_popup.graphics_view.aspect_option


func _open() -> BattleScene:
	TelemetryConsent.reset_launch_flag()
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	var scene: BattleScene = packed.instantiate() as BattleScene
	scene.fixed_seed_override = SEED
	scene.consent_path_override = CONSENT_PATH
	scene.audio_settings_path_override = AUDIO_PATH
	scene.hotkey_settings_path_override = HOTKEY_PATH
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


# The player's route into the options window: the top bar's icon raises the pause menu, and
# the menu's own Settings row raises the window over it.
func _open_options(scene: BattleScene) -> bool:
	if not scene.pause_menu.is_open():
		_driver.click_control(scene.settings_button)
		await _frames(SETTLE_FRAMES)
	var opened: bool = UiInteractionDriver.report_ok(_driver.click_control(scene.pause_menu.overlay.settings_button))
	await _frames(SETTLE_FRAMES)
	return opened


func _frames(count: int) -> void:
	for i: int in range(count):
		await get_tree().process_frame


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
	for entry_name: String in DirAccess.get_directories_at(global):
		_remove_tree(path.path_join(entry_name))
	DirAccess.remove_absolute(global)

