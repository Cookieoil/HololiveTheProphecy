class_name BattleControllerPlaytestTest
extends GdUnitTestSuite
## Locks the player's own pad route through the battle scene: mount the shipped
## scene, then play it with real controller events.
##
## Every step is an `InputEventJoypadButton` pushed through the viewport by
## Tools/UiInteractionDriver.gd, so a binding that only works because a test called
## `handle_button()` would fail here. The options page is opened and tabbed with real
## pointer clicks, and the rebind capture is proven by a real pad press - the one
## path that can be swallowed by a page that is not listening.
##
## Setup is allowed to touch the model (a seeded run, a forced flag): the gesture
## under test is what must go through the pad.

const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
const SEED: int = 424242
const MAX_WAIT_FRAMES: int = 900
const SETTLE_FRAMES: int = 24
const CONSENT_PATH: String = "user://_padtest_consent.json"
const AUDIO_PATH: String = "user://_padtest_audio.json"
const HOTKEY_PATH: String = "user://_padtest_hotkeys.json"
const CONTROLLER_PATH: String = "user://_padtest_controller.json"
## Scratch folder for the General page's two records. A stored pace on the developer's machine
## would otherwise be applied to this battle and halve the animations the pad path waits on.
const GENERAL_DIR: String = "user://_padtest_general"
## The intro, the deal and every reaction are animation-driven, and a headless run has
## no vsync: running the clock faster is how the rest of the suite waits them out.
const TIME_SCALE: float = 8.0

var _scene: BattleScene
var _driver: UiInteractionDriver


func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(GENERAL_DIR))


