class_name RunSaveResumePlaytestTest
extends GdUnitTestSuite
## Locks the player's own route back into a stored run: the offer appears when a checkpoint
## exists, it holds the board until it is answered, and the two buttons do what they say.
##
## Real input only. The offer is a modal mounted before any hotkey exists, so the only way to
## know a player can answer it is to click the button at the coordinates a player would aim at -
## which is what caught the consent gate's original full-screen backdrop swallowing every click
## behind it.
##
## The checkpoint itself is a throwaway file: `RunSaveStore` keeps no run in a headless process,
## so the suite points it at `user://` scratch space instead of the player's real save.

#region Constants
const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
## A fixed seed, so the deal, the rolls and the intents agree between the two mounts.
const SEED: int = 424242
const SETTLE_FRAMES: int = 24
const MAX_WAIT_FRAMES: int = 900
## The intro, the deal and every reaction are animation-driven, and a headless run has no vsync.
const TIME_SCALE: float = 8.0
const SCRATCH_DIR: String = "user://run_save_playtest"
const PROMPT_PATH: String = "RunSaveLayer/ResumeRunPrompt"
#endregion

#region Private Variables
var _scene: BattleScene = null
var _driver: UiInteractionDriver = null
var _save_path: String = ""
#endregion

#region Harness
func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	_remove_tree(SCRATCH_DIR)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SCRATCH_DIR))
	_save_path = SCRATCH_DIR.path_join("run_save.json")
	RunSaveStore.set_storage_override(_save_path)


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


func _free_scene() -> void:
	if _scene == null:
		return
	_scene.queue_free()
	_scene = null
	_driver = null
	await _frames(3)


# Mounts the battle scene the way the game does, with every answer file thrown away.
func _open_scene(overrides: Dictionary = {}) -> BattleScene:
	TelemetryConsent.reset_launch_flag()
	TelemetryConsentPopup.reset_launch_flag()
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	var scene: BattleScene = packed.instantiate() as BattleScene
	scene.fixed_seed_override = SEED
	scene.consent_path_override = SCRATCH_DIR.path_join("consent.json")
	scene.audio_settings_path_override = SCRATCH_DIR.path_join("audio.json")
	scene.hotkey_settings_path_override = SCRATCH_DIR.path_join("hotkeys.json")
	scene.language_settings_path_override = SCRATCH_DIR.path_join("language.json")
	scene.display_settings_dir_override = SCRATCH_DIR.path_join("display")
	var flags: Dictionary = {RunSaveBinding.FLAG_NAME: true}
	flags.merge(overrides, true)
	scene.flag_overrides = flags
	add_child(scene)
	auto_free(scene)
	_scene = scene
	_driver = UiInteractionDriver.for_scene(scene)
	await _dismiss_consent()
	return scene


func _dismiss_consent() -> void:
	if _scene == null or _scene.consent_popup == null or not _scene.consent_popup.is_open():
		return
	await _driver.click_control(_scene.consent_popup.decline_button)
	await _frames(2)


func _prompt() -> ResumeRunPrompt:
	if _scene == null:
		return null
	var found: Node = _scene.get_node_or_null(PROMPT_PATH)
	if found is ResumeRunPrompt:
		var prompt: ResumeRunPrompt = found
		return prompt
	return null


func _wait_for_prompt() -> ResumeRunPrompt:
	for _i: int in range(MAX_WAIT_FRAMES):
		var prompt: ResumeRunPrompt = _prompt()
		if prompt != null and prompt.is_open() and prompt.resume_button != null:
			if UiInteractionDriver.report_ok(_driver.interactable(prompt.resume_button)):
				return prompt
		await get_tree().process_frame
	return null


func _wait_for_player_action() -> void:
	for _i: int in range(MAX_WAIT_FRAMES):
		if _scene != null and _scene.game_manager != null and _scene.game_manager.state != null \
			and _scene.is_awaiting_player_action():
			return
		await get_tree().process_frame


func _wait_for_checkpoint() -> void:
	for _i: int in range(MAX_WAIT_FRAMES):
		if FileAccess.file_exists(_save_path):
			return
		await get_tree().process_frame


func _stored_snapshot() -> Dictionary:
	return RunSaveStore.new(_save_path).load_snapshot()


func _write_stored_snapshot(snapshot: Dictionary) -> void:
	assert_bool(RunSaveStore.new(_save_path).save_snapshot(snapshot)).is_true()


func _write_raw_save(text: String) -> void:
	var file: FileAccess = FileAccess.open(_save_path, FileAccess.WRITE)
	assert_object(file).is_not_null()
	file.store_string(text)
	file.close()


func _restored_copy() -> RunSaveSerializer.RestoredRun:
	var db: GameDatabase = DataLoader.db()
	var config: Dictionary = db.config.duplicate()
	config["flag_definitions"] = db.flags
	return RunSaveSerializer.deserialize(_stored_snapshot(), db, config)


func _hand_values(state: GameState) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for card: Card in state.hand:
		parts.append(str(card.current_value))
	return ",".join(parts)


