class_name InventoryInspectorPlaytestTest
extends GdUnitTestSuite
## Locks the item viewer's layout through real input: the recipe icons sit right beside the item's
## name, the socket row sits right under the item's description instead of at the panel's floor, and
## a long name trims inside the room the icons and the lock button leave it.
##
## Nothing here calls `inspect()` or `_fit_title()` directly. Every step is a real hover or a real
## refresh, read back through `Tools/UiInteractionDriver.gd`.

#region Constants
const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
const SEED: int = 424247
const MAX_WAIT_FRAMES: int = 900
const SETTLE_FRAMES: int = 24
## The intro, the deal and every reaction are animation-driven, and a headless run has no vsync.
const TIME_SCALE: float = 8.0
## Throwaway settings files, so a gate run never overwrites a real answer.
const CONSENT_PATH: String = "user://_bag_inspector_consent.json"
const AUDIO_PATH: String = "user://_bag_inspector_audio.json"
const HOTKEY_PATH: String = "user://_bag_inspector_hotkeys.json"
const CONTROLLER_PATH: String = "user://_bag_inspector_controller.json"
const LANGUAGE_PATH: String = "user://_bag_inspector_language.json"
const DISPLAY_DIR: String = "user://_bag_inspector_display"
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
## The stone slots are a line under the description, not a footer at the panel's floor: the row
## follows the words it belongs to with the panel's own small gap, inside the scroll the description
## scrolls in.
func test_the_socket_row_sits_under_the_items_description() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var blade: PlacedItem = state.grant_item("warblade")
	assert_object(blade).is_not_null()
	if blade == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	_driver.hover_control(popup.canvas.item_control(blade.instance_id))
	await _frames(2)
	var description: Label = popup.inspector.find_child(
		"InspectorDescription", true, false
	) as Label
	var sockets: Control = popup.inspector.find_child("InspectorSockets", true, false) as Control
	var scroll: ScrollContainer = popup.inspector.find_child(
		"InspectorScroll", true, false
	) as ScrollContainer
	assert_object(description).is_not_null()
	assert_object(sockets).is_not_null()
	assert_object(scroll).is_not_null()
	if description == null or sockets == null or scroll == null:
		return
	assert_bool(sockets.is_visible_in_tree()).is_true()
	assert_bool(scroll.is_ancestor_of(sockets)).is_true()
	var gap: float = sockets.get_global_rect().position.y - description.get_global_rect().end.y
	assert_float(gap).is_greater_equal(0.0)
	assert_float(gap).is_less(12.0)
	var inspector_bottom: float = popup.inspector.get_global_rect().end.y
	assert_bool(sockets.get_global_rect().end.y < inspector_bottom - 24.0).is_true()


## The parts an item is built from are read with its name: the bare icons sit right after the name
## text on the same line, with the lock button still at the row's right edge, instead of floating
## across the row from the words.
func test_the_recipe_icons_sit_beside_the_item_name() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var blade: PlacedItem = state.grant_item("warblade")
	assert_object(blade).is_not_null()
	if blade == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	_driver.hover_control(popup.canvas.item_control(blade.instance_id))
	await _frames(2)
	var recipe: Control = popup.inspector.find_child(
		"InspectorRecipeIcons", true, false
	) as Control
	assert_object(recipe).is_not_null()
	if recipe == null:
		return
	assert_bool(recipe.is_visible_in_tree()).is_true()
	assert_int(
		recipe.find_children("*", "TextureRect", true, false).size()
	).is_equal(state.item_definition("warblade").recipe.size())
	var name_rect: Rect2 = popup.inspector.name_label.get_global_rect()
	var recipe_rect: Rect2 = recipe.get_global_rect()
	assert_float(name_rect.size.x).is_greater_equal(_name_text_width(popup))
	var gap: float = recipe_rect.position.x - name_rect.end.x
	assert_float(gap).is_greater_equal(0.0)
	assert_float(gap).is_less_equal(float(InventoryInspector.TITLE_SEPARATION) + 1.0)
	assert_bool(recipe_rect.position.y < name_rect.end.y).is_true()
	assert_bool(recipe_rect.end.x < popup.inspector.lock_button.get_global_rect().position.x).is_true()


