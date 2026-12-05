class_name AccessibilityPlaytestTest
extends GdUnitTestSuite
## Locks the three accessibility switches through the only route a player has into them.
##
## The shipped scene is mounted, the options window is opened with a real click, the
## Accessibility page is reached by clicking its own tab, and each switch is flipped with a
## real click at the coordinates a player aims at. What is asserted afterwards is the board
## behind the window: the log repaints, a unit's intent badge restyles where it stands, and
## Cancel hands every one of them back. A preview that reaches the record but never the
## screen would pass a model-only test and still fail the player it exists for, so nothing
## here calls a handler or emits a signal by hand.

const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
const SEED: int = 424242
const MAX_WAIT_FRAMES: int = 900
const SETTLE_FRAMES: int = 24
## Throwaway consent / mix / bind records, so playing the game never overwrites a real answer.
const CONSENT_PATH: String = "user://_accessibility_consent.json"
const AUDIO_PATH: String = "user://_accessibility_audio.json"
const HOTKEY_PATH: String = "user://_accessibility_hotkeys.json"
const DISPLAY_DIR: String = "user://_accessibility_display"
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


func _open() -> BattleScene:
	TelemetryConsent.reset_launch_flag()
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	var scene: BattleScene = packed.instantiate() as BattleScene
	scene.fixed_seed_override = SEED
	scene.consent_path_override = CONSENT_PATH
	scene.audio_settings_path_override = AUDIO_PATH
	scene.hotkey_settings_path_override = HOTKEY_PATH
	scene.display_settings_dir_override = DISPLAY_DIR
	# The General page's two records share one scratch folder: the pacing is written beside the
	# language choice, so redirecting one redirects both.
	scene.language_settings_path_override = DISPLAY_DIR.path_join("language.json")
	add_child(scene)
	auto_free(scene)
	_scene = scene
	_driver = UiInteractionDriver.for_scene(scene)
	await _dismiss_consent()
	await _wait_for_player_action()
	await _frames(SETTLE_FRAMES)
	return scene


func _open_accessibility_page(scene: BattleScene) -> AccessibilityTabView:
	var popup: SettingsPopup = scene.settings_popup
	assert_bool(await _open_options(scene)).is_true()
	var tabs: TabContainer = _tab_container(popup)
	assert_object(tabs).is_not_null()
	if tabs == null:
		return null
	assert_bool(UiInteractionDriver.report_ok(
		_driver.click_tab(tabs, AccessibilityTabView.TAB_TITLE)
	)).is_true()
	await _frames(SETTLE_FRAMES)
	return popup.accessibility_view


func _first_unit_ui(scene: BattleScene) -> UnitUI:
	for uui: UnitUI in scene.battle_overlay._units_to_ui.values():
		if uui != null and is_instance_valid(uui):
			return uui
	return null


## The gesture these switches exist for: a player opens the window, clicks each switch, and
## watches the board behind it answer. High-contrast text has to reach the log *and* a badge
## that is already on screen, and Cancel has to leave the board exactly as it was found.
func test_the_switches_repaint_the_board_and_cancel_hands_it_back() -> void:
	var scene: BattleScene = await _open()
	var popup: SettingsPopup = scene.settings_popup
	var display: DisplayOptionBinding = scene.display_options
	assert_object(display).is_not_null()
	var page: AccessibilityTabView = await _open_accessibility_page(scene)
	assert_object(page).is_not_null()
	if page == null:
		return

	assert_bool(UiInteractionDriver.report_ok(_driver.interactable(page.high_contrast_check))).is_true()
	assert_bool(UiInteractionDriver.report_ok(_driver.interactable(page.reduced_motion_check))).is_true()
	assert_bool(UiInteractionDriver.report_ok(_driver.interactable(page.reduce_flashes_check))).is_true()
	var badge: UnitUI = _first_unit_ui(scene)
	assert_object(badge).is_not_null()
	if badge != null:
		assert_int(badge.intent_label.get_theme_constant("outline_size")).is_equal(
			UnitUI.INTENT_OUTLINE_SIZE
		)

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(page.high_contrast_check))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(display.accessibility.high_contrast_text).is_true()
	assert_bool(AccessibilityProfile.high_contrast_text).is_true()
	assert_bool(scene.log_label.has_theme_color_override("default_color")).is_true()
	if badge != null:
		assert_int(badge.intent_label.get_theme_constant("outline_size")).is_equal(
			UnitUI.INTENT_OUTLINE_SIZE_CONTRAST
		)

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(page.reduced_motion_check))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(display.accessibility.reduced_motion).is_true()
	assert_bool(AccessibilityProfile.reduced_motion).is_true()

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(page.reduce_flashes_check))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(display.accessibility.reduce_flashes).is_true()
	assert_bool(AccessibilityProfile.reduce_flashes).is_true()

	assert_bool(UiInteractionDriver.report_ok(_driver.click_control(popup.cancel_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(popup.is_open()).is_false()
	assert_bool(display.accessibility.high_contrast_text).is_false()
	assert_bool(AccessibilityProfile.high_contrast_text).is_false()
	assert_bool(AccessibilityProfile.reduced_motion).is_false()
	assert_bool(AccessibilityProfile.reduce_flashes).is_false()
	assert_bool(scene.log_label.has_theme_color_override("default_color")).is_false()
	if badge != null:
		assert_int(badge.intent_label.get_theme_constant("outline_size")).is_equal(
			UnitUI.INTENT_OUTLINE_SIZE
		)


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