# Ends the turn from the top bar and waits for the board to come back to the player at a later
# turn, so the checkpoint left behind is not just the opening position.
func _end_turn_and_advance() -> void:
	var manager: GameManager = _scene.game_manager
	var before: int = manager.state.turn_number
	await _frames(SETTLE_FRAMES)
	var report: Dictionary = await _driver.click_control(_scene.end_turn_button)
	assert_bool(UiInteractionDriver.report_ok(report)).is_true()
	for _i: int in range(MAX_WAIT_FRAMES):
		if manager.state != null and manager.state.turn_number > before \
			and _scene.is_awaiting_player_action():
			return
		await get_tree().process_frame


# Mounts the scene once, plays a turn and frees it, leaving a checkpoint one turn deep.
func _seed_a_checkpoint() -> void:
	var first: BattleScene = await _open_scene()
	await _wait_for_player_action()
	await _wait_for_checkpoint()
	await _end_turn_and_advance()
	assert_that(first).is_not_null()
	await _free_scene()
#endregion


#region The offer
func test_the_offer_blocks_the_board_and_resumes_the_stored_run() -> void:
	await _seed_a_checkpoint()
	var saved: RunSaveSerializer.RestoredRun = _restored_copy()
	assert_bool(saved.ok).is_true()
	assert_int(saved.state.turn_number).is_greater(0)

	await _open_scene()
	var prompt: ResumeRunPrompt = await _wait_for_prompt()

	assert_object(prompt).is_not_null()
	# Nothing behind the offer may be clickable: answering it is the only way forward.
	var blocked: Dictionary = await _driver.interactable(_scene.end_turn_button)
	assert_bool(UiInteractionDriver.report_ok(blocked)).is_false()

	await _driver.click_control(prompt.resume_button)
	await _wait_for_player_action()
	await _frames(SETTLE_FRAMES)

	assert_object(_prompt()).is_null()
	assert_int(_scene.game_manager.state.turn_number).is_equal(saved.state.turn_number)
	assert_int(_scene.game_manager.state.current_wave).is_equal(saved.state.current_wave)
	assert_str(_hand_values(_scene.game_manager.state)).is_equal(_hand_values(saved.state))
	assert_int(_scene.game_manager.state.actions_left).is_equal(saved.state.actions_left)


func test_new_run_starts_a_fresh_board() -> void:
	await _seed_a_checkpoint()
	var saved: RunSaveSerializer.RestoredRun = _restored_copy()
	assert_bool(saved.ok).is_true()

	await _open_scene()
	var prompt: ResumeRunPrompt = await _wait_for_prompt()
	assert_object(prompt).is_not_null()

	await _driver.click_control(prompt.new_run_button)
	await _wait_for_player_action()
	await _frames(SETTLE_FRAMES)

	assert_object(_prompt()).is_null()
	assert_int(_scene.game_manager.state.turn_number).is_equal(0)
	assert_int(_scene.game_manager.state.current_wave).is_equal(0)


func test_no_offer_appears_without_a_stored_run() -> void:
	var scene: BattleScene = await _open_scene()
	await _wait_for_player_action()

	assert_object(_prompt()).is_null()
	assert_bool(scene.is_awaiting_player_action()).is_true()


func test_the_palette_and_the_options_stay_shut_while_the_offer_is_up() -> void:
	await _seed_a_checkpoint()
	await _open_scene()
	var prompt: ResumeRunPrompt = await _wait_for_prompt()
	assert_object(prompt).is_not_null()

	_driver.press_key(KEY_F1)
	await _frames(2)
	var settings_key: Key = _scene.hotkey_settings.get_key(HotkeySettings.ACTION_SETTINGS)
	if settings_key != KEY_NONE:
		_driver.press_key(settings_key)
		await _frames(2)

	assert_bool(_scene.debug_menu != null and _scene.debug_menu.is_open()).is_false()
	assert_bool(_scene.settings_popup != null and _scene.settings_popup.is_open()).is_false()
	assert_bool(prompt.is_open()).is_true()


func test_a_corrupt_checkpoint_starts_a_fresh_run() -> void:
	_write_raw_save("{ this is not a snapshot")
	var scene: BattleScene = await _open_scene()
	await _wait_for_player_action()

	assert_object(_prompt()).is_null()
	assert_int(scene.game_manager.state.turn_number).is_equal(0)


func test_a_resumed_run_is_flagged_when_the_numbers_moved() -> void:
	await _seed_a_checkpoint()
	var stored: Dictionary = _stored_snapshot()
	assert_bool(stored.is_empty()).is_false()
	stored[RunSaveSerializer.KEY_BALANCE_HASH] = "a-balance-this-build-does-not-have"
	_write_stored_snapshot(stored)

	await _open_scene()
	var prompt: ResumeRunPrompt = await _wait_for_prompt()

	assert_object(prompt).is_not_null()
	assert_bool(prompt.warning_label.visible).is_true()
	assert_bool(prompt.warning_label.text.is_empty()).is_false()


func test_no_offer_appears_when_the_flag_is_off() -> void:
	await _seed_a_checkpoint()
	var before: String = FileAccess.get_file_as_string(_save_path)

	await _open_scene({RunSaveBinding.FLAG_NAME: false})
	await _wait_for_player_action()

	assert_object(_prompt()).is_null()
	assert_str(FileAccess.get_file_as_string(_save_path)).is_equal(before)
#endregion

