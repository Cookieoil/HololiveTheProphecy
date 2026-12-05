class_name DisplayRevertPlaytestTest
extends GdUnitTestSuite
## Locks the display-change countdown and the revert behind it.
##
## Fullscreen, the monitor, the resolution and the aspect ratio can each leave a player
## looking at a black screen or a window they cannot reach, and the options window they would
## fix it from is behind that picture.
##
## The shipped scene is mounted, the change is made with a real click on the Graphics page's
## own switch, and the dialog is answered with a real click on its own button or a real
## Escape. Nothing here calls `pressed.emit()` or a handler directly, so a backdrop left over
## the window, a hit box that collapses, or a confirmation that opens but cannot be answered
## fails here instead of shipping.
##
## The countdown itself is spent with `advance()`: time is not an input event, and waiting
## fifteen real seconds would make the suite depend on the machine it runs on.

const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
const SEED: int = 424242
const MAX_WAIT_FRAMES: int = 900
const SETTLE_FRAMES: int = 24
## Throwaway consent / mix / bind records, so playing the game never overwrites a real answer.
const CONSENT_PATH: String = "user://_revert_consent.json"
const AUDIO_PATH: String = "user://_revert_audio.json"
const HOTKEY_PATH: String = "user://_revert_hotkeys.json"
const DISPLAY_DIR: String = "user://_revert_display"
## An hour of countdown, so the frames a test spends settling cannot expire it: only the test
## that means to spend it calls advance().
const LONG_DURATION: float = 3600.0
const TIME_SCALE: float = 8.0

var _scene: BattleScene
var _driver: UiInteractionDriver


func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DISPLAY_DIR))


func after_test() -> void:
	Engine.time_scale = 1.0
	get_tree().root.content_scale_factor = 1.0
	AccessibilityProfile.reset()
	BattleSpeedProfile.reset()
	if FileAccess.file_exists(HOTKEY_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(HOTKEY_PATH))
	_remove_tree(DISPLAY_DIR)


func test_the_shipped_countdown_is_fifteen_seconds() -> void:
	assert_float(DisplayRevertDialog.DEFAULT_DURATION).is_equal(15.0)
	assert_float(DisplayOptionBinding.new().revert_duration).is_equal(15.0)


## The gesture the confirmation exists for: flip fullscreen, and the picture the player is
## judging is the one they just asked for - so the dialog has to cover the window and the board
## behind it until it is answered, and `Revert` has to be what the keyboard is already on.
func test_a_fullscreen_change_covers_the_window_until_a_button_is_clicked() -> void:
	var scene: BattleScene = await _open()
	var popup: SettingsPopup = scene.settings_popup
	var display: DisplayOptionBinding = scene.display_options
	var graphics: GraphicsTabView = await _open_graphics_page(scene)
	assert_object(graphics).is_not_null()
	if graphics == null:
		return
	assert_bool(display.settings.fullscreen).is_false()

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(graphics.fullscreen_check))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(display.settings.fullscreen).is_true()
	# A scratch record belongs to this runner, which pins its own window: the change lands on
	# the record, and the real window on the test machine is left exactly as it was.
	var mode: int = DisplayServer.window_get_mode()
	assert_bool(mode == DisplayServer.WINDOW_MODE_FULLSCREEN).is_false()
	var dialog: DisplayRevertDialog = display.revert_dialog
	assert_object(dialog).is_not_null()
	if dialog == null:
		return
	assert_bool(dialog.is_open()).is_true()
	assert_object(_focused()).is_same(dialog.revert_button)
	assert_bool(UiInteractionDriver.report_ok(_driver.interactable(popup.cancel_button))).is_false()

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(dialog.revert_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(dialog.is_open()).is_false()
	assert_bool(popup.is_open()).is_true()
	assert_bool(display.settings.fullscreen).is_false()
	assert_bool(graphics.fullscreen_check.button_pressed).is_false()
	assert_bool(UiInteractionDriver.report_ok(_driver.interactable(popup.cancel_button))).is_true()


## Keeping the change is a normal edit from then on: the window stays open and dirty, and
## Cancel still puts the whole visit back, because the new mode was never a special case.
func test_keeping_the_new_mode_leaves_the_window_open_and_cancellable() -> void:
	var scene: BattleScene = await _open()
	var popup: SettingsPopup = scene.settings_popup
	var display: DisplayOptionBinding = scene.display_options
	var graphics: GraphicsTabView = await _open_graphics_page(scene)
	assert_object(graphics).is_not_null()
	if graphics == null:
		return

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(graphics.fullscreen_check))).is_true()
	await _frames(SETTLE_FRAMES)
	var dialog: DisplayRevertDialog = display.revert_dialog
	assert_object(dialog).is_not_null()
	if dialog == null:
		return
	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(dialog.keep_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(dialog.is_open()).is_false()
	assert_bool(popup.is_open()).is_true()
	assert_bool(popup.is_dirty()).is_true()
	assert_bool(display.settings.fullscreen).is_true()

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(popup.cancel_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(display.settings.fullscreen).is_false()


## Doing nothing is the third answer, and it is the one a player who cannot see the screen
## gives: the countdown spends itself and the previous mode comes back on its own.
func test_an_unanswered_change_reverts_itself_when_the_countdown_runs_out() -> void:
	var scene: BattleScene = await _open()
	var popup: SettingsPopup = scene.settings_popup
	var display: DisplayOptionBinding = scene.display_options
	var graphics: GraphicsTabView = await _open_graphics_page(scene)
	assert_object(graphics).is_not_null()
	if graphics == null:
		return

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(graphics.fullscreen_check))).is_true()
	await _frames(SETTLE_FRAMES)
	var dialog: DisplayRevertDialog = display.revert_dialog
	assert_object(dialog).is_not_null()
	if dialog == null:
		return
	# One second of the countdown is one second fewer on the label the player reads. The clock
	# has already been running while the frames settled, so the expected value is read back
	# from it rather than assumed.
	var seconds_before: float = dialog.remaining_seconds()
	dialog.advance(1.0)
	assert_str(dialog.countdown_label.text).is_equal("Reverting in %d s" % int(ceilf(seconds_before - 1.0)))

	dialog.advance(LONG_DURATION)
	await _frames(SETTLE_FRAMES)
	assert_bool(dialog.is_open()).is_false()
	assert_bool(popup.is_open()).is_true()
	assert_bool(display.settings.fullscreen).is_false()
	assert_bool(graphics.fullscreen_check.button_pressed).is_false()


