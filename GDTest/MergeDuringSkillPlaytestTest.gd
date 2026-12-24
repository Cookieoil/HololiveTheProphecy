class_name MergeDuringSkillPlaytestTest
extends GdUnitTestSuite
## A merge the player drops while an ally's skill is playing has to reach the turn loop instead of
## vanishing: the hand holds it and the loop runs it the moment the board is handed back.
##
## Both cases mount the shipped scene and drive the pointer through Tools/UiInteractionDriver.gd.
## The ally's Ultimate orb is clicked to open the cast, so the merge is the one drag under test;
## the target prompt it raises is answered with real clicks on the enemies it offers.

const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
## A fixed seed, so the dealt hand and the enemy intents are the same on every run.
const SEED: int = 424242
const MAX_WAIT_FRAMES: int = 900
const SETTLE_FRAMES: int = 24
## The intro, the deal and every reaction are animation-driven, and a headless run has no vsync:
## running the clock faster is how gdUnit's own scene runner buys the same frames more game time.
const TIME_SCALE: float = 8.0
## Throwaway consent / mix / language files, so a case never overwrites a real answer.
const CONSENT_PATH: String = "user://_merge_skill_consent.json"
const AUDIO_PATH: String = "user://_merge_skill_audio.json"
const LANGUAGE_PATH: String = "user://_merge_skill_language.json"
const DISPLAY_DIR: String = "user://_merge_skill_display"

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
	_remove_tree(DISPLAY_DIR)


## The hand used to accept a merge and then drop it on the floor: the target lit its glow and the
## `action_decided` the drop fired had no coroutine parked on it while the ally's cast played. The
## drop now waits on the hand, and the turn loop runs it the moment the cast hands the board back.
func test_a_merge_dropped_while_an_ally_casts_runs_when_the_hand_returns() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = scene.game_manager.state
	var caster: Unit = state.allies[0]
	assert_object(caster).is_not_null()
	caster.gain_moxie(caster.max_moxie)
	await _frames(SETTLE_FRAMES)
	Engine.time_scale = 1.0

	var orb: Control = _orb_for(scene, caster)
	assert_object(orb).is_not_null()
	var cast_report: Dictionary = _driver.click_control(orb)
	assert_bool(UiInteractionDriver.report_ok(cast_report)).is_true()
	var answered: bool = await _answer_the_target_prompt()
	assert_bool(answered).is_true()

	var pair: Array[Card] = _mergeable_pair(state)
	assert_bool(pair.is_empty()).is_false()
	var source: CardUI = _card_ui_for(pair[0])
	var target: CardUI = _card_ui_for(pair[1])
	assert_object(source).is_not_null()
	assert_object(target).is_not_null()
	var merges_before: int = state.merges_left

	var merge_report: Dictionary = _driver.drag_control_to(source, target)
	assert_bool(UiInteractionDriver.report_ok(merge_report)).is_true()
	assert_bool(scene.is_awaiting_player_action()).is_false()
	assert_bool(scene.hand_bar.has_pending_merge()).is_true()

	var second_report: Dictionary = _driver.drag_control_to(source, target)
	assert_bool(UiInteractionDriver.report_ok(second_report)).is_true()
	assert_bool(scene.hand_bar.has_pending_merge()).is_true()
	assert_int(state.merges_left).is_equal(merges_before)
	await _frames(SETTLE_FRAMES)
	assert_float(source.modulate.a).is_greater(0.99)

	var parked: bool = await _wait_until_awaiting()
	assert_bool(parked).is_true()
	assert_int(state.merges_left).is_equal(merges_before - 1)


