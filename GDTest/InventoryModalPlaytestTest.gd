class_name InventoryModalPlaytestTest
extends GdUnitTestSuite
## Locks the modal contract of the bag window and the pile viewer through real input: the board's
## own hotkeys, pad and board clicks stay inert while a modal is up, no control in the bag can take
## the keyboard, and a bag that changes under it releases the piece in hand and the host the
## inspector holds.
##
## Split from `InventoryGuardPlaytestTest` because that suite reached the file ceiling: the guard
## suite pins what a gesture does to the bag, this one pins what the board may do while the window
## owns the screen.

#region Constants
const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
## The guard suite's own seed, so both suites open the same board and a change in one is the only
## difference between their runs.
const SEED: int = 424245
const MAX_WAIT_FRAMES: int = 900
const SETTLE_FRAMES: int = 24
## The intro, the deal and every reaction are animation-driven, and a headless run has no vsync.
const TIME_SCALE: float = 8.0
## Throwaway settings files, so a gate run never overwrites a real answer. Named apart from the
## guard suite's, so a run of both never has one suite deleting the other's answers.
const CONSENT_PATH: String = "user://_bag_modal_consent.json"
const AUDIO_PATH: String = "user://_bag_modal_audio.json"
const HOTKEY_PATH: String = "user://_bag_modal_hotkeys.json"
const CONTROLLER_PATH: String = "user://_bag_modal_controller.json"
const LANGUAGE_PATH: String = "user://_bag_modal_language.json"
const DISPLAY_DIR: String = "user://_bag_modal_display"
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
## The window is modal and read on the keyboard, so nothing in it may take focus: a focused button
## eats the Space/Enter the board's own hotkeys read, and the bag's X closing on one is a window
## shutting under a press aimed at a cell. The walk is the whole subtree, so a control added later
## has to answer this case rather than slip past two named buttons.
func test_no_control_in_the_bag_window_takes_keyboard_focus() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	assert_object(state).is_not_null()
	var host: PlacedItem = state.grant_item("banner")
	assert_object(host).is_not_null()
	if host == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	await _click(popup.stash_view.tab_button(InventoryStashView.Tab.STONES))
	await _click(popup.sidebar.craft_button)
	_driver.hover_control(popup.canvas.item_control(host.instance_id))
	await _frames(2)
	var offenders: Array[Control] = []
	_focusable_controls(popup, offenders)
	assert_int(offenders.size()).override_failure_message(
		"focusable controls inside the bag: %s" % _names_of(offenders)
	).is_equal(0)
	var owner: Control = scene.get_viewport().gui_get_focus_owner()
	assert_bool(owner != null and popup.is_ancestor_of(owner)).is_false()


## The bag is a window the player is reading, so the board's own keys must not act behind it: an
## End Turn or a card key spent there answers a board the window is covering. The same End Turn key
## ends the turn once the bag is shut again, so a dead key cannot pass this for an open one. The
## Settings key is rebound off Escape so the window's own Escape handler cannot mask the refusal.
func test_combat_hotkeys_do_not_fire_while_the_bag_is_open() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	assert_object(state).is_not_null()
	assert_bool(scene.is_awaiting_player_action()).is_true()
	scene.hotkey_settings.bind_key(HotkeySettings.ACTION_SETTINGS, KEY_TAB)
	var turn: int = state.turn_number
	var hand: int = state.hand.size()
	var popup: InventoryPopup = await _show_bag(scene)
	_driver.press_key(KEY_F)
	_driver.press_key(KEY_1)
	_driver.press_key(KEY_D)
	_driver.press_key(KEY_TAB)
	await _frames(4)
	assert_bool(popup.is_open()).is_true()
	assert_bool(scene.is_awaiting_player_action()).is_true()
	assert_int(state.turn_number).is_equal(turn)
	assert_int(state.hand.size()).is_equal(hand)
	assert_bool(scene.hotkeys.is_selection_active()).is_false()
	assert_bool(scene.pause_menu.is_open()).is_false()
	assert_object(scene.settings_popup).is_not_null()
	if scene.settings_popup == null:
		return
	assert_bool(scene.settings_popup.is_open()).is_false()
	_driver.press_key(KEY_I)
	await _frames(3)
	assert_bool(popup.is_open()).is_false()
	_driver.press_key(KEY_F)
	await _frames(4)
	assert_bool(scene.is_awaiting_player_action()).is_false()


