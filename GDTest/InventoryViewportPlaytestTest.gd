class_name InventoryViewportPlaytestTest
extends GdUnitTestSuite
## Holds the bag window inside the logical viewport every accessibility UI scale leaves on a 720p
## screen: at 150% the screen is 853x480, so the bag has to shrink its grid and tray instead of
## drawing the exits or the Stones tab off the screen.
##
## The shipped scene is mounted, the bag is opened with a real click at each scale, and the controls
## a player needs are read back in the viewport the scale really produces - the same rule
## `SettingsViewportPlaytestTest` holds the options window to.

#region Constants
const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
const SEED: int = 424244
const MAX_WAIT_FRAMES: int = 900
const SETTLE_FRAMES: int = 24
## The intro, the deal and every reaction are animation-driven, and a headless run has no vsync.
const TIME_SCALE: float = 8.0
## Every UI scale the Accessibility page offers above the shipped 100%.
const SCALES: Array[float] = [1.15, 1.3, 1.5]
## Throwaway settings files, so a gate run never overwrites a real answer.
const CONSENT_PATH: String = "user://_bag_viewport_consent.json"
const AUDIO_PATH: String = "user://_bag_viewport_audio.json"
const HOTKEY_PATH: String = "user://_bag_viewport_hotkeys.json"
const CONTROLLER_PATH: String = "user://_bag_viewport_controller.json"
const LANGUAGE_PATH: String = "user://_bag_viewport_language.json"
const DISPLAY_DIR: String = "user://_bag_viewport_display"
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
	get_tree().root.content_scale_factor = 1.0
	AccessibilityProfile.reset()
	BattleSpeedProfile.reset()
	for path: String in [CONSENT_PATH, AUDIO_PATH, HOTKEY_PATH, CONTROLLER_PATH, LANGUAGE_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_remove_tree(DISPLAY_DIR)
#endregion

#region Tests
## Every offered UI scale keeps the window, the bag grid, the tray and the exits inside the
## viewport, with the controls a player needs reachable through the engine's own hit test.
func test_the_bag_window_stays_on_screen_at_every_ui_scale() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var blade: PlacedItem = state.grant_item("warblade")
	assert_object(blade).is_not_null()
	if blade == null:
		return
	var popup: InventoryPopup = scene.battle_overlay.inventory_panel.popup
	for scale: float in SCALES:
		if popup.is_open():
			await _click(popup.close_button)
		var window: Window = scene.get_window()
		assert_object(window).is_not_null()
		if window == null:
			return
		window.content_scale_factor = scale
		await _frames(SETTLE_FRAMES)
		await _click(_bag_button(scene))
		await _frames(SETTLE_FRAMES)
		assert_bool(popup.is_open()).is_true()
		var screen := Rect2(Vector2.ZERO, popup.get_viewport_rect().size)
		assert_float(popup.canvas.cell_size).is_less_equal(InventoryGridCanvas.CELL_SIZE)
		if is_equal_approx(scale, 1.5):
			assert_float(screen.size.y).is_less(InventoryScreenFit.PANEL_HEIGHT)
			assert_float(popup.canvas.cell_size).is_less(InventoryGridCanvas.CELL_SIZE)
		var panel: Control = popup.get_node_or_null("Center/Panel") as Control
		assert_object(panel).is_not_null()
		if panel == null:
			return
		assert_bool(screen.encloses(panel.get_global_rect())).is_true()
		assert_bool(screen.encloses(popup.close_button.get_global_rect())).is_true()
		assert_bool(screen.encloses(popup.rotate_button.get_global_rect())).is_true()
		assert_bool(screen.encloses(popup.canvas.get_global_rect())).is_true()
		assert_bool(screen.encloses(popup.stash_view.get_global_rect())).is_true()
		var stones: Button = popup.stash_view.tab_button(InventoryStashView.Tab.STONES)
		assert_object(stones).is_not_null()
		if stones != null:
			assert_bool(screen.encloses(stones.get_global_rect())).is_true()
			_assert_reachable(stones)
		_assert_reachable(popup.close_button)
		var report: Dictionary = _driver.double_click_control(
			popup.canvas.item_control(blade.instance_id)
		)
		assert_bool(UiInteractionDriver.report_ok(report)).override_failure_message(
			UiInteractionDriver.report_reason(report)
		).is_true()
		await _frames(2)
		assert_bool(popup.inspector.is_locked()).is_true()
		assert_bool(screen.encloses(popup.inspector.lock_button.get_global_rect())).is_true()
		_assert_reachable(popup.inspector.lock_button)


## A longer translation must not push the window wider than the screen: the item name trims to the
## row and the lock button keeps its own width, so the exits and the button a player reaches for
## stay inside the viewport at the largest UI scale.
func test_a_long_translation_keeps_the_window_and_lock_button_on_screen() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var blade: PlacedItem = state.grant_item("warblade")
	assert_object(blade).is_not_null()
	if blade == null:
		return
	var popup: InventoryPopup = scene.battle_overlay.inventory_panel.popup
	var window: Window = scene.get_window()
	assert_object(window).is_not_null()
	if window == null:
		return
	window.content_scale_factor = 1.5
	await _frames(SETTLE_FRAMES)
	var screen := Rect2(Vector2.ZERO, popup.get_viewport_rect().size)
	assert_float(screen.size.y).is_less(InventoryScreenFit.PANEL_HEIGHT)
	await _click(_bag_button(scene))
	await _frames(SETTLE_FRAMES)
	_driver.hover_control(popup.canvas.item_control(blade.instance_id))
	await _frames(2)
	popup.inspector.name_label.text = "Verstärkter Kriegsklingenaufsatz für alle Verbündeten"
	popup.inspector.lock_button.text = "Ansicht dauerhaft entsperren"
	await _frames(SETTLE_FRAMES)
	var panel: Control = popup.get_node_or_null("Center/Panel") as Control
	assert_object(panel).is_not_null()
	if panel == null:
		return
	assert_bool(screen.encloses(panel.get_global_rect())).is_true()
	assert_bool(screen.encloses(popup.inspector.get_global_rect())).is_true()
	assert_bool(screen.encloses(popup.inspector.lock_button.get_global_rect())).is_true()
	_assert_reachable(popup.inspector.lock_button)


## The holding line is the header's tallest state, and the fit reserves exactly one line for it: a
## translated holding line must trim in place instead of wrapping the tray past a 150% screen.
func test_a_long_holding_hint_keeps_the_window_on_screen_at_the_largest_scale() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var blade: PlacedItem = state.grant_item("warblade")
	assert_object(blade).is_not_null()
	if blade == null:
		return
	var popup: InventoryPopup = scene.battle_overlay.inventory_panel.popup
	var window: Window = scene.get_window()
	assert_object(window).is_not_null()
	if window == null:
		return
	window.content_scale_factor = 1.5
	await _frames(SETTLE_FRAMES)
	await _click(_bag_button(scene))
	await _frames(SETTLE_FRAMES)
	await _click(popup.canvas.item_control(blade.instance_id))
	await _frames(2)
	assert_int(popup.held_instance_id()).is_equal(blade.instance_id)
	popup.hint_label.text = (
		"Holding %s - click a cell to place it, right click or R to rotate, "
		+ "double click to lock it, Escape to let go."
	) % InventoryItemVisuals.item_name(state.item_definitions(), blade.item_id)
	await _frames(SETTLE_FRAMES)
	var screen := Rect2(Vector2.ZERO, popup.get_viewport_rect().size)
	assert_float(screen.size.y).is_less(InventoryScreenFit.PANEL_HEIGHT)
	var panel: Control = popup.get_node_or_null("Center/Panel") as Control
	assert_object(panel).is_not_null()
	if panel == null:
		return
	assert_bool(screen.encloses(panel.get_global_rect())).is_true()
	assert_bool(screen.encloses(popup.hint_label.get_global_rect())).is_true()
	assert_bool(screen.encloses(popup.canvas.get_global_rect())).is_true()
	assert_bool(screen.encloses(popup.stash_view.get_global_rect())).is_true()
	assert_float(popup.hint_label.size.y).is_less(24.0)


## The socket row follows the description inside the item viewer's scroll: under a long effect line at
## the largest UI scale it scrolls below the fold, and scrubbing the panel brings the sockets a
## player aims a stone at back into reach instead of clipping them away.
func test_the_socket_row_stays_reachable_at_the_largest_scale() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var blade: PlacedItem = state.grant_item("warblade")
	assert_object(blade).is_not_null()
	if blade == null:
		return
	var popup: InventoryPopup = scene.battle_overlay.inventory_panel.popup
	var window: Window = scene.get_window()
	assert_object(window).is_not_null()
	if window == null:
		return
	window.content_scale_factor = 1.5
	await _frames(SETTLE_FRAMES)
	await _click(_bag_button(scene))
	await _frames(SETTLE_FRAMES)
	_driver.hover_control(popup.canvas.item_control(blade.instance_id))
	await _frames(2)
	var description: Label = popup.inspector.find_child(
		"InspectorDescription", true, false
	) as Label
	assert_object(description).is_not_null()
	if description == null:
		return
	description.text = "After you play a card, gain 1 Moxie and 1 Shield for every ally. ".repeat(6)
	await _frames(SETTLE_FRAMES)
	var screen := Rect2(Vector2.ZERO, popup.get_viewport_rect().size)
	assert_float(screen.size.y).is_less(InventoryScreenFit.PANEL_HEIGHT)
	assert_float(popup.canvas.cell_size).is_less(InventoryGridCanvas.CELL_SIZE)
	var scroll: ScrollContainer = popup.inspector.find_child(
		"InspectorScroll", true, false
	) as ScrollContainer
	assert_object(scroll).is_not_null()
	if scroll == null:
		return
	assert_float(scroll.get_v_scroll_bar().max_value).is_greater(scroll.size.y)
	var socket: Button = popup.inspector.socket_button(StoneEffect.SLOT_PRIMARY)
	assert_object(socket).is_not_null()
	if socket == null:
		return
	scroll.ensure_control_visible(socket)
	await _frames(SETTLE_FRAMES)
	assert_bool(screen.encloses(popup.inspector.get_global_rect())).is_true()
	assert_bool(popup.inspector.get_global_rect().encloses(socket.get_global_rect())).is_true()
	_assert_reachable(socket)
#endregion

#region Private Methods
func _assert_reachable(control: Control) -> void:
	assert_object(control).is_not_null()
	if control == null:
		return
	var report: Dictionary = _driver.interactable(control)
	assert_bool(UiInteractionDriver.report_ok(report)).override_failure_message(
		UiInteractionDriver.report_reason(report)
	).is_true()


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