## The queue must never answer a prompt on the player's behalf: while a skill is asking which unit
## it lands on, a card dropped on another card is refused and the card returns to the hand.
func test_a_merge_dropped_during_a_target_prompt_is_refused() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = scene.game_manager.state
	var caster: Unit = state.allies[0]
	assert_object(caster).is_not_null()
	caster.gain_moxie(caster.max_moxie)
	await _frames(SETTLE_FRAMES)

	var orb: Control = _orb_for(scene, caster)
	assert_object(orb).is_not_null()
	var cast_report: Dictionary = _driver.click_control(orb)
	assert_bool(UiInteractionDriver.report_ok(cast_report)).is_true()
	var prompted: bool = await _wait_for_target_prompt()
	assert_bool(prompted).is_true()

	var pair: Array[Card] = _mergeable_pair(state)
	assert_bool(pair.is_empty()).is_false()
	var source: CardUI = _card_ui_for(pair[0])
	var target: CardUI = _card_ui_for(pair[1])
	assert_object(source).is_not_null()
	assert_object(target).is_not_null()
	var merges_before: int = state.merges_left
	var picked: Array[int] = []
	scene.hand_bar.drag_started.connect(func(_c: Card) -> void: picked.append(1))

	var merge_report: Dictionary = _driver.drag_control_to(source, target)
	assert_bool(UiInteractionDriver.report_ok(merge_report)).is_true()
	assert_int(picked.size()).is_equal(1)
	await _frames(SETTLE_FRAMES)
	assert_bool(scene.hand_bar.has_pending_merge()).is_false()
	assert_int(state.merges_left).is_equal(merges_before)
	assert_float(source.modulate.a).is_greater(0.99)

	await _click_living_enemies()
	var parked: bool = await _wait_until_awaiting()
	assert_bool(parked).is_true()
	assert_int(state.merges_left).is_equal(merges_before)


func _open() -> BattleScene:
	TelemetryConsent.reset_launch_flag()
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	var scene: BattleScene = packed.instantiate() as BattleScene
	scene.fixed_seed_override = SEED
	scene.consent_path_override = CONSENT_PATH
	scene.audio_settings_path_override = AUDIO_PATH
	scene.language_settings_path_override = LANGUAGE_PATH
	scene.display_settings_dir_override = DISPLAY_DIR
	add_child(scene)
	auto_free(scene)
	_scene = scene
	_driver = UiInteractionDriver.for_scene(scene)
	await _dismiss_consent()
	var parked: bool = await _wait_until_awaiting()
	assert_bool(parked).is_true()
	await _frames(SETTLE_FRAMES)
	return scene


func _dismiss_consent() -> void:
	if _scene.consent_popup == null or not _scene.consent_popup.is_open():
		return
	await _driver.click_control(_scene.consent_popup.decline_button)
	await _frames(2)


func _remove_tree(path: String) -> void:
	var global: String = ProjectSettings.globalize_path(path)
	if not DirAccess.dir_exists_absolute(global):
		return
	for file_name: String in DirAccess.get_files_at(global):
		DirAccess.remove_absolute(global.path_join(file_name))
	DirAccess.remove_absolute(global)


func _frames(count: int) -> void:
	for i: int in range(count):
		await get_tree().process_frame


func _wait_until_awaiting() -> bool:
	for i: int in range(MAX_WAIT_FRAMES):
		if _scene.is_awaiting_player_action():
			return true
		await get_tree().process_frame
	return false


func _wait_for_target_prompt() -> bool:
	for i: int in range(MAX_WAIT_FRAMES):
		if not _scene.target_candidates.is_empty():
			return true
		await get_tree().process_frame
	return false


func _answer_the_target_prompt() -> bool:
	var prompted: bool = await _wait_for_target_prompt()
	if not prompted:
		return false
	await _click_living_enemies()
	for i: int in range(MAX_WAIT_FRAMES):
		if _scene.target_candidates.is_empty():
			await _frames(1)
			return true
		await get_tree().process_frame
	return false


func _click_living_enemies() -> void:
	var state: GameState = _scene.game_manager.state
	for index: int in range(state.enemies.size()):
		if state.enemies[index].is_dead:
			continue
		_driver.click_control(_scene.enemies_container.get_child(index) as Control)
		await _frames(4)


func _orb_for(scene: BattleScene, unit: Unit) -> Control:
	for node: Node in scene.battle_overlay.find_children("*", "MoxieOrbUI", true, false):
		var orb: MoxieOrbUI = node as MoxieOrbUI
		if orb != null and orb.unit == unit:
			return orb
	return null


func _mergeable_pair(state: GameState) -> Array[Card]:
	var pair: Array[Card] = []
	for first: int in range(state.hand.size()):
		for second: int in range(first + 1, state.hand.size()):
			if state.can_merge_pair(state.hand[first], state.hand[second]):
				pair.append(state.hand[first])
				pair.append(state.hand[second])
				return pair
	return pair


func _card_ui_for(card: Card) -> CardUI:
	var row: Node = _scene.hand_bar.cards_row
	if row == null:
		return null
	for child: Node in row.get_children():
		var ui: CardUI = child as CardUI
		if ui != null and ui.card == card:
			return ui
	return null

