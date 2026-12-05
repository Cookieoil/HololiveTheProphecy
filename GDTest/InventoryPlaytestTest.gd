class_name InventoryPlaytestTest
extends GdUnitTestSuite
## Locks the player's own route through the shared bag: mount the shipped scene, put a few
## components in the bag, then open it with a real click on the Bag button or the bag key, pick an
## item up, tuck a component into the empty notch of an L-shaped item, rotate an item onto its own
## cells, stash one from the tray, craft with a real click on the bench, and read the inspector back
## after a real hover.
##
## Nothing here calls `_hold()`, `rotate_held()` or `_on_craft_pressed()` directly. Every step is a
## real `InputEvent` at the coordinate a player aims at, read back through
## Tools/UiInteractionDriver.gd, because the question this suite answers is whether those controls
## can be reached at all - `interactable()` fails when an item's bounding box, a backdrop or a
## disabled button sits over the cell the player is aiming at.

#region Constants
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

#region Private Methods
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


func _bag(scene: BattleScene) -> InventoryPopup:
	return scene.battle_overlay.inventory_panel.popup


# The example kit ships in config.json, so a test that aims a click at a named cell starts from an
# empty grid: the two items it grants would otherwise be sitting where the click lands.
func _clear_bag(scene: BattleScene) -> GameState:
	var state: GameState = scene.game_manager.state
	state.inventory.clear()
	state.sync_inventory_modifiers()
	return state
#endregion


#region Tests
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


## The bag's own key opens the window and closes it again, and F1 still lands on the tester palette:
## the two keys never claim the same press.
func test_the_bag_key_toggles_the_window_and_f1_still_opens_the_palette() -> void:
	var scene: BattleScene = await _open(true)
	var binding: InventoryBinding = scene.battle_overlay.inventory_panel

	_driver.press_key(KEY_I)
	await _frames(4)
	assert_bool(binding.is_open()).is_true()
	assert_bool(scene.debug_menu == null or not scene.debug_menu.is_open()).is_true()

	_driver.press_key(KEY_I)
	await _frames(4)
	assert_bool(binding.is_open()).is_false()

	_driver.press_key(KEY_F1)
	await _frames(4)
	assert_bool(scene.debug_menu != null and scene.debug_menu.is_open()).is_true()
	assert_bool(binding.is_open()).is_false()


## With the staged flag off the button is not on the bar at all, and its key does nothing: a run
## that is not in the experiment cannot open a bag it does not have.
func test_the_button_is_absent_when_the_flag_is_off() -> void:
	var scene: BattleScene = await _open(false)
	var button: Button = _bag_button(scene)
	assert_bool(button != null and button.visible).is_false()
	assert_bool(scene.battle_overlay.inventory_panel.is_open()).is_false()

	_driver.press_key(KEY_I)
	await _frames(4)
	assert_bool(scene.battle_overlay.inventory_panel.is_open()).is_false()


## A placed item is picked up with a click and put down on another cell with a second click, and
## the run's numbers follow it - the bag is the only thing that changed.
func test_an_item_can_be_picked_up_and_moved_to_another_cell() -> void:
	var scene: BattleScene = await _open(true)
	var state: GameState = _clear_bag(scene)
	var shard: PlacedItem = state.grant_item("whetstone")
	assert_object(shard).is_not_null()
	var popup: InventoryPopup = _bag(scene)
	await _click(_bag_button(scene))
	assert_bool(popup.is_open()).is_true()
	await _frames(4)

	await _click(popup.canvas.item_control(shard.instance_id))
	assert_int(popup.held_instance_id()).is_equal(shard.instance_id)

	var target: Vector2i = Vector2i(3, 2)
	await _click(popup.canvas.cell_control(target))
	assert_object(state.inventory.item_at(Vector2i(3, 2))).is_same(shard)
	assert_int(popup.held_instance_id()).is_equal(0)


## An L-shaped item leaves a notch that a one-cell item fits in. The click lands on the cell the
## notch sits in, which a bounding-box item panel would have swallowed as "pick the L up again".
func test_a_component_tucks_into_the_notch_of_an_l_shaped_item() -> void:
	var scene: BattleScene = await _open(true)
	var state: GameState = _clear_bag(scene)
	var clasp: PlacedItem = state.grant_item("warding_clasp")
	assert_object(clasp).is_not_null()
	var shard: PlacedItem = state.grant_item("whetstone")
	assert_object(shard).is_not_null()
	var notch: Vector2i = Vector2i(1, 0)
	assert_object(state.inventory.item_at(notch)).is_same(shard)

	var popup: InventoryPopup = _bag(scene)
	await _click(_bag_button(scene))
	await _frames(4)
	# Out of the notch first, so the click back into it is the one under test.
	await _click(popup.canvas.item_control(shard.instance_id))
	await _click(popup.canvas.cell_control(Vector2i(4, 4)))
	assert_object(state.inventory.item_at(Vector2i(4, 4))).is_same(shard)

	await _click(popup.canvas.item_control(shard.instance_id))
	await _click(popup.canvas.cell_control(notch))
	assert_object(state.inventory.item_at(notch)).is_same(shard)
	assert_int(clasp.cells().size()).is_equal(3)