func after_test() -> void:
	Engine.time_scale = 1.0
	BattleSpeedProfile.reset()
	AccessibilityProfile.reset()
	for path: String in [HOTKEY_PATH, CONTROLLER_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_remove_tree(GENERAL_DIR)


func test_player_opens_the_controller_page_and_reads_its_state() -> void:
	var scene: BattleScene = await _open(0)
	var view: ControllerTabView = await _open_controller_tab(scene)
	assert_object(view).is_not_null()
	assert_bool(view.steam_active()).is_false()
	assert_bool(scene.controller_options.settings.controller_enabled).is_true()

	var chip: Button = view.binding_for(ControllerSettings.ACTION_CONFIRM)
	assert_object(chip).is_not_null()
	assert_bool(chip.disabled).is_false()
	assert_str(chip.text).is_equal("A")
	assert_bool(UiInteractionDriver.report_ok(_driver.interactable(chip))).is_true()
	assert_bool(UiInteractionDriver.report_ok(
		_driver.interactable(view.enabled_check)
	)).is_true()


func test_player_turns_the_pad_off_and_cancel_puts_it_back() -> void:
	var scene: BattleScene = await _open(0)
	var view: ControllerTabView = await _open_controller_tab(scene)
	var clicked: Dictionary = _driver.click_control(view.enabled_check)
	assert_bool(UiInteractionDriver.report_ok(clicked)).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(scene.controller_options.settings.controller_enabled).is_false()
	var chip: Button = view.binding_for(ControllerSettings.ACTION_CONFIRM)
	assert_bool(chip.disabled).is_true()
	# The pad is off, not Steam-locked: the tooltip must point at the switch on this
	# page, because the Steam configurator cannot turn the controller back on.
	assert_str(chip.tooltip_text).contains(ControllerTabView.DISABLED_PROMPT)
	assert_bool(chip.tooltip_text.contains(ControllerTabView.LOCKED_PROMPT)).is_false()

	var cancelled: Dictionary = _driver.click_control(scene.settings_popup.cancel_button)
	assert_bool(UiInteractionDriver.report_ok(cancelled)).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(scene.controller_options.settings.controller_enabled).is_true()


func test_player_rebinds_a_chip_with_a_real_pad_press() -> void:
	var scene: BattleScene = await _open(0)
	var view: ControllerTabView = await _open_controller_tab(scene)
	var chip: Button = view.binding_for(ControllerSettings.ACTION_CONFIRM)
	var pressed: Dictionary = _driver.click_control(chip)
	assert_bool(UiInteractionDriver.report_ok(pressed)).is_true()
	await _frames(4)
	assert_bool(view.is_capturing()).is_true()
	assert_str(view.capturing_action()).is_equal(ControllerSettings.ACTION_CONFIRM)

	_driver.press_joy_button(JOY_BUTTON_BACK)
	await _frames(4)
	assert_bool(view.is_capturing()).is_false()
	var settings: ControllerSettings = scene.controller_options.settings
	assert_int(int(settings.get_button(ControllerSettings.ACTION_CONFIRM))).is_equal(
		int(JOY_BUTTON_BACK)
	)
	assert_str(chip.text).is_equal("Back")


func test_steam_input_locks_every_chip_and_says_so() -> void:
	var scene: BattleScene = await _open(1)
	var view: ControllerTabView = await _open_controller_tab(scene)
	assert_bool(view.steam_active()).is_true()
	assert_bool(view.steam_status_label.text.contains("Steam Input")).is_true()

	for action_id: String in ControllerSettings.ACTIONS:
		var locked_chip: Button = view.binding_for(action_id)
		assert_object(locked_chip).is_not_null()
		assert_bool(locked_chip.disabled).is_true()

	var confirm_chip: Button = view.binding_for(ControllerSettings.ACTION_CONFIRM)
	_driver.click_control(confirm_chip)
	await _frames(4)
	assert_bool(view.is_capturing()).is_false()


func test_player_selects_a_card_cancels_it_and_runs_a_turn_from_the_pad() -> void:
	var scene: BattleScene = await _open(0)
	var state: GameState = scene.game_manager.state
	var pad: BattleControllerInput = scene.controller_options.input

	_driver.press_joy_button(JOY_BUTTON_A)
	await _frames(4)
	assert_bool(pad.is_selection_active()).is_true()
	assert_object(pad.selected_card()).is_not_null()

	_driver.press_joy_button(JOY_BUTTON_B)
	await _frames(4)
	assert_bool(pad.is_selection_active()).is_false()

	var merges_before: int = state.merges_left
	_driver.press_joy_button(JOY_BUTTON_LEFT_SHOULDER)
	await _frames(SETTLE_FRAMES)
	assert_int(state.merges_left).is_equal(merges_before + 1)

	var turn_before: int = state.turn_number
	_driver.press_joy_button(JOY_BUTTON_RIGHT_SHOULDER)
	assert_bool(await _wait_for_turn(turn_before)).is_true()


func test_the_ally_outline_goes_out_when_the_pad_cursor_returns_to_the_hand() -> void:
	var scene: BattleScene = await _open(0)
	var pad: BattleControllerInput = scene.controller_options.input

	_driver.press_joy_button(JOY_BUTTON_A)
	await _frames(4)
	assert_int(int(pad.area())).is_equal(int(BattleControllerInput.Area.ALLY))
	var picked: Card = pad.selected_card()
	assert_object(picked).is_not_null()
	assert_object(pad.glowing_ally()).is_not_null()

	_driver.press_joy_button(JOY_BUTTON_DPAD_DOWN)
	await _frames(4)
	assert_int(int(pad.area())).is_equal(int(BattleControllerInput.Area.HAND))
	assert_object(pad.glowing_ally()).is_null()
	# The card stays in hand: moving the cursor is how the player picks a merge
	# partner, it must never drop what they are carrying.
	assert_object(pad.selected_card()).is_same(picked)


func test_the_pad_cancel_steps_back_from_the_give_up_card() -> void:
	var scene: BattleScene = await _open(0)
	var overlay: PauseMenuOverlay = scene.pause_menu.overlay
	_driver.press_joy_button(JOY_BUTTON_START)
	await _frames(SETTLE_FRAMES)
	assert_bool(overlay.is_open()).is_true()

	assert_bool(UiInteractionDriver.report_ok(
		_driver.click_control(overlay.give_up_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(overlay.is_confirm_shown()).is_true()

	# B steps the warning back to the stack, the way Escape does: a pad-only player must not lose
	# the run to a Cancel that was meant to back out of a question they had not answered.
	_driver.press_joy_button(JOY_BUTTON_B)
	await _frames(SETTLE_FRAMES)
	assert_bool(overlay.is_confirm_shown()).is_false()
	assert_bool(overlay.is_open()).is_true()
	assert_bool(scene.game_manager.game_running).is_true()

	_driver.press_joy_button(JOY_BUTTON_B)
	await _frames(SETTLE_FRAMES)
	assert_bool(overlay.is_open()).is_false()
	assert_bool(scene.game_manager.game_running).is_true()



func _open(steam_override: int) -> BattleScene:
	TelemetryConsent.reset_launch_flag()
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	var scene: BattleScene = packed.instantiate() as BattleScene
	scene.fixed_seed_override = SEED
	scene.consent_path_override = CONSENT_PATH
	scene.audio_settings_path_override = AUDIO_PATH
	scene.hotkey_settings_path_override = HOTKEY_PATH
	scene.controller_settings_path_override = CONTROLLER_PATH
	scene.language_settings_path_override = GENERAL_DIR.path_join("language.json")
	scene.steam_input_override = steam_override
	# Gamepad play stays behind a kill switch, so the test forces the flag on and
	# plays the pad path deliberately instead of depending on a rollout bucket.
	scene.flag_overrides = {BattleScene.CONTROLLER_FLAG: true}
	add_child(scene)
	auto_free(scene)
	_scene = scene
	_driver = UiInteractionDriver.for_scene(scene)
	await _dismiss_consent()
	await _wait_for_player_action()
	await _frames(SETTLE_FRAMES)
	return scene


# Opens the window the way a player does and clicks the Controller tab header, so a
# page that cannot be reached with the pointer fails here rather than in the editor.
func _open_controller_tab(scene: BattleScene) -> ControllerTabView:
	var popup: SettingsPopup = scene.settings_popup
	await _open_options(scene)
	var clicked: Dictionary = _driver.click_tab(_tab_container(popup), ControllerTabView.TAB_TITLE)
	assert_bool(UiInteractionDriver.report_ok(clicked)).is_true()
	await _frames(SETTLE_FRAMES)
	assert_str(popup.current_tab_title()).is_equal(ControllerTabView.TAB_TITLE)
	return popup.controller_view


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


func _wait_for_turn(turn_before: int) -> bool:
	for i: int in range(MAX_WAIT_FRAMES):
		var state: GameState = _scene.game_manager.state
		if state != null and state.turn_number > turn_before:
			return true
		await get_tree().process_frame
	return false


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
