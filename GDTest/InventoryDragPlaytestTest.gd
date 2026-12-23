class_name InventoryDragPlaytestTest
extends GdUnitTestSuite
## Locks the bag's drag gestures through real input: a piece lifted off the grid hangs where the
## hand picked it up, the grid keeps the landing cell lit while the pointer crosses the gap between
## two cells, and a hold cancelled with Escape puts the piece back on the grid as the player can
## reach it.
##
## Nothing here calls `_hold()` or `_drop_origin_cell()` directly. Every step is a real `InputEvent`
## at the coordinate a player aims at, read back through `Tools/UiInteractionDriver.gd`.

#region Constants
const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
const SEED: int = 424246
const MAX_WAIT_FRAMES: int = 900
const SETTLE_FRAMES: int = 24
## The intro, the deal and every reaction are animation-driven, and a headless run has no vsync.
const TIME_SCALE: float = 8.0
## Throwaway settings files, so a gate run never overwrites a real answer.
const CONSENT_PATH: String = "user://_bag_drag_consent.json"
const AUDIO_PATH: String = "user://_bag_drag_audio.json"
const HOTKEY_PATH: String = "user://_bag_drag_hotkeys.json"
const CONTROLLER_PATH: String = "user://_bag_drag_controller.json"
const LANGUAGE_PATH: String = "user://_bag_drag_language.json"
const DISPLAY_DIR: String = "user://_bag_drag_display"
#endregion

#region Private Variables
var _scene: BattleScene
var _driver: UiInteractionDriver
#endregion

#region Lifecycle Methods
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
#endregion

#region Tests
## An L-shaped piece picked up by a tile away from its first cell does not jump its corner under the
## pointer: the piece hangs where the hand grabbed it, the grid glows on the cells it would fill,
## and clicking the cell under the grabbed tile lands it on that highlighted origin.
func test_a_piece_lifted_by_its_far_tile_hangs_there_and_lands_on_the_highlighted_cells() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var clasp: PlacedItem = state.grant_item("warding_clasp")
	assert_object(clasp).is_not_null()
	if clasp == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	var far: Control = popup.canvas.find_child(
		"Tile_%d_1_1" % clasp.instance_id, true, false
	) as Control
	assert_object(far).is_not_null()
	if far == null:
		return
	await _click(far)
	assert_int(popup.held_instance_id()).is_equal(clasp.instance_id)
	var origin_cell: Control = popup.canvas.cell_control(Vector2i(0, 0))
	assert_object(origin_cell).is_not_null()
	if origin_cell == null:
		return
	assert_bool(
		popup.held_preview.content_position().is_equal_approx(
			origin_cell.get_global_rect().position
		)
	).is_true()

	var target: Vector2i = Vector2i(4, 4)
	var target_cell: Control = popup.canvas.cell_control(target)
	assert_object(target_cell).is_not_null()
	if target_cell == null:
		return
	_driver.hover_control(target_cell)
	await _frames(2)
	var origin: Vector2i = Vector2i(3, 3)
	var origin_box: Control = popup.canvas.cell_control(origin)
	assert_object(origin_box).is_not_null()
	if origin_box == null:
		return
	assert_bool(
		popup.held_preview.content_position().is_equal_approx(
			origin_box.get_global_rect().position
		)
	).is_true()
	var corner: Control = popup.canvas.find_child("Ghost_0_0", true, false) as Control
	var foot: Control = popup.canvas.find_child("Ghost_1_1", true, false) as Control
	assert_object(corner).is_not_null()
	assert_object(foot).is_not_null()
	if corner != null:
		assert_bool(
			corner.get_global_rect().position.is_equal_approx(origin_box.get_global_rect().position)
		).is_true()
	if foot != null:
		assert_bool(
			foot.get_global_rect().position.is_equal_approx(target_cell.get_global_rect().position)
		).is_true()

	await _click(target_cell)
	assert_int(popup.held_instance_id()).is_equal(0)
	assert_vector(clasp.origin).is_equal(origin)
	assert_object(state.inventory.item_at(origin)).is_same(clasp)


## The three pixels between two cells are still part of the grid: a held piece crossing a gap keeps
## the landing cell lit instead of flickering off, so the highlight never blinks as the pointer
## travels from one slot to the next.
func test_hovering_the_gap_between_cells_keeps_the_landing_cell_lit() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var shard: PlacedItem = state.grant_item("whetstone")
	assert_object(shard).is_not_null()
	if shard == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	await _click(popup.canvas.item_control(shard.instance_id))
	var cell: Control = popup.canvas.cell_control(Vector2i(2, 2))
	assert_object(cell).is_not_null()
	if cell == null:
		return
	var gap: Vector2 = Vector2(
		cell.get_global_rect().end.x + 1.0, cell.get_global_rect().get_center().y
	)
	_driver.move_to(gap)
	await _frames(2)
	var ghost: Control = popup.canvas.find_child("Ghost_0_0", true, false) as Control
	assert_object(ghost).is_not_null()
	if ghost != null:
		assert_bool(
			ghost.get_global_rect().position.is_equal_approx(cell.get_global_rect().position)
		).is_true()