## Escape is the key a panicking player presses, and it must undo the mode change without also
## closing the window they were working in - the second half is what BattleScene's own Escape
## handler would otherwise do to the same press.
func test_escape_reverts_the_mode_without_closing_the_window() -> void:
	var scene: BattleScene = await _open()
	var popup: SettingsPopup = scene.settings_popup
	var display: DisplayOptionBinding = scene.display_options
	var graphics: GraphicsTabView = await _open_graphics_page(scene)
	assert_object(graphics).is_not_null()
	if graphics == null:
		return

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(graphics.fullscreen_check))).is_true()
	await _frames(SETTLE_FRAMES)
	var dialog: DisplayRevertDialog = display.revert_dialog
	assert_object(dialog).is_not_null()
	if dialog == null:
		return
	_driver.press_key(KEY_ESCAPE)
	await _frames(SETTLE_FRAMES)
	assert_bool(dialog.is_open()).is_false()
	assert_bool(popup.is_open()).is_true()
	assert_bool(display.settings.fullscreen).is_false()


## VSync cannot hide the window, so it must not interrupt the player with a countdown either.
func test_a_rendering_option_never_asks_for_confirmation() -> void:
	var scene: BattleScene = await _open()
	var display: DisplayOptionBinding = scene.display_options
	var graphics: GraphicsTabView = await _open_graphics_page(scene)
	assert_object(graphics).is_not_null()
	if graphics == null:
		return
	var vsync_before: String = display.settings.vsync_mode

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(graphics.vsync_next))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(display.settings.vsync_mode != vsync_before).is_true()
	assert_object(display.revert_dialog).is_not_null()
	if display.revert_dialog == null:
		return
	assert_bool(display.revert_dialog.is_open()).is_false()


## The clue a player needs on the page itself: which panel the game opens on. "Monitor (1)" said
## nothing about that, so each row now names its own size and the primary one says so - read back
## from the row the pointer can actually reach, or from the row a single-screen machine locks.
func test_the_graphics_page_names_the_monitor_it_opens_on() -> void:
	var scene: BattleScene = await _open()
	var graphics: GraphicsTabView = await _open_graphics_page(scene)
	assert_object(graphics).is_not_null()
	if graphics == null:
		return
	var option: CanvasDropdown = graphics.display_option
	assert_object(option).is_not_null()
	if option == null:
		return
	var monitors: int = maxi(DisplayServer.get_screen_count(), 1)
	var primary: int = clampi(DisplayServer.get_primary_screen(), 0, monitors - 1)
	assert_int(option.item_count).is_equal(monitors)
	assert_int(option.selected).is_equal(primary)
	assert_str(option.get_item_text(primary)).contains("Primary")
	if monitors > 1:
		assert_bool(UiInteractionDriver.report_ok(_driver.interactable(option))).is_true()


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
	scene.display_options.revert_duration = LONG_DURATION
	return scene


func _open_graphics_page(scene: BattleScene) -> GraphicsTabView:
	var popup: SettingsPopup = scene.settings_popup
	assert_bool(await _open_options(scene)).is_true()
	var tabs: TabContainer = _tab_container(popup)
	assert_object(tabs).is_not_null()
	if tabs == null:
		return null
	assert_bool(UiInteractionDriver.report_ok(_driver.click_tab(tabs, GraphicsTabView.TAB_TITLE))).is_true()
	await _frames(SETTLE_FRAMES)
	return popup.graphics_view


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


func _focused() -> Control:
	if _scene == null or not _scene.is_inside_tree():
		return null
	return _scene.get_viewport().gui_get_focus_owner()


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
