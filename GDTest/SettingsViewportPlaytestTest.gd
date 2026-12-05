class_name SettingsViewportPlaytestTest
extends GdUnitTestSuite
## Holds the options window inside the screen the player is actually using.
##
## The UI scale the Accessibility page offers tops out at 150%, which on a 720p screen leaves
## an 853x480 logical viewport - 40 px shorter than the window ships as. The header and the
## footer hung off the bottom edge there, so a player who needs the larger type could see the
## options and had no way to save or cancel them; a page taller than the space it was given
## drew outside the window altogether.
##
## The shipped scene is mounted and the window is opened with a real click on the top bar's
## Settings icon, then measured in the viewport the scale really produces, so a fix that only
## holds at 100% fails here. The scale is set on the window directly, which is exactly what
## Scenes/BattleScene/DisplayOptionBinding.gd does with the saved setting.

const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
const SEED: int = 424242
const MAX_WAIT_FRAMES: int = 900
const SETTLE_FRAMES: int = 24
## Throwaway consent / mix / bind files, so playing the game never overwrites a real answer.
const CONSENT_PATH: String = "user://_viewtest_consent.json"
const AUDIO_PATH: String = "user://_viewtest_audio.json"
const HOTKEY_PATH: String = "user://_viewtest_hotkeys.json"
const DISPLAY_DIR: String = "user://_viewtest_display"
## The largest scale AccessibilitySettings offers, as a multiplier.
const UI_SCALE: float = 1.5
## The battle's intro and deal are animation-driven, and a headless run has no vsync.
const TIME_SCALE: float = 8.0

var _scene: BattleScene
var _driver: UiInteractionDriver


func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DISPLAY_DIR))


func after_test() -> void:
	Engine.time_scale = 1.0
	# The root viewport outlives the scene it was mounted for, so a failed assertion here
	# would otherwise leave every later suite running at 150%.
	get_tree().root.content_scale_factor = 1.0
	BattleSpeedProfile.reset()
	AccessibilityProfile.reset()
	if FileAccess.file_exists(HOTKEY_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(HOTKEY_PATH))
	_remove_tree(DISPLAY_DIR)


func test_settings_window_stays_on_screen_at_150_percent_ui_scale() -> void:
	var scene: BattleScene = await _open()
	var popup: SettingsPopup = scene.settings_popup
	var window: Window = scene.get_window()
	assert_object(window).is_not_null()
	if window == null:
		return
	window.content_scale_factor = UI_SCALE
	await _frames(SETTLE_FRAMES)
	var screen := Rect2(Vector2.ZERO, popup.get_viewport_rect().size)
	assert_float(screen.size.y).is_less(SettingsPopup.PANEL_HEIGHT)

	assert_bool(await _open_options(scene)).is_true()
	assert_bool(screen.encloses(popup.get_global_rect())).is_true()
	# The window's own edges are where the ways out of it live: the X and Restore at the top,
	# Apply and Cancel at the bottom. A panel that is merely "mostly on screen" is a panel a
	# player on a small screen cannot close.
	assert_bool(screen.encloses(popup.header.get_global_rect())).is_true()
	assert_bool(screen.encloses(popup.close_button.get_global_rect())).is_true()
	assert_bool(screen.encloses(popup.restore_button.get_global_rect())).is_true()
	assert_bool(screen.encloses(popup.apply_button.get_global_rect())).is_true()
	assert_bool(screen.encloses(popup.cancel_button.get_global_rect())).is_true()
	assert_bool(UiInteractionDriver.report_ok(_driver.interactable(popup.close_button))).is_true()
	assert_bool(UiInteractionDriver.report_ok(_driver.interactable(popup.cancel_button))).is_true()

	var tabs: TabContainer = _tab_container(popup)
	assert_object(tabs).is_not_null()
	if tabs == null:
		return
	assert_bool(UiInteractionDriver.report_ok(_driver.click_tab(tabs, HotkeysTabView.TAB_TITLE))).is_true()
	await _frames(SETTLE_FRAMES)
	var scroll: ScrollContainer = tabs.get_tab_control(_tab_index(tabs, HotkeysTabView.TAB_TITLE)) as ScrollContainer
	assert_object(scroll).is_not_null()
	if scroll != null:
		assert_float(scroll.get_v_scroll_bar().max_value).is_greater(scroll.size.y)

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(popup.cancel_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(popup.is_open()).is_false()


## A translation is longer than the English it replaced, and the window has to grow to fit
## the controls a player needs while still stopping at the screen's edge. A panel pinned to
## its shipped 560 px would clip Apply and Cancel in German, Russian or Vietnamese, which is
## the one failure a translated build cannot recover from: the ways out of the window are
## gone. The strings are set on the real buttons and the panel is re-fitted, so this reads
## the same rule the window applies when a translated page opens.
func test_a_long_translation_widens_the_window_and_keeps_its_buttons_reachable() -> void:
	var scene: BattleScene = await _open()
	var popup: SettingsPopup = scene.settings_popup
	var window: Window = scene.get_window()
	assert_object(window).is_not_null()
	if window == null:
		return
	window.content_scale_factor = UI_SCALE
	await _frames(SETTLE_FRAMES)
	assert_bool(await _open_options(scene)).is_true()
	var shipped_width: float = popup.custom_minimum_size.x

	popup.apply_button.text = "Übernehmen und schließen"
	popup.cancel_button.text = "Alle Änderungen verwerfen"
	popup.restore_button.text = "Standardeinstellungen wiederherstellen"
	await _frames(2)
	popup._fit_to_viewport()
	await _frames(SETTLE_FRAMES)

	var screen := Rect2(Vector2.ZERO, popup.get_viewport_rect().size)
	assert_bool(screen.encloses(popup.get_global_rect())).is_true()
	assert_bool(screen.encloses(popup.apply_button.get_global_rect())).is_true()
	assert_bool(screen.encloses(popup.cancel_button.get_global_rect())).is_true()
	assert_bool(screen.encloses(popup.restore_button.get_global_rect())).is_true()
	assert_bool(UiInteractionDriver.report_ok(_driver.interactable(popup.apply_button))).is_true()
	assert_bool(UiInteractionDriver.report_ok(_driver.interactable(popup.cancel_button))).is_true()
	assert_float(popup.custom_minimum_size.x).is_greater_equal(shipped_width)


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


func _tab_index(tabs: TabContainer, title: String) -> int:
	for index: int in range(tabs.get_tab_count()):
		if str(tabs.get_tab_title(index)) == title:
			return index
	return -1


func _remove_tree(path: String) -> void:
	var global: String = ProjectSettings.globalize_path(path)
	if not DirAccess.dir_exists_absolute(global):
		return
	for entry_name: String in DirAccess.get_files_at(global):
		DirAccess.remove_absolute(global.path_join(entry_name))
	for entry_name: String in DirAccess.get_directories_at(global):
		_remove_tree(path.path_join(entry_name))
	DirAccess.remove_absolute(global)