## A translated name longer than the row can hold trims with an ellipsis inside the room the recipe
## icons and the lock button leave it: the icons and the lock stay on screen and reachable instead
## of being pushed out of the panel, and locking the item (whose frame is one pixel wider) re-fits
## the row to the frame that is actually drawn.
func test_a_long_item_name_trims_before_the_lock_button() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var blade: PlacedItem = state.grant_item("warblade")
	assert_object(blade).is_not_null()
	if blade == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	_driver.hover_control(popup.canvas.item_control(blade.instance_id))
	await _frames(2)
	assert_bool(popup.inspector.lock_button.is_visible_in_tree()).is_true()
	var definition: ItemDefinition = state.item_definition("warblade")
	var original_name: String = definition.display_name
	definition.display_name = "Verstärkter Kriegsklingenaufsatz für alle Verbündeten"
	popup.refresh()
	await _frames(SETTLE_FRAMES)
	var recipe: Control = popup.inspector.find_child(
		"InspectorRecipeIcons", true, false
	) as Control
	assert_object(recipe).is_not_null()
	if recipe == null:
		return
	var name_rect: Rect2 = popup.inspector.name_label.get_global_rect()
	assert_float(name_rect.size.x).is_less(_name_text_width(popup))
	assert_bool(popup.inspector.get_global_rect().encloses(recipe.get_global_rect())).is_true()
	assert_bool(
		popup.inspector.get_global_rect().encloses(popup.inspector.lock_button.get_global_rect())
	).is_true()
	var report: Dictionary = _driver.interactable(popup.inspector.lock_button)
	assert_bool(UiInteractionDriver.report_ok(report)).override_failure_message(
		UiInteractionDriver.report_reason(report)
	).is_true()
	var lock_report: Dictionary = _driver.double_click_control(
		popup.canvas.item_control(blade.instance_id)
	)
	assert_bool(UiInteractionDriver.report_ok(lock_report)).override_failure_message(
		UiInteractionDriver.report_reason(lock_report)
	).is_true()
	await _frames(SETTLE_FRAMES)
	assert_bool(popup.inspector.is_locked()).is_true()
	assert_bool(popup.inspector.get_global_rect().encloses(recipe.get_global_rect())).is_true()
	assert_bool(
		popup.inspector.get_global_rect().encloses(popup.inspector.lock_button.get_global_rect())
	).is_true()
	var locked_report: Dictionary = _driver.interactable(popup.inspector.lock_button)
	assert_bool(UiInteractionDriver.report_ok(locked_report)).override_failure_message(
		UiInteractionDriver.report_reason(locked_report)
	).is_true()
	# SHARED: item definitions come from the cached database, so the renamed warblade is put back.
	definition.display_name = original_name


## The locked row is the widest chrome the title ever carries - the lock button and the item's recipe
## icons share it - and a name that trims there is one a player cannot read. Every socketed item the
## catalog ships is read from `Data/json`, never named here, so a longer name added later fails this
## test instead of reaching a player trimmed.
func test_every_shipped_socketed_name_fits_the_row_the_lock_button_shares() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var instances: Array[PlacedItem] = []
	for raw_id: Variant in state.item_definitions().keys():
		var definition: ItemDefinition = state.item_definition(str(raw_id))
		if definition == null or not definition.has_stone_slots():
			continue
		var instance: PlacedItem = state.grant_item(definition.item_id)
		assert_object(instance).is_not_null()
		if instance != null:
			instances.append(instance)
	assert_bool(instances.is_empty()).is_false()
	var popup: InventoryPopup = await _show_bag(scene)
	for instance: PlacedItem in instances:
		var report: Dictionary = _driver.double_click_control(
			popup.canvas.item_control(instance.instance_id)
		)
		assert_bool(UiInteractionDriver.report_ok(report)).override_failure_message(
			UiInteractionDriver.report_reason(report)
		).is_true()
		await _frames(SETTLE_FRAMES)
		assert_bool(popup.inspector.is_locked()).is_true()
		assert_int(popup.inspector.inspected_instance_id()).is_equal(instance.instance_id)
		assert_bool(popup.inspector.lock_button.is_visible_in_tree()).is_true()
		var name_rect: Rect2 = popup.inspector.name_label.get_global_rect()
		assert_float(name_rect.size.x).override_failure_message(
			"%s trims in the row the lock button shares" % instance.item_id
		).is_greater_equal(_name_text_width(popup))
		await _click(popup.inspector.lock_button)
		await _frames(SETTLE_FRAMES)
		assert_bool(popup.inspector.is_locked()).is_false()


