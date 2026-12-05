class_name PauseMenuPlaytestTest
extends GdUnitTestSuite
## Locks the player's own route through the pause menu: the top bar's Settings icon and the
## Escape key raise it, its four rows do what they say, and the board behind it is blocked
## until the player answers.
##
## Real input only. The menu is the one surface whose rows sit on their own canvas layer over
## a live board, so the questions worth asking are the ones a method-call test cannot see: does
## the scrim actually stop a card drag, does Give Up ask before it ends the run, and does Save
## and Quit leave a run on disk. Every assertion below reads back from Godot's own hit test
## through Tools/UiInteractionDriver.gd.
##
## The checkpoint is a throwaway file: `RunSaveStore` keeps no run in a headless process, so
## the suite points it at `user://` scratch space instead of the player's real save, and the
## quit itself goes through `PauseMenuBinding.quit_handler` so a test never kills the runner.

#region Constants
const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
## A fixed seed, so the dealt hand and the enemy intents are the same on every run.
const SEED: int = 424242
const SETTLE_FRAMES: int = 24
const MAX_WAIT_FRAMES: int = 900
## The intro, the deal and every reaction are animation-driven, and a headless run has no vsync.
const TIME_SCALE: float = 8.0
const SCRATCH_DIR: String = "user://pause_menu_playtest"
#endregion

#region Private Variables
var _scene: BattleScene = null
var _driver: UiInteractionDriver = null
var _save_path: String = ""
var _quits: int = 0
#endregion

#region Harness
func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	_remove_tree(SCRATCH_DIR)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SCRATCH_DIR))
	_save_path = SCRATCH_DIR.path_join("run_save.json")
	RunSaveStore.set_storage_override(_save_path)
	_quits = 0


func after_test() -> void:
	Engine.time_scale = 1.0
	RunSaveStore.set_storage_override("")
	_scene = null
	_driver = null
	_remove_tree(SCRATCH_DIR)


func _remove_tree(path: String) -> void:
	var global: String = ProjectSettings.globalize_path(path)
	if not DirAccess.dir_exists_absolute(global):
		return
	var dir: DirAccess = DirAccess.open(path)
	if dir != null:
		for file_name: String in dir.get_files():
			dir.remove(file_name)
		for sub_name: String in dir.get_directories():
			_remove_tree(path + "/" + sub_name)
	DirAccess.remove_absolute(global)


func _frames(count: int) -> void:
	for _i: int in range(count):
		await get_tree().process_frame
#endregion

#region Mounting
# Mounts the battle scene the way the game does, with every answer file thrown away.
func _open(overrides: Dictionary = {}) -> BattleScene:
	TelemetryConsent.reset_launch_flag()
	TelemetryConsentPopup.reset_launch_flag()
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	var scene: BattleScene = packed.instantiate() as BattleScene
	scene.fixed_seed_override = SEED
	scene.consent_path_override = SCRATCH_DIR.path_join("consent.json")
	scene.audio_settings_path_override = SCRATCH_DIR.path_join("audio.json")
	scene.hotkey_settings_path_override = SCRATCH_DIR.path_join("hotkeys.json")
	scene.controller_settings_path_override = SCRATCH_DIR.path_join("controller.json")
	scene.language_settings_path_override = SCRATCH_DIR.path_join("language.json")
	scene.display_settings_dir_override = SCRATCH_DIR.path_join("display")
	var flags: Dictionary = {RunSaveBinding.FLAG_NAME: true, PauseMenuBinding.FLAG_NAME: true}
	flags.merge(overrides, true)
	scene.flag_overrides = flags
	add_child(scene)
	auto_free(scene)
	_scene = scene
	_driver = UiInteractionDriver.for_scene(scene)
	scene.pause_menu.quit_handler = func() -> void: _quits += 1
	await _dismiss_consent()
	await _wait_for_player_action()
	await _frames(SETTLE_FRAMES)
	return scene


func _dismiss_consent() -> void:
	if _scene == null or _scene.consent_popup == null or not _scene.consent_popup.is_open():
		return
	await _driver.click_control(_scene.consent_popup.decline_button)
	await _frames(2)