## Rotating the item in hand and dropping it back on the cells it already covers: the held item's
## own tiles have to stop taking the press, or the same click would only pick it up again.
func test_a_held_item_can_be_rotated_and_dropped_on_its_own_cells() -> void:
	var scene: BattleScene = await _open(true)
	var state: GameState = _clear_bag(scene)
	var buckler: PlacedItem = state.grant_item("buckler")
	assert_object(buckler).is_not_null()
	assert_vector(buckler.origin).is_equal(Vector2i(0, 0))
	assert_int(buckler.rotation).is_equal(0)

	var popup: InventoryPopup = _bag(scene)
	await _click(_bag_button(scene))
	await _frames(4)
	await _click(popup.canvas.item_control(buckler.instance_id))
	assert_int(popup.held_instance_id()).is_equal(buckler.instance_id)

	_driver.press_key(KEY_R)
	await _frames(2)
	await _click(popup.canvas.cell_control(Vector2i(0, 0)))
	assert_int(buckler.rotation).is_equal(1)
	assert_vector(buckler.origin).is_equal(Vector2i(0, 0))
	assert_object(state.inventory.item_at(Vector2i(1, 0))).is_same(buckler)
	assert_object(state.inventory.item_at(Vector2i(0, 1))).is_null()


## A click on the tray parks the item in hand in the stash, where it grants nothing, and its chip
## picks it straight back up.
func test_a_placed_item_can_be_stashed_from_the_tray() -> void:
	var scene: BattleScene = await _open(true)
	var state: GameState = _clear_bag(scene)
	var shard: PlacedItem = state.grant_item("whetstone")
	assert_object(shard).is_not_null()
	var popup: InventoryPopup = _bag(scene)
	await _click(_bag_button(scene))
	await _frames(4)
	await _click(popup.canvas.item_control(shard.instance_id))
	assert_int(popup.held_instance_id()).is_equal(shard.instance_id)

	await _click(popup.stash_well)
	assert_int(state.inventory.placed.size()).is_equal(0)
	assert_int(state.inventory.stash.size()).is_equal(1)
	assert_int(popup.held_instance_id()).is_equal(0)

	await _click(popup.stash_control(shard.instance_id))
	assert_int(popup.held_instance_id()).is_equal(shard.instance_id)
	await _click(popup.canvas.cell_control(Vector2i(2, 2)))
	assert_object(state.inventory.item_at(Vector2i(2, 2))).is_same(shard)
	assert_int(state.inventory.stash.size()).is_equal(0)


## Two components and a banner are enough to craft a warblade, and the button that does it is a
## real button in a real list.
func test_a_recipe_is_crafted_from_the_bench() -> void:
	var scene: BattleScene = await _open(true)
	var state: GameState = _clear_bag(scene)
	state.grant_item("whetstone")
	state.grant_item("whetstone")
	state.grant_item("banner")
	var popup: InventoryPopup = _bag(scene)
	await _click(_bag_button(scene))
	await _frames(4)

	await _click(popup.bench_view().craft_button("warblade"))
	assert_int(state.inventory.owned_count("warblade")).is_equal(1)
	assert_int(state.inventory.owned_count("whetstone")).is_equal(0)


## The inspector follows the pointer: hovering a placed item's tile names it and states its bonus,
## and hovering a stash chip moves the panel to that item.
func test_hovering_an_item_fills_the_inspector() -> void:
	var scene: BattleScene = await _open(true)
	var state: GameState = _clear_bag(scene)
	var shard: PlacedItem = state.grant_item("whetstone")
	var stashed: PlacedItem = state.inventory.stash_item(state.item_definition("salve"))
	assert_object(stashed).is_not_null()
	var popup: InventoryPopup = _bag(scene)
	await _click(_bag_button(scene))
	await _frames(4)

	_driver.hover_control(popup.canvas.item_control(shard.instance_id))
	await _frames(2)
	assert_str(popup.inspected_item_id()).is_equal("whetstone")
	assert_str(popup.inspector.name_label.text).is_equal(state.item_definition("whetstone").display_name)

	_driver.hover_control(popup.stash_control(stashed.instance_id))
	await _frames(2)
	assert_str(popup.inspected_item_id()).is_equal("salve")