## A panel showing a long item name still shrinks back inside a smaller window: the room the fitted
## column promises bounds the name, so the row's content minimum cannot hold the window open at a
## size the window no longer has room for.
func test_a_long_name_keeps_the_panel_on_screen_when_the_window_shrinks() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var blade: PlacedItem = state.grant_item("warblade")
	assert_object(blade).is_not_null()
	if blade == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	_driver.hover_control(popup.canvas.item_control(blade.instance_id))
	await _frames(2)
	var definition: ItemDefinition = state.item_definition("warblade")
	var original_name: String = definition.display_name
	definition.display_name = "Verstärkter Kriegsklingenaufsatz für alle Verbündeten"
	popup.refresh()
	await _frames(SETTLE_FRAMES)
	var window: Window = scene.get_window()
	assert_object(window).is_not_null()
	if window == null:
		definition.display_name = original_name
		return
	window.content_scale_factor = 1.5
	await _frames(SETTLE_FRAMES)
	var screen := Rect2(Vector2.ZERO, popup.get_viewport_rect().size)
	assert_float(screen.size.y).is_less(InventoryScreenFit.PANEL_HEIGHT)
	assert_bool(screen.encloses(popup.inspector.get_global_rect())).is_true()
	assert_bool(
		popup.inspector.get_global_rect().encloses(popup.inspector.lock_button.get_global_rect())
	).is_true()
	definition.display_name = original_name


## A socket the scroll has pushed out of the item viewer's view is not a drop target: the button still
## reports itself visible from under the clip, and a stone let go over the tray beneath it has to
## stay in the hand instead of filling a slot the player cannot see. Scrubbing it into view makes the
## same socket a target again.
func test_a_socket_scrolled_out_of_view_is_not_a_drop_target() -> void:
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
	var scroll: ScrollContainer = popup.inspector.find_child(
		"InspectorScroll", true, false
	) as ScrollContainer
	var socket: Button = popup.inspector.socket_button(StoneEffect.SLOT_PRIMARY)
	assert_object(description).is_not_null()
	assert_object(scroll).is_not_null()
	assert_object(socket).is_not_null()
	if description == null or scroll == null or socket == null:
		return
	description.text = "After you play a card, gain 1 Moxie and 1 Shield for every ally. ".repeat(12)
	await _frames(SETTLE_FRAMES)
	assert_float(scroll.get_v_scroll_bar().max_value).is_greater(scroll.size.y)
	assert_bool(scroll.get_global_rect().encloses(socket.get_global_rect())).is_false()
	assert_int(popup.inspector.socket_at(socket.get_global_rect().get_center())).is_equal(-1)
	scroll.ensure_control_visible(socket)
	await _frames(SETTLE_FRAMES)
	assert_bool(scroll.get_global_rect().encloses(socket.get_global_rect())).is_true()
	assert_int(popup.inspector.socket_at(socket.get_global_rect().get_center())).is_equal(
		StoneEffect.SLOT_PRIMARY
	)


## The viewer keeps the height its content needs instead of stretching into the window's floor, and
## the tray starts one row gap under it in the same column: a stone carried from the tray crosses the
## gap to the sockets beside it, never the grid.
func test_the_viewer_keeps_its_height_and_the_tray_sits_under_it() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var stashed: PlacedItem = state.inventory.stash_item(state.item_definition("whetstone"))
	var blade: PlacedItem = state.grant_item("warblade")
	assert_object(stashed).is_not_null()
	assert_object(blade).is_not_null()
	if stashed == null or blade == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	await _frames(SETTLE_FRAMES)
	assert_float(popup.inspector.size.y).is_equal(InventoryInspector.HEIGHT)
	var gap: float = popup.stash_view.get_global_rect().position.y \
		- popup.inspector.get_global_rect().end.y
	assert_float(gap).is_greater_equal(0.0)
	assert_float(gap).is_less_equal(float(InventoryScreenFit.ROW_SEPARATION) + 1.0)
	assert_float(popup.stash_view.size.y).is_greater(InventoryStashView.MIN_HEIGHT)
	var panel: Control = popup.get_node_or_null("Center/Panel") as Control
	assert_object(panel).is_not_null()
	if panel == null:
		return
	assert_bool(panel.get_global_rect().encloses(popup.stash_view.get_global_rect())).is_true()
	var chip: Control = popup.stash_control(stashed.instance_id)
	assert_object(chip).is_not_null()
	if chip == null:
		return
	var report: Dictionary = _driver.interactable(chip)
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


func _name_text_width(popup: InventoryPopup) -> float:
	var label: Label = popup.inspector.name_label
	var font: Font = label.get_theme_font("font")
	if font == null:
		return 0.0
	return font.get_string_size(
		label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")
	).x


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