func _wait_for_player_action() -> void:
	for _i: int in range(MAX_WAIT_FRAMES):
		if _scene != null and _scene.game_manager != null and _scene.game_manager.state != null \
			and _scene.is_awaiting_player_action():
			return
		await get_tree().process_frame


func _overlay() -> PauseMenuOverlay:
	return _scene.pause_menu.overlay
#endregion

#region The route in and out
func test_the_top_bar_icon_raises_the_pause_menu_and_resume_closes_it() -> void:
	var scene: BattleScene = await _open()
	var overlay: PauseMenuOverlay = _overlay()
	assert_bool(overlay.is_open()).is_false()

	assert_bool(UiInteractionDriver.report_ok(
		_driver.click_control(scene.settings_button))).is_true()
	await _frames(SETTLE_FRAMES)

	# The icon pauses the battle rather than jumping into the options window.
	assert_bool(overlay.is_open()).is_true()
	assert_bool(scene.settings_popup.is_open()).is_false()
	assert_str(overlay.header_label.text).is_equal(PauseMenuOverlay.HEADER_TEXT)

	# The four rows a player reads, in the order they read them.
	var rows: Array[Button] = [
		overlay.resume_button, overlay.settings_button,
		overlay.give_up_button, overlay.save_and_quit_button,
	]
	var titles: Array[String] = [
		PauseMenuOverlay.RESUME_TEXT, PauseMenuOverlay.SETTINGS_TEXT,
		PauseMenuOverlay.GIVE_UP_TEXT, PauseMenuOverlay.SAVE_QUIT_TEXT,
	]
	for index: int in range(rows.size()):
		var row: Button = rows[index]
		assert_object(row).is_not_null()
		assert_bool(UiInteractionDriver.report_ok(_driver.interactable(row))).is_true()
		assert_str(row.text).is_equal(titles[index])

	# The board behind the menu is blocked, which is what stops a drag reaching a unit.
	assert_bool(UiInteractionDriver.report_ok(
		_driver.interactable(scene.end_turn_button))).is_false()

	assert_bool(UiInteractionDriver.report_ok(
		_driver.click_control(overlay.resume_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(overlay.is_open()).is_false()
	assert_bool(UiInteractionDriver.report_ok(
		_driver.interactable(scene.end_turn_button))).is_true()


func test_escape_opens_the_menu_and_closes_it_again() -> void:
	var scene: BattleScene = await _open()
	var overlay: PauseMenuOverlay = _overlay()
	assert_bool(overlay.is_open()).is_false()

	_driver.press_key(KEY_ESCAPE)
	await _frames(SETTLE_FRAMES)
	assert_bool(overlay.is_open()).is_true()
	assert_bool(UiInteractionDriver.report_ok(
		_driver.interactable(scene.end_turn_button))).is_false()

	_driver.press_key(KEY_ESCAPE)
	await _frames(SETTLE_FRAMES)
	assert_bool(overlay.is_open()).is_false()
	assert_bool(UiInteractionDriver.report_ok(
		_driver.interactable(scene.end_turn_button))).is_true()
#endregion

#region Settings, Give Up and Save and Quit
func test_settings_opens_the_options_window_and_closes_the_menu() -> void:
	var scene: BattleScene = await _open()
	var overlay: PauseMenuOverlay = _overlay()
	assert_bool(UiInteractionDriver.report_ok(
		_driver.click_control(scene.settings_button))).is_true()
	await _frames(SETTLE_FRAMES)

	assert_bool(UiInteractionDriver.report_ok(
		_driver.click_control(overlay.settings_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(scene.settings_popup.is_open()).is_true()
	assert_bool(overlay.is_open()).is_false()

	# Cancelling the window hands the board back rather than leaving the menu up behind it.
	assert_bool(UiInteractionDriver.report_ok(
		_driver.click_control(scene.settings_popup.cancel_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(scene.settings_popup.is_open()).is_false()
	assert_bool(overlay.is_open()).is_false()
	assert_bool(UiInteractionDriver.report_ok(
		_driver.interactable(scene.end_turn_button))).is_true()


func test_give_up_asks_before_it_ends_the_run() -> void:
	var scene: BattleScene = await _open()
	var overlay: PauseMenuOverlay = _overlay()
	assert_bool(UiInteractionDriver.report_ok(
		_driver.click_control(scene.settings_button))).is_true()
	await _frames(SETTLE_FRAMES)

	assert_bool(UiInteractionDriver.report_ok(
		_driver.click_control(overlay.give_up_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(overlay.is_confirm_shown()).is_true()
	assert_str(overlay.confirm_label.text).is_equal(PauseMenuOverlay.CONFIRM_TITLE_TEXT)
	# The warning is the whole point of the card: the player is told the run is a loss before
	# the press that ends it, not after.
	assert_str(overlay.confirm_body_label.text).is_equal(PauseMenuOverlay.CONFIRM_BODY_TEXT)
	# The stack is swapped for the card, so neither the rows nor the board answer a pointer.
	assert_bool(UiInteractionDriver.report_ok(
		_driver.interactable(overlay.resume_button))).is_false()
	assert_bool(UiInteractionDriver.report_ok(
		_driver.interactable(scene.end_turn_button))).is_false()

	# "No" changes nothing, and so does Escape.
	assert_bool(UiInteractionDriver.report_ok(
		_driver.click_control(overlay.confirm_no_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(overlay.is_confirm_shown()).is_false()
	assert_bool(scene.game_manager.game_running).is_true()
	assert_bool(UiInteractionDriver.report_ok(
		_driver.click_control(overlay.give_up_button))).is_true()
	await _frames(SETTLE_FRAMES)
	_driver.press_key(KEY_ESCAPE)
	await _frames(SETTLE_FRAMES)
	assert_bool(overlay.is_confirm_shown()).is_false()
	assert_bool(overlay.is_open()).is_true()
	assert_bool(scene.game_manager.game_running).is_true()

	# "Yes" ends the run the way a defeat ends it: result cutscene, no stored run.
	assert_bool(UiInteractionDriver.report_ok(
		_driver.click_control(overlay.give_up_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(UiInteractionDriver.report_ok(
		_driver.click_control(overlay.confirm_yes_button))).is_true()
	assert_bool(await _wait_for_result()).is_true()
	assert_bool(scene.game_manager.game_running).is_false()
	assert_bool(RunSaveStore.new().has_save()).is_false()
#endregion

#region Save and Quit
func test_save_and_quit_keeps_the_run_on_disk_and_leaves_the_game() -> void:
	var scene: BattleScene = await _open()
	var overlay: PauseMenuOverlay = _overlay()
	# The player phase checkpoints itself, so a run is already on disk to keep.
	assert_bool(RunSaveStore.new().has_save()).is_true()
	var before: String = FileAccess.get_file_as_string(_save_path)
	assert_bool(before.is_empty()).is_false()

	assert_bool(UiInteractionDriver.report_ok(
		_driver.click_control(scene.settings_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(UiInteractionDriver.report_ok(
		_driver.click_control(overlay.save_and_quit_button))).is_true()
	await _frames(SETTLE_FRAMES)

	assert_int(_quits).is_equal(1)
	assert_bool(overlay.is_open()).is_false()
	# The run survives the quit: the next launch has something to offer.
	assert_bool(RunSaveStore.new().has_save()).is_true()
	assert_bool(RunSaveStore.new().load_snapshot().is_empty()).is_false()


func test_the_menu_stays_shut_when_its_flag_is_off() -> void:
	var scene: BattleScene = await _open({PauseMenuBinding.FLAG_NAME: false})
	var overlay: PauseMenuOverlay = _overlay()

	# The icon falls back to the options window exactly as it shipped.
	assert_bool(UiInteractionDriver.report_ok(
		_driver.click_control(scene.settings_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(overlay.is_open()).is_false()
	assert_bool(scene.settings_popup.is_open()).is_true()

	assert_bool(UiInteractionDriver.report_ok(
		_driver.click_control(scene.settings_popup.cancel_button))).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(overlay.is_open()).is_false()
#endregion

#region Assertions
func _wait_for_result() -> bool:
	for _i: int in range(MAX_WAIT_FRAMES):
		if _scene != null and _scene.result_overlay != null and _scene.result_overlay.is_showing():
			return true
		await get_tree().process_frame
	return false
#endregion