## A pad routed through the same turn loop must be inert behind the bag too: the shoulder keys end
## the turn and convert, and Start raises the pause menu. The same End Turn shoulder ends the turn
## once the bag is shut again, so a dead pad cannot pass this for a live one.
func test_the_gamepad_does_not_fire_while_the_bag_is_open() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	assert_object(state).is_not_null()
	assert_bool(scene.is_awaiting_player_action()).is_true()
	var turn: int = state.turn_number
	var hand: int = state.hand.size()
	var popup: InventoryPopup = await _show_bag(scene)
	_driver.press_joy_button(JOY_BUTTON_RIGHT_SHOULDER)
	_driver.press_joy_button(JOY_BUTTON_LEFT_SHOULDER)
	_driver.press_joy_button(JOY_BUTTON_START)
	await _frames(4)
	assert_bool(popup.is_open()).is_true()
	assert_bool(scene.is_awaiting_player_action()).is_true()
	assert_int(state.turn_number).is_equal(turn)
	assert_int(state.hand.size()).is_equal(hand)
	assert_bool(scene.pause_menu.is_open()).is_false()
	_driver.press_key(KEY_I)
	await _frames(3)
	assert_bool(popup.is_open()).is_false()
	_driver.press_joy_button(JOY_BUTTON_RIGHT_SHOULDER)
	await _frames(4)
	assert_bool(scene.is_awaiting_player_action()).is_false()


## A bag that changes from under an open window - a debug grant, a wave rebuild - can take the
## piece the player is carrying and the host the viewer is locked on with it: both the hand and
## the lock have to be let go, or the ghost, the stuck slab and the frozen viewer outlive the bag.
func test_a_bag_change_that_removes_the_held_piece_releases_the_hand() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var carried: PlacedItem = state.grant_item("banner")
	var host: PlacedItem = state.grant_item("warblade")
	assert_object(carried).is_not_null()
	assert_object(host).is_not_null()
	if carried == null or host == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	var overlay: HudTooltipOverlay = scene.get_node_or_null(
		InventoryBinding.TOOLTIP_OVERLAY_PATH
	) as HudTooltipOverlay
	assert_object(overlay).is_not_null()
	if overlay == null:
		return
	var lock_report: Dictionary = _driver.double_click_control(
		popup.canvas.item_control(host.instance_id)
	)
	assert_bool(UiInteractionDriver.report_ok(lock_report)).override_failure_message(
		UiInteractionDriver.report_reason(lock_report)
	).is_true()
	await _frames(2)
	assert_bool(popup.inspector.is_locked()).is_true()
	await _click(popup.canvas.item_control(carried.instance_id))
	assert_int(popup.held_instance_id()).is_equal(carried.instance_id)
	assert_bool(overlay.is_suppressed()).is_true()
	state.inventory.clear()
	popup.refresh()
	assert_int(popup.held_instance_id()).is_equal(0)
	assert_bool(popup.held_preview.has_item()).is_false()
	assert_bool(overlay.is_suppressed()).is_false()
	assert_bool(popup.inspector.is_locked()).is_false()
	assert_str(popup.inspected_item_id()).is_empty()
	assert_int(popup.inspector.inspected_instance_id()).is_equal(0)