## The shipped config grants an example kit, so a first run opens onto four items already packed: a
## component, a shape, and two stones that can be placed for their own numbers or socketed into the
## first two to change their procs. The grid, the shapes and the squad bonus are all on screen instead
## of an empty bag nobody can test against.
func test_a_shipped_battle_starts_with_the_example_kit() -> void:
	var scene: BattleScene = await _open(true)
	var state: GameState = scene.game_manager.state
	var carried: Array[String] = []
	for instance: PlacedItem in state.inventory.placed:
		carried.append(instance.item_id)
	assert_int(carried.size()).is_equal(4)
	assert_array(carried).contains(["whetstone", "warding_clasp", "gloom_stone", "damage_stone"])
	assert_int(state.inventory.stash.size()).is_equal(0)

	var popup: InventoryPopup = _bag(scene)
	await _click(_bag_button(scene))
	await _frames(4)
	var shard: PlacedItem = state.inventory.item_at(Vector2i(0, 0))
	assert_object(shard).is_not_null()
	if shard == null:
		return
	_driver.hover_control(popup.canvas.item_control(shard.instance_id))
	await _frames(2)
	assert_str(popup.inspected_item_id()).is_equal("whetstone")
	assert_object(popup.canvas.item_control(shard.instance_id)).is_not_null()


## The inventory wears the bar's one icon-button shape - a 28 px square with a glyph, no label and
## a two-line tooltip - so it reads as a fourth action beside Convert, End Turn and Settings.
func test_the_inventory_button_is_one_of_the_bar_icons() -> void:
	var scene: BattleScene = await _open(true)
	var button: Button = _bag_button(scene)
	assert_object(button).is_not_null()
	if button == null:
		return
	assert_str(button.text).is_empty()
	assert_bool(button.icon != null).is_true()
	assert_bool(button.expand_icon).is_true()
	assert_vector(button.custom_minimum_size).is_equal(Vector2(28.0, 28.0))
	# Two lines, because the hover slab draws the first as its title.
	assert_bool(button.tooltip_text.contains("\n")).is_true()
	assert_bool(button.tooltip_text.contains("Inventory")).is_true()


## The tags the inspector draws are bare untinted icons, not a boxed pill with a word beside it: the
## component's own stand-in art, with its plain name in the icon's `tooltip_text` where the board's one
## tooltip node reads it.
func test_the_inspector_tags_are_bare_icons_with_the_name_in_the_tooltip() -> void:
	var scene: BattleScene = await _open(true)
	var state: GameState = _clear_bag(scene)
	var blade: PlacedItem = state.grant_item("warblade")
	assert_object(blade).is_not_null()
	if blade == null:
		return
	var popup: InventoryPopup = _bag(scene)
	await _click(_bag_button(scene))
	await _frames(4)
	_driver.hover_control(popup.canvas.item_control(blade.instance_id))
	await _frames(2)

	var tags: Array[Node] = popup.find_children(
		InventoryItemVisuals.TAG_ICON_NAME, "TextureRect", true, false
	)
	# The recipe's two whetstones and its banner, plus one tile per stat the item moves.
	assert_int(tags.size()).is_greater(3)
	for node: Node in tags:
		var icon: TextureRect = node as TextureRect
		assert_bool(icon.texture != null).is_true()
		# Bare and untinted: no colour wash over the stand-in art.
		assert_bool(icon.modulate.is_equal_approx(Color.WHITE)).is_true()
		assert_bool(icon.tooltip_text.strip_edges().is_empty()).is_false()

	var recipe: HBoxContainer = popup.inspector.find_child(
		"InspectorRecipeIcons", true, false
	) as HBoxContainer
	assert_object(recipe).is_not_null()
	if recipe == null:
		return
	var named: PackedStringArray = PackedStringArray()
	for child: Node in recipe.get_children():
		var icon: TextureRect = child as TextureRect
		if icon != null:
			named.append(icon.tooltip_text)
			continue
		# The only other thing in the row is the "+" between two parts: nothing boxes an icon.
		assert_bool(child is Label).is_true()
	assert_array(named).contains(["Whetstone", "War Banner"])
#endregion


