class_name InventoryPlaytestTest
extends GdUnitTestSuite
## Locks the player's own route through the shared bag: mount the shipped scene, put a few
## components in the bag, then open it with a real click on the Bag button, pick an item up,
## drop it on a cell, craft with a real click on the Craft button, and close with Escape.
##
## Nothing here calls `open()`, `_hold()` or `_on_craft_pressed()` directly. Every step is a real
## `InputEvent` at the coordinate a player aims at, read back through Tools/UiInteractionDriver.gd,
## because the question this suite answers is whether those controls can be reached at all.

const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
## A fixed seed, so the dealt hand is the same on every run.
const SEED: int = 424243
const MAX_WAIT_FRAMES: int = 900
const SETTLE_FRAMES: int = 24
## The intro, the deal and every reaction are animation-driven, and a headless run has no vsync.
const TIME_SCALE: float = 8.0
## Throwaway settings files, so a gate run never overwrites a real answer.
const CONSENT_PATH: String = "user://_bag_playtest_consent.json"
const AUDIO_PATH: String = "user://_bag_playtest_audio.json"
const HOTKEY_PATH: String = "user://_bag_playtest_hotkeys.json"
const CONTROLLER_PATH: String = "user://_bag_playtest_controller.json"
const LANGUAGE_PATH: String = "user://_bag_playtest_language.json"
const DISPLAY_DIR: String = "user://_bag_playtest_display"

var _scene: BattleScene
var _driver: UiInteractionDriver


func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DISPLAY_DIR))


func after_test() -> void:
	Engine.time_scale = 1.0
	AccessibilityProfile.reset()
	BattleSpeedProfile.reset()
	for path: String in [CONSENT_PATH, AUDIO_PATH, HOTKEY_PATH, CONTROLLER_PATH, LANGUAGE_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_remove_tree(DISPLAY_DIR)


func _remove_tree(path: String) -> void:
	var global: String = ProjectSettings.globalize_path(path)
	if not DirAccess.dir_exists_absolute(global):
		return
	for entry_name: String in DirAccess.get_files_at(global):
		DirAccess.remove_absolute(global.path_join(entry_name))
	for entry_name: String in DirAccess.get_directories_at(global):
		_remove_tree(path.path_join(entry_name))
	DirAccess.remove_absolute(global)


func _open(bag_enabled: bool) -> BattleScene:
	TelemetryConsent.reset_launch_flag()
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	assert_object(packed).is_not_null()
	if packed == null:
		return null
	var scene: BattleScene = packed.instantiate() as BattleScene
	scene.fixed_seed_override = SEED
	scene.consent_path_override = CONSENT_PATH
	scene.audio_settings_path_override = AUDIO_PATH
	scene.hotkey_settings_path_override = HOTKEY_PATH
	scene.controller_settings_path_override = CONTROLLER_PATH
	scene.language_settings_path_override = LANGUAGE_PATH
	scene.display_settings_dir_override = DISPLAY_DIR
	scene.flag_overrides = {InventoryBinding.FLAG_NAME: bag_enabled}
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


func _frames(count: int) -> void:
	for i: int in range(count):
		await get_tree().process_frame


func _wait_for_player_action() -> void:
	for i: int in range(MAX_WAIT_FRAMES):
		var state: GameState = _scene.game_manager.state
		if state != null and state.hand.size() > 0 and state.actions_left > 0:
			return
		await get_tree().process_frame


# A real click on `control`, with the driver's own verdict on whether the pointer reached it.
func _click(control: Control) -> void:
	assert_object(control).is_not_null()
	if control == null:
		return
	var report: Dictionary = await _driver.click_control(control)
	assert_bool(UiInteractionDriver.report_ok(report)).override_failure_message(
		UiInteractionDriver.report_reason(report)
	).is_true()
	await _frames(2)


func _bag_button(scene: Node) -> Button:
	return scene.get_node_or_null(
		"HUD/TopBar/Margin/HBox/RightGroup/%s" % InventoryBinding.BUTTON_NAME
	) as Button


## The Bag button opens the window, and Escape closes it again without leaking the press to the
## board behind it.
func test_the_bag_button_opens_the_window_and_escape_closes_it() -> void:
	var scene: BattleScene = await _open(true)
	var binding: InventoryBinding = scene.battle_overlay.inventory_panel
	assert_object(binding).is_not_null()
	assert_bool(binding.is_open()).is_false()

	await _click(_bag_button(scene))
	assert_bool(binding.popup.is_open()).is_true()

	_driver.press_key(KEY_ESCAPE)
	await _frames(4)
	assert_bool(binding.popup.is_open()).is_false()
	assert_bool(scene.settings_popup.is_open()).is_false()


## With the staged flag off the button is not on the bar at all, so a run that is not in the
## experiment cannot open a bag it does not have.
func test_the_button_is_absent_when_the_flag_is_off() -> void:
	var scene: BattleScene = await _open(false)
	var button: Button = _bag_button(scene)
	assert_bool(button != null and button.visible).is_false()
	assert_bool(scene.battle_overlay.inventory_panel.is_open()).is_false()


## A placed item is picked up with a click and put down on another cell with a second click, and
## the run's numbers follow it - the bag is the only thing that changed.
func test_an_item_can_be_picked_up_and_moved_to_another_cell() -> void:
	var scene: BattleScene = await _open(true)
	var state: GameState = scene.game_manager.state
	var shard: PlacedItem = state.grant_item("whetstone")
	assert_object(shard).is_not_null()
	var popup: InventoryPopup = scene.battle_overlay.inventory_panel.popup
	await _click(_bag_button(scene))
	assert_bool(popup.is_open()).is_true()
	await _frames(4)

	await _click(popup.canvas.item_control(shard.instance_id))
	assert_int(popup.held_instance_id()).is_equal(shard.instance_id)

	var target: Vector2i = Vector2i(3, 2)
	await _click(popup.canvas.cell_control(target))
	assert_object(state.inventory.item_at(Vector2i(3, 2))).is_same(shard)
	assert_int(popup.held_instance_id()).is_equal(0)


## Two components and a banner are enough to craft a warblade, and the button that does it is a
## real button in a real list.
func test_a_recipe_is_crafted_from_the_bench() -> void:
	var scene: BattleScene = await _open(true)
	var state: GameState = scene.game_manager.state
	state.grant_item("whetstone")
	state.grant_item("whetstone")
	state.grant_item("banner")
	var popup: InventoryPopup = scene.battle_overlay.inventory_panel.popup
	await _click(_bag_button(scene))
	await _frames(4)

	var craft_button: Button = popup.craft_list.get_node_or_null("Craft_warblade/CraftButton_warblade") as Button
	await _click(craft_button)
	assert_int(state.inventory.owned_count("warblade")).is_equal(1)
	assert_int(state.inventory.owned_count("whetstone")).is_equal(0)