## The pile viewer is a modal over the same board: its only key is Escape, so the combat hotkeys
## and the pad must stay inert while the piles are up and go live once Escape shuts the viewer.
func test_the_pile_viewer_gates_the_board_like_the_bag_does() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	assert_object(state).is_not_null()
	assert_bool(scene.is_awaiting_player_action()).is_true()
	var turn: int = state.turn_number
	var hand: int = state.hand.size()
	var stat: Control = _deck_stat(scene)
	assert_object(stat).is_not_null()
	if stat == null:
		return
	await _click(stat)
	await _frames(SETTLE_FRAMES)
	var viewer: PileViewerPopup = scene.battle_overlay.pile_viewer.popup
	assert_object(viewer).is_not_null()
	if viewer == null:
		return
	assert_bool(viewer.is_open()).is_true()
	_driver.press_key(KEY_F)
	_driver.press_joy_button(JOY_BUTTON_RIGHT_SHOULDER)
	await _frames(4)
	assert_bool(viewer.is_open()).is_true()
	assert_bool(scene.is_awaiting_player_action()).is_true()
	assert_int(state.turn_number).is_equal(turn)
	assert_int(state.hand.size()).is_equal(hand)
	_driver.press_key(KEY_ESCAPE)
	await _frames(3)
	assert_bool(viewer.is_open()).is_false()
	_driver.press_key(KEY_F)
	await _frames(4)
	assert_bool(scene.is_awaiting_player_action()).is_false()


## The pile viewer covers the board like the bag does, so a click or tap meant for it must not
## reach the ally-kit handler underneath: a callout pinned through the pad's own seam - which the
## modal gate keeps off a live pad - stays pinned while the viewer is open.
func test_board_clicks_behind_the_pile_viewer_leave_the_pinned_callout_alone() -> void:
	var scene: BattleScene = await _open()
	var stat: Control = _deck_stat(scene)
	assert_object(stat).is_not_null()
	if stat == null:
		return
	await _click(stat)
	await _frames(SETTLE_FRAMES)
	var viewer: PileViewerPopup = scene.battle_overlay.pile_viewer.popup
	var tooltip: SkillTooltipPopup = scene.battle_overlay.get_skill_tooltip()
	var inspection: TooltipInspectionState = scene.battle_overlay.get_inspection()
	assert_object(viewer).is_not_null()
	assert_object(tooltip).is_not_null()
	assert_object(inspection).is_not_null()
	if viewer == null or tooltip == null or inspection == null:
		return
	assert_bool(viewer.is_open()).is_true()
	var shown: bool = false
	for i: int in range(MAX_WAIT_FRAMES):
		if scene.battle_overlay.show_ally_ultimate_callout(0):
			shown = true
			break
		await get_tree().process_frame
	assert_bool(shown).is_true()
	var point: Vector2 = _point_off_callout(viewer, tooltip)
	_driver.click_at(point)
	await _frames(3)
	assert_bool(viewer.is_open()).is_true()
	assert_bool(inspection.is_open()).is_true()
	assert_bool(inspection.is_locked()).is_true()
	_driver.press_touch(point)
	_driver.release_touch(point)
	await _frames(3)
	assert_bool(viewer.is_open()).is_true()
	assert_bool(inspection.is_open()).is_true()
	assert_bool(inspection.is_locked()).is_true()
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
	scene.flag_overrides = {
		InventoryBinding.FLAG_NAME: true,
		PileViewerBinding.FLAG_NAME: true,
	}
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


func _deck_stat(scene: Node) -> Control:
	return scene.get_node_or_null(
		"HUD/TopBar/Margin/HBox/CenterGroup/DeckStat"
	) as Control


func _point_off_callout(viewer: PileViewerPopup, tooltip: SkillTooltipPopup) -> Vector2:
	var callout: Rect2 = tooltip.get_callout_rect()
	for label: Label in [viewer.title_label, viewer.summary_label]:
		if label == null:
			continue
		var rect: Rect2 = label.get_global_rect()
		for point: Vector2 in [
			rect.position + Vector2(24.0, rect.size.y * 0.5),
			rect.get_center(),
		]:
			if not callout.has_point(point):
				return point
	return viewer.get_global_rect().get_center()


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

func _focusable_controls(node: Node, found: Array[Control]) -> void:
	for child: Node in node.get_children():
		var control: Control = child as Control
		if control != null and control.focus_mode != Control.FOCUS_NONE:
			found.append(control)
		_focusable_controls(child, found)


func _names_of(controls: Array[Control]) -> String:
	var names: PackedStringArray = PackedStringArray()
	for control: Control in controls:
		names.append(String(control.get_path()))
	return ", ".join(names)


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