## Picking an item up lifts a piece under the pointer and it keeps up: the footprint underneath the
## cells says where the item lands, the piece says what is in hand while the pointer travels to the
## socket it is aiming at. A turn rebuilds it, and a let-go drops it.
func test_a_held_item_follows_the_pointer_and_turns_with_it() -> void:
	var scene: BattleScene = await _open(true)
	var state: GameState = _clear_bag(scene)
	var banner: PlacedItem = state.grant_item("banner")
	assert_object(banner).is_not_null()
	if banner == null:
		return
	var popup: InventoryPopup = _bag(scene)
	await _click(_bag_button(scene))
	await _frames(4)
	assert_bool(popup.held_preview.has_item()).is_false()

	_driver.move_to(Vector2(240.0, 220.0))
	await _frames(1)
	await _click(popup.canvas.item_control(banner.instance_id))
	assert_bool(popup.held_preview.has_item()).is_true()
	var first: Vector2 = popup.held_preview.content_position()
	var tall: Vector2 = popup.held_preview.content_size()

	_driver.move_to(Vector2(420.0, 320.0))
	await _frames(1)
	assert_bool(popup.held_preview.content_position().is_equal_approx(first)).is_false()

	_driver.press_key(KEY_R)
	await _frames(2)
	# The silhouette turned with the item: what was its height is now its width, so a player who
	# pressed R sees the piece they are carrying change before they commit the drop.
	assert_bool(
		popup.held_preview.content_size().is_equal_approx(Vector2(tall.y, tall.x))
	).is_true()

	await _click(popup.canvas.cell_control(Vector2i(2, 1)))
	assert_int(banner.rotation).is_equal(1)
	assert_bool(popup.held_preview.has_item()).is_false()
	assert_int(popup.held_instance_id()).is_equal(0)

	# Picking the same item back up and letting it go drops the piece without moving it.
	await _click(popup.canvas.item_control(banner.instance_id))
	assert_bool(popup.held_preview.has_item()).is_true()
	_driver.press_key(KEY_ESCAPE)
	await _frames(2)
	assert_bool(popup.held_preview.has_item()).is_false()
	assert_int(popup.held_instance_id()).is_equal(0)


## A stone the bag owns goes into an item's primary slot with a real click on the socket, and the
## sentence under the name rewrites itself in the same frame: a status stone there *replaces* the
## item's damage proc instead of adding to it. A click with an empty hand hands the stone back.
func test_a_stone_sockets_into_an_item_with_a_real_click() -> void:
	var scene: BattleScene = await _open(true)
	var state: GameState = _clear_bag(scene)
	var blade: PlacedItem = state.grant_item("warblade")
	var gloom: PlacedItem = state.grant_item("gloom_stone")
	assert_object(blade).is_not_null()
	assert_object(gloom).is_not_null()
	if blade == null or gloom == null:
		return
	var popup: InventoryPopup = _bag(scene)
	await _click(_bag_button(scene))
	await _frames(4)
	_driver.hover_control(popup.canvas.item_control(blade.instance_id))
	await _frames(2)
	print("DBG popup_id=%s inspector_id=%s inspector_inst=%d sockets=%d label=%s state=%s" % [
		popup.inspected_item_id(), popup.inspector.inspected_item_id(),
		popup.inspector.inspected_instance_id(), popup.inspector.socket_count(),
		popup.inspector.name_label.text, str(popup.inspector.state)
	])
	assert_int(popup.inspector.inspected_instance_id()).is_equal(blade.instance_id)
	assert_int(popup.inspector.socket_count()).is_equal(2)
	assert_str(popup.inspector.proc_text()).contains("deal 3 more damage")

	await _click(popup.canvas.item_control(gloom.instance_id))
	assert_int(popup.held_instance_id()).is_equal(gloom.instance_id)
	# The host is what the socket acts on, so the pointer goes back to it before the press - the move
	# a player makes after picking a stone up out of the stash.
	_driver.hover_control(popup.canvas.item_control(blade.instance_id))
	await _frames(2)
	assert_int(popup.inspector.inspected_instance_id()).is_equal(blade.instance_id)
	await _click(popup.inspector.socket_button(0))
	assert_object(blade.stone_in(0)).is_same(gloom)
	assert_int(popup.held_instance_id()).is_equal(0)
	assert_bool(state.inventory.placed.has(gloom)).is_false()
	assert_str(popup.inspector.proc_text()).contains("inflict 2 Gloom")
	assert_bool(popup.inspector.proc_text().contains("deal 3 more damage")).is_false()

	await _click(popup.inspector.socket_button(0))
	assert_object(blade.stone_in(0)).is_null()
	assert_bool(state.inventory.stash.has(gloom)).is_true()