## A piece pulled past the top-left edge by a tile other than its corner reads refused instead of
## losing its landing: the highlight marks the cells of it that are inside the bag in the refusal
## colour, the carried piece wears its refusal tint, and a click on the cell it hangs over places
## nothing until the pointer carries it back onto the grid.
func test_a_piece_dragged_past_the_grids_edge_reads_refused() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var bulwark: PlacedItem = state.grant_item("bulwark")
	assert_object(bulwark).is_not_null()
	if bulwark == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	var far: Control = popup.canvas.find_child(
		"Tile_%d_1_1" % bulwark.instance_id, true, false
	) as Control
	assert_object(far).is_not_null()
	if far == null:
		return
	await _click(far)
	assert_int(popup.held_instance_id()).is_equal(bulwark.instance_id)
	var corner: Control = popup.canvas.cell_control(Vector2i(0, 0))
	assert_object(corner).is_not_null()
	if corner == null:
		return
	_driver.hover_control(corner)
	await _frames(2)
	assert_bool(popup.held_preview.placement_valid()).is_false()
	var refused: Control = popup.canvas.find_child("Ghost_1_1", true, false) as Control
	assert_object(refused).is_not_null()
	if refused != null:
		assert_bool(
			refused.get_global_rect().position.is_equal_approx(corner.get_global_rect().position)
		).is_true()
	assert_object(popup.canvas.find_child("Ghost_0_0", true, false)).is_null()
	await _click(corner)
	assert_int(popup.held_instance_id()).is_equal(bulwark.instance_id)
	assert_vector(bulwark.origin).is_equal(Vector2i(0, 0))
	var target: Control = popup.canvas.cell_control(Vector2i(3, 3))
	_driver.hover_control(target)
	await _frames(2)
	assert_bool(popup.held_preview.placement_valid()).is_true()
	var landing: Control = popup.canvas.find_child("Ghost_0_0", true, false) as Control
	var landing_cell: Control = popup.canvas.cell_control(Vector2i(2, 2))
	assert_object(landing).is_not_null()
	assert_object(landing_cell).is_not_null()
	if landing != null and landing_cell != null:
		assert_bool(
			landing.get_global_rect().position.is_equal_approx(
				landing_cell.get_global_rect().position
			)
		).is_true()
	_driver.press_key(KEY_ESCAPE)
	await _frames(2)
	assert_int(popup.held_instance_id()).is_equal(0)


## Cancelling a hold with Escape puts the lifted piece back on the grid whole: the tile the player
## picked up is solid and reachable again, instead of staying the faint, input-ignoring ghost the
## lift left behind until something else redrew the bag.
func test_cancelling_a_hold_restores_the_lifted_item_to_the_grid() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var buckler: PlacedItem = state.grant_item("buckler")
	assert_object(buckler).is_not_null()
	if buckler == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	await _click(popup.canvas.item_control(buckler.instance_id))
	assert_int(popup.held_instance_id()).is_equal(buckler.instance_id)
	var lifted: Control = popup.canvas.item_control(buckler.instance_id)
	assert_object(lifted).is_not_null()
	if lifted != null:
		assert_float(lifted.modulate.a).is_equal_approx(InventoryGridCanvas.HELD_ALPHA, 0.001)
	_driver.press_key(KEY_ESCAPE)
	await _frames(2)
	assert_int(popup.held_instance_id()).is_equal(0)
	assert_bool(popup.held_preview.has_item()).is_false()
	var restored: Control = popup.canvas.item_control(buckler.instance_id)
	assert_object(restored).is_not_null()
	if restored == null:
		return
	assert_float(restored.modulate.a).is_equal(1.0)
	var report: Dictionary = _driver.interactable(restored)
	assert_bool(UiInteractionDriver.report_ok(report)).override_failure_message(
		UiInteractionDriver.report_reason(report)
	).is_true()
#endregion


#region Private Methods
func _open() -> BattleScene:
	TelemetryConsent.reset_launch_flag()
	var packed: PackedScene = load(SCENE_PATH) as PackedScene
	var scene: BattleScene = packed.instantiate() as BattleScene
	scene.fixed_seed_override = SEED
	scene.consent_path_override = CONSENT_PATH
	scene.audio_settings_path_override = AUDIO_PATH
	scene.hotkey_settings_path_override = HOTKEY_PATH
	scene.controller_settings_path_override = CONTROLLER_PATH
	scene.language_settings_path_override = LANGUAGE_PATH
	scene.display_settings_dir_override = DISPLAY_DIR
	scene.flag_overrides = {InventoryBinding.FLAG_NAME: true}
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


func _clear_bag(scene: BattleScene) -> GameState:
	var state: GameState = scene.game_manager.state
	state.inventory.clear()
	state.sync_inventory_modifiers()
	return state


func _show_bag(scene: BattleScene) -> InventoryPopup:
	var popup: InventoryPopup = scene.battle_overlay.inventory_panel.popup
	await _click(_bag_button(scene))
	await _frames(4)
	assert_bool(popup.is_open()).is_true()
	return popup


func _frames(count: int) -> void:
	for i: int in range(count):
		await get_tree().process_frame


func _wait_for_player_action() -> void:
	for i: int in range(MAX_WAIT_FRAMES):
		var state: GameState = _scene.game_manager.state
		if state != null and state.hand.size() > 0 and state.actions_left > 0:
			return
		await get_tree().process_frame


func _remove_tree(path: String) -> void:
	var global: String = ProjectSettings.globalize_path(path)
	if not DirAccess.dir_exists_absolute(global):
		return
	for entry_name: String in DirAccess.get_files_at(global):
		DirAccess.remove_absolute(global.path_join(entry_name))
	for entry_name: String in DirAccess.get_directories_at(global):
		_remove_tree(path.path_join(entry_name))
	DirAccess.remove_absolute(global)
#endregion
