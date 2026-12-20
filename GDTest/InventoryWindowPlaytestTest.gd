class_name InventoryWindowPlaytestTest
extends GdUnitTestSuite
## Locks the bag window's own furniture through real input: the eight-by-eight grid it now draws, the
## chip a stashed item is lifted as and the travel home when it is let go over the tray, the slot a
## dragged piece is previewed in, the translucent piece that tracks the pointer over the grid
## highlight, the two pictures that bracket the item panel's words, and the header a recipe card
## states itself with on a hover.
##
## Nothing here calls `_hold()`, `_stash_held()` or `_tooltip_content()` directly. Every step is a real
## `InputEvent` at the coordinate a player aims at, read back through `Tools/UiInteractionDriver.gd`,
## because what these tests answer is whether the surface the player sees is the one they can reach.

#region Constants
const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
## A fixed seed, so the dealt hand is the same on every run.
const SEED: int = 424243
const MAX_WAIT_FRAMES: int = 900
const SETTLE_FRAMES: int = 24
## The intro, the deal and every reaction are animation-driven, and a headless run has no vsync.
const TIME_SCALE: float = 8.0
## Throwaway settings files, so a gate run never overwrites a real answer.
const CONSENT_PATH: String = "user://_bag_window_consent.json"
const AUDIO_PATH: String = "user://_bag_window_audio.json"
const HOTKEY_PATH: String = "user://_bag_window_hotkeys.json"
const CONTROLLER_PATH: String = "user://_bag_window_controller.json"
const LANGUAGE_PATH: String = "user://_bag_window_language.json"
const DISPLAY_DIR: String = "user://_bag_window_display"
## The board's own tooltip node, so a hover can be read back as the slab a player sees.
const OVERLAY_PATH: String = "HudTooltipLayer/HudTooltipOverlay"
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


func _open() -> BattleScene:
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


func _frames(count: int) -> void:
	for i: int in range(count):
		await get_tree().process_frame


func _wait_for_player_action() -> void:
	for i: int in range(MAX_WAIT_FRAMES):
		var state: GameState = _scene.game_manager.state
		if state != null and state.hand.size() > 0 and state.actions_left > 0:
			return
		await get_tree().process_frame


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


func _bonus_words(popup: InventoryPopup) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for node: Node in popup.sidebar.bonus_view.find_children("*", "Label", true, false):
		var words: Label = node as Label
		if words != null and words.is_visible_in_tree():
			parts.append(words.text)
	return " ".join(parts)
#endregion


#region Tests
## The shipped bag is the bigger grid: eight by eight is sixty-four cells, and the far corner is on
## screen and reachable, because a zone nobody can click is not a zone.
func test_the_shipped_bag_is_an_eight_by_eight_grid() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	assert_int(state.inventory.width).is_equal(8)
	assert_int(state.inventory.height).is_equal(8)
	assert_int(state.inventory.width).is_equal(GridInventory.DEFAULT_WIDTH)
	assert_int(state.inventory.height).is_equal(GridInventory.DEFAULT_HEIGHT)
	var popup: InventoryPopup = await _show_bag(scene)
	var corner: Control = popup.canvas.cell_control(Vector2i(7, 7))
	assert_object(corner).is_not_null()
	assert_object(popup.canvas.cell_control(Vector2i(8, 8))).is_null()
	if corner == null:
		return
	assert_bool(UiInteractionDriver.report_ok(_driver.interactable(corner))).is_true()


## A stashed item is lifted as the chip it sits in, and only turns into the grid footprint once it
## leaves the tray. The slot it came from is left blank while it is in hand - a ghost of the chip the
## pointer is already carrying only doubles it - and the slot keeps its size, so the chips beside it
## never slide under a pointer that is still dragging.
func test_a_stash_item_is_lifted_as_a_chip_and_turns_into_the_piece_outside_the_tray() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var stashed: PlacedItem = state.inventory.stash_item(state.item_definition("banner"))
	assert_object(stashed).is_not_null()
	if stashed == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	var chip: Control = popup.stash_control(stashed.instance_id)
	assert_object(chip).is_not_null()
	if chip == null:
		return
	var report: Dictionary = _driver.begin_drag(chip, popup.stash_view)
	assert_bool(UiInteractionDriver.report_ok(report)).override_failure_message(
		UiInteractionDriver.report_reason(report)
	).is_true()
	await _frames(2)
	assert_int(popup.held_instance_id()).is_equal(stashed.instance_id)
	assert_bool(popup.held_preview.is_chip_mode()).is_true()
	var origin: Control = popup.stash_control(stashed.instance_id)
	assert_object(origin).is_not_null()
	if origin == null:
		return
	assert_float(origin.modulate.a).is_equal(0.0)
	assert_int(origin.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
	assert_bool(origin.size.x > 0.0).is_true()

	_driver.move_to(popup.canvas.get_global_rect().get_center())
	await _frames(2)
	assert_bool(popup.held_preview.is_chip_mode()).is_false()
	assert_bool(
		popup.held_preview.content_size().y > InventoryGridCanvas.CELL_SIZE * 2.0
	).is_true()

	_driver.move_to(popup.stash_view.get_global_rect().get_center())
	await _frames(2)
	assert_bool(popup.held_preview.is_chip_mode()).is_true()


## A stashed item let go over the tray it came from has not moved: the piece travels back to its own
## chip instead of staying in the hand, and the bag is untouched either way. The slot it is flying to
## stays empty until it gets there, and it is then filled by the very chip the lift blanked - no row
## rebuild, so no chip jumps under the piece that is landing.
func test_a_stash_item_let_go_over_the_tray_travels_back_to_its_chip() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var stashed: PlacedItem = state.inventory.stash_item(state.item_definition("salve"))
	assert_object(stashed).is_not_null()
	if stashed == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	var chip: Control = popup.stash_control(stashed.instance_id)
	assert_object(chip).is_not_null()
	if chip == null:
		return
	_driver.begin_drag(chip, popup.stash_view)
	await _frames(2)
	_driver.end_drag(popup.stash_view.get_global_rect().get_center())
	assert_bool(popup.held_preview.has_item()).is_true()
	assert_int(popup.held_instance_id()).is_equal(0)
	var flying: Control = popup.stash_control(stashed.instance_id)
	assert_object(flying).is_not_null()
	if flying != null:
		assert_float(flying.modulate.a).is_equal(0.0)
	await _frames(40)
	assert_bool(popup.held_preview.has_item()).is_false()
	assert_int(state.inventory.stash.size()).is_equal(1)
	assert_int(state.inventory.placed.size()).is_equal(0)
	var landed: Control = popup.stash_view.chip(stashed.instance_id)
	assert_object(landed).is_not_null()
	if landed == null:
		return
	assert_float(landed.modulate.a).is_equal(1.0)
	assert_object(landed).is_same(flying)


## Hovering a recipe card states it in the header the item panel draws - the name, then the bare icons
## of the parts it eats - and the floating card stays shut, because the item panel already lists the
## same item without covering the bag.
func test_a_recipe_card_states_itself_in_the_item_header() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	state.grant_item("whetstone")
	var popup: InventoryPopup = await _show_bag(scene)
	await _click(popup.sidebar.craft_button)
	await _frames(2)
	var bench: InventoryBenchView = popup.bench_view()
	var first_id: String = str(bench.recipe_ids()[0])
	var card: Control = bench.get_node_or_null("Craft_%s" % first_id) as Control
	assert_object(card).is_not_null()
	var overlay: HudTooltipOverlay = scene.get_node_or_null(OVERLAY_PATH) as HudTooltipOverlay
	assert_object(overlay).is_not_null()
	if card == null or overlay == null:
		return
	var reachable: Dictionary = _driver.interactable(card)
	assert_bool(UiInteractionDriver.report_ok(reachable)).override_failure_message(
		UiInteractionDriver.report_reason(reachable)
	).is_true()
	_driver.hover_control(card)
	await _frames(2)
	assert_str(popup.inspector.name_label.text).is_equal(
		state.item_definition(first_id).display_name
	)
	var recipe: Control = popup.inspector.find_child("InspectorRecipeIcons", true, false) as Control
	assert_object(recipe).is_not_null()
	if recipe != null:
		assert_int(
			recipe.find_children("*", "TextureRect", true, false).size()
		).is_equal(state.item_definition(first_id).recipe.size())
	assert_int(
		popup.inspector.find_children("Socket_*", "Button", true, false).size()
	).is_equal(state.item_definition(first_id).stone_slots)
	assert_bool(overlay.is_open()).is_false()


## A piece dragged over an empty tray is previewed in the slot it will take - the first place in the
## tray - and the line that says the tray is empty steps out of that slot to make room for it, instead
## of holding the slot and pushing the preview to the end of the line. The outline that marks the tray
## only changes colour, so the tray never flinches under the pointer that is about to drop on it.
func test_a_dragged_piece_is_previewed_in_the_slot_it_will_take() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var shard: PlacedItem = state.grant_item("whetstone")
	assert_object(shard).is_not_null()
	if shard == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	var source: Control = popup.canvas.item_control(shard.instance_id)
	var row: Control = popup.stash_view.find_child("Stash", true, false) as Control
	var empty: Control = popup.stash_view.find_child("StashEmpty", true, false) as Control
	assert_object(source).is_not_null()
	assert_object(row).is_not_null()
	assert_object(empty).is_not_null()
	if source == null or row == null or empty == null:
		return
	var resting: Vector2 = row.get_global_rect().position
	assert_bool(empty.visible).is_true()

	_driver.begin_drag(source, popup.stash_view)
	await _frames(2)
	var landing: Control = popup.stash_view.drop_preview()
	assert_object(landing).is_not_null()
	if landing == null:
		return
	assert_bool(empty.visible).is_false()
	assert_bool(landing.get_global_rect().position.is_equal_approx(row.get_global_rect().position)).is_true()
	assert_bool(row.get_global_rect().position.is_equal_approx(resting)).is_true()
	var box: StyleBoxFlat = popup.stash_view.get_theme_stylebox("panel") as StyleBoxFlat
	assert_object(box).is_not_null()
	if box != null:
		assert_bool(box.border_color.is_equal_approx(Color.WHITE)).is_true()


## The piece in the hand stays translucent so the grid's landing highlight reads underneath it: the
## cells it would fill glow green where it fits and red where it cannot, and an invalid landing
## tints the piece itself as well. The highlight never draws past the grid onto the tray below.
func test_the_piece_in_hand_shows_the_cells_it_would_fill() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var buckler: PlacedItem = state.grant_item("buckler")
	assert_object(buckler).is_not_null()
	if buckler == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	var source: Control = popup.canvas.item_control(buckler.instance_id)
	assert_object(source).is_not_null()
	if source == null:
		return
	await _click(source)
	_driver.hover_control(popup.canvas.cell_control(Vector2i(2, 2)))
	await _frames(2)
	var silhouette: Control = popup.held_preview.find_child("Silhouette", true, false) as Control
	assert_object(silhouette).is_not_null()
	if silhouette == null:
		return
	assert_bool(popup.held_preview.placement_valid()).is_true()
	assert_float(silhouette.modulate.a).is_equal(1.0)
	for node: Node in popup.held_preview.find_children("*", "Panel", true, false):
		var tile: Panel = node as Panel
		assert_float(tile.modulate.a).is_equal_approx(InventoryHeldPreview.PREVIEW_ALPHA, 0.001)
	var top: Control = popup.canvas.find_child("Ghost_0_0", true, false) as Control
	var below: Control = popup.canvas.find_child("Ghost_0_1", true, false) as Control
	assert_object(top).is_not_null()
	assert_object(below).is_not_null()
	if top != null:
		assert_bool(
			top.get_global_rect().position.is_equal_approx(
				popup.canvas.cell_control(Vector2i(2, 2)).get_global_rect().position
			)
		).is_true()
	if below != null:
		assert_bool(
			below.get_global_rect().position.is_equal_approx(
				popup.canvas.cell_control(Vector2i(2, 3)).get_global_rect().position
			)
		).is_true()

	_driver.hover_control(popup.canvas.cell_control(Vector2i(0, 7)))
	await _frames(2)
	assert_bool(popup.held_preview.placement_valid()).is_false()
	assert_bool(silhouette.modulate.r > silhouette.modulate.g).is_true()
	assert_object(popup.canvas.find_child("Ghost_0_0", true, false)).is_not_null()
	assert_object(popup.canvas.find_child("Ghost_0_1", true, false)).is_null()


## The item panel brackets its words with two pictures of the item: the item's own art at the top of
## the left edge, bare, and its footprint at the top of the right edge - one size for a one-cell
## component as for a four-cell idol. The panel is already a frame, so neither picture wears one.
func test_the_item_panel_brackets_its_words_with_two_pictures() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var shard: PlacedItem = state.grant_item("whetstone")
	var idol: PlacedItem = state.grant_item("hollow_idol")
	assert_object(shard).is_not_null()
	assert_object(idol).is_not_null()
	if shard == null or idol == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	var shape: Control = popup.inspector.find_child("InspectorShape", true, false) as Control
	var art: Control = popup.inspector.find_child("InspectorArt", true, false) as Control
	assert_object(shape).is_not_null()
	assert_object(art).is_not_null()
	if shape == null or art == null:
		return
	var sizes: Array[Vector2] = []
	for instance: PlacedItem in [shard, idol]:
		_driver.hover_control(popup.canvas.item_control(instance.instance_id))
		await _frames(2)
		var name_rect: Rect2 = popup.inspector.name_label.get_global_rect()
		sizes.append(shape.size)
		assert_bool(art.get_global_rect().position.x < name_rect.position.x).is_true()
		assert_bool(art.get_global_rect().position.y <= name_rect.position.y + 2.0).is_true()
		assert_bool(shape.get_global_rect().position.x > name_rect.position.x).is_true()
		assert_bool(shape.get_global_rect().position.y <= name_rect.position.y + 2.0).is_true()
		assert_bool(shape.get_global_rect().position.x >= art.get_global_rect().end.x).is_true()
		assert_object((art as TextureRect).texture).is_not_null()
	assert_bool(sizes[0].is_equal_approx(sizes[1])).is_true()


## The bonus fold states what the bag is worth as the numbers themselves, not as a sentence: every
## stat is a bare icon with its own name and signed value beside it - `[icon] Damage taken -1` - and
## nothing in it says "Placed items", because the fold is already the list of what those items do.
func test_the_squad_bonus_lists_each_number_behind_its_icon() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var clasp: PlacedItem = state.grant_item("warding_clasp")
	var idol: PlacedItem = state.grant_item("hollow_idol")
	assert_object(clasp).is_not_null()
	assert_object(idol).is_not_null()
	var popup: InventoryPopup = await _show_bag(scene)
	await _click(popup.sidebar.bonus_button)
	assert_int(popup.sidebar.active_section()).is_equal(InventorySidebar.Section.BONUS)
	var bonus: InventoryBonusView = popup.sidebar.bonus_view
	var row: Control = bonus.get_node_or_null("BonusAllies") as Control
	assert_object(row).is_not_null()
	if row == null:
		return
	var tile: Control = row.get_node_or_null("Stat_damage_taken_flat") as Control
	assert_object(tile).is_not_null()
	if tile == null:
		return
	var amount: Label = tile.get_child(0) as Label
	var icon: TextureRect = tile.get_child(1) as TextureRect
	var words: Label = tile.get_child(2) as Label
	assert_object(amount).is_not_null()
	assert_object(icon).is_not_null()
	assert_object(words).is_not_null()
	if amount == null or icon == null or words == null:
		return
	assert_object(icon.texture).is_not_null()
	assert_bool(amount.get_global_rect().position.x < words.get_global_rect().position.x).is_true()
	assert_str(words.text).is_equal(InventoryItemVisuals.stat_name("damage_taken_flat"))
	assert_str(InventoryItemVisuals.stat_text("damage_taken_flat", -1)).is_equal("- 1 damage taken")
	assert_str(amount.text).is_equal("- 1")
	assert_bool(_bonus_words(popup).contains("Placed items")).is_false()

	var caption: Label = bonus.get_node_or_null("BonusEnemiesCaption") as Label
	assert_object(caption).is_not_null()
	assert_object(bonus.get_node_or_null("BonusEnemies")).is_not_null()
	if caption != null:
		assert_str(caption.text).is_equal(InventoryItemVisuals.copy(
			InventoryBonusView.KEY_ENEMIES, InventoryBonusView.SOURCE_ENEMIES
		))


## A stone a loaded run starts with sits in the stash rather than in the bag: the chip is lifted off
## the tray by a plain click, carried to a free group of cells and dropped there, where it grants its
## numbers like any other piece. It is the whole path from "I own a stone" to "it is in the bag", on
## the real controls a player reaches.
func test_the_stashed_starting_stone_can_be_carried_into_the_bag() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = scene.game_manager.state
	var stash_count: int = state.inventory.stash.size()
	assert_int(stash_count).is_equal(5)
	var stone: PlacedItem = _first_stashed_stone(state)
	assert_object(stone).is_not_null()
	if stone == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	var target: Vector2i = Vector2i(5, 5)

	await _click(popup.stash_view.tab_button(InventoryStashView.Tab.STONES))
	assert_int(popup.stash_view.active_tab()).is_equal(InventoryStashView.Tab.STONES)
	await _click(popup.stash_control(stone.instance_id))
	assert_int(popup.held_instance_id()).is_equal(stone.instance_id)
	await _click(popup.canvas.cell_control(target))
	await _frames(4)
	var placed: PlacedItem = state.inventory.find(stone.instance_id)
	assert_object(placed).is_not_null()
	if placed == null:
		return
	assert_bool(placed.is_placed()).is_true()
	assert_int(placed.origin.x).is_equal(target.x)
	assert_int(placed.origin.y).is_equal(target.y)
	assert_int(state.inventory.stash.size()).is_equal(stash_count - 1)
	assert_int(popup.held_instance_id()).is_equal(0)


## The tray splits the stash into the two piles a socketing player thinks in: the four stones the
## shipped kit starts with are put away on the Items tab and listed on Stones, each pile's count is
## on its switch, and the tray title still counts the whole stash.
func test_the_tray_switches_between_items_and_stones() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = scene.game_manager.state
	var popup: InventoryPopup = await _show_bag(scene)
	var tray: InventoryStashView = popup.stash_view
	assert_int(tray.active_tab()).is_equal(InventoryStashView.Tab.ITEMS)
	assert_int(tray.item_count()).is_equal(1)
	assert_int(tray.stone_count()).is_equal(4)
	var carried: PlacedItem = _first_stashed_item(state)
	var stone: PlacedItem = _first_stashed_stone(state)
	assert_object(carried).is_not_null()
	assert_object(stone).is_not_null()
	if carried == null or stone == null:
		return
	assert_object(tray.chip(carried.instance_id)).is_not_null()
	assert_object(tray.chip(stone.instance_id)).is_null()

	await _click(tray.tab_button(InventoryStashView.Tab.STONES))
	assert_int(tray.active_tab()).is_equal(InventoryStashView.Tab.STONES)
	assert_object(tray.chip(stone.instance_id)).is_not_null()
	assert_object(tray.chip(carried.instance_id)).is_null()
	var title: Label = tray.find_child("StashTitle", true, false) as Label
	assert_object(title).is_not_null()
	if title != null:
		assert_str(title.text).is_equal(
			InventoryItemVisuals.copy(InventoryStashView.KEY_TITLE, InventoryStashView.SOURCE_TITLE)
			% state.inventory.stash.size()
		)
	var stones: Button = tray.tab_button(InventoryStashView.Tab.STONES)
	assert_str(stones.text).is_equal(
		InventoryItemVisuals.copy(
			InventoryStashView.KEY_TAB_STONES, InventoryStashView.SOURCE_TAB_STONES
		) % 4
	)


## Hovering a placed item fills the item viewer instead of opening a second floating card over the
## same tiles; locking it pins the viewer, so hovering a *different* item then opens the rich card
## for quick review without losing the lock. Holding a piece keeps the slab shut entirely.
func test_a_hover_fills_the_viewer_and_locking_opens_a_quick_review_card() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var idol: PlacedItem = state.grant_item("hollow_idol")
	var other: PlacedItem = state.grant_item("whetstone")
	assert_object(idol).is_not_null()
	assert_object(other).is_not_null()
	if idol == null or other == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	var overlay: HudTooltipOverlay = scene.get_node_or_null(OVERLAY_PATH) as HudTooltipOverlay
	assert_object(overlay).is_not_null()
	if overlay == null:
		return
	_driver.hover_control(popup.canvas.item_control(idol.instance_id))
	await _frames(2)
	assert_int(popup.inspector.inspected_instance_id()).is_equal(idol.instance_id)
	assert_bool(overlay.is_open()).is_false()

	await _click(popup.inspector.lock_button)
	assert_bool(popup.inspector.is_locked()).is_true()
	_driver.hover_control(popup.canvas.item_control(other.instance_id))
	await _frames(2)
	assert_int(popup.inspector.inspected_instance_id()).is_equal(idol.instance_id)
	assert_bool(overlay.is_open()).is_true()
	var card: Control = overlay.slab().find_child("ItemTooltipCard", true, false) as Control
	assert_object(card).is_not_null()
	if card != null:
		var named: Label = card.find_child("ItemTooltipName", true, false) as Label
		assert_object(named).is_not_null()
		if named != null:
			assert_str(named.text).is_equal(state.item_definition("whetstone").display_name)

	await _click(popup.canvas.item_control(other.instance_id))
	assert_bool(overlay.is_suppressed()).is_true()
	await _frames(2)
	assert_bool(overlay.is_open()).is_false()
	_driver.press_key(KEY_ESCAPE)
	await _frames(2)
	assert_bool(overlay.is_suppressed()).is_false()


## A double click on a placed item locks it in the item viewer: the second press lands on the grabbed
## piece's own cell, which is input-ignored while it is in hand, so the gesture is read from the
## window's own input. The locked item keeps answering while another item is hovered and while a
## stone is carried from the tray to its socket, which is the whole reason to lock it.
func test_a_double_click_locks_the_item_while_its_stone_is_socketed() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var blade: PlacedItem = state.grant_item("warblade")
	var other: PlacedItem = state.grant_item("whetstone")
	var stoned: PlacedItem = state.inventory.stash_item(state.item_definition("damage_stone"))
	assert_object(blade).is_not_null()
	assert_object(other).is_not_null()
	assert_object(stoned).is_not_null()
	if blade == null or other == null or stoned == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	var report: Dictionary = _driver.double_click_control(
		popup.canvas.item_control(blade.instance_id)
	)
	assert_bool(UiInteractionDriver.report_ok(report)).override_failure_message(
		UiInteractionDriver.report_reason(report)
	).is_true()
	await _frames(2)
	assert_bool(popup.inspector.is_locked()).is_true()
	assert_int(popup.inspector.inspected_instance_id()).is_equal(blade.instance_id)
	assert_int(popup.held_instance_id()).is_equal(0)

	_driver.hover_control(popup.canvas.item_control(other.instance_id))
	await _frames(2)
	assert_int(popup.inspector.inspected_instance_id()).is_equal(blade.instance_id)
	assert_str(popup.inspector.name_label.text).is_equal(
		state.item_definition("warblade").display_name
	)

	await _click(popup.stash_view.tab_button(InventoryStashView.Tab.STONES))
	await _click(popup.stash_control(stoned.instance_id))
	assert_int(popup.held_instance_id()).is_equal(stoned.instance_id)
	assert_int(popup.inspector.inspected_instance_id()).is_equal(blade.instance_id)
	var socket: Button = popup.inspector.socket_button(StoneEffect.SLOT_PRIMARY)
	assert_object(socket).is_not_null()
	if socket == null:
		return
	await _click(socket)
	await _frames(2)
	var host: PlacedItem = state.inventory.find(blade.instance_id)
	assert_object(host).is_not_null()
	if host != null:
		assert_int(host.slot_at(StoneEffect.SLOT_PRIMARY)).is_equal(stoned.instance_id)
	assert_int(popup.held_instance_id()).is_equal(0)

	await _click(popup.inspector.lock_button)
	await _frames(2)
	assert_bool(popup.inspector.is_locked()).is_false()


func _first_stashed_item(state: GameState) -> PlacedItem:
	for instance: PlacedItem in state.inventory.stash:
		var definition: ItemDefinition = state.item_definition(instance.item_id)
		if definition != null and not definition.is_stone():
			return instance
	return null


func _first_stashed_stone(state: GameState) -> PlacedItem:
	for instance: PlacedItem in state.inventory.stash:
		var definition: ItemDefinition = state.item_definition(instance.item_id)
		if definition != null and definition.is_stone():
			return instance
	return null


## A stone in the tray reaches a finished item's slot through the controls a player reaches: hover
## the item so the panel describes it, lift the stone off the tray, and press the socket the panel
## draws for it. The stone leaves the tray without taking a cell, the slot is filled, and pressing
## the same socket again hands the stone back.
func test_a_held_stone_fills_a_socket_and_the_socket_gives_it_back() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var host: PlacedItem = state.grant_item("warblade")
	var stone: PlacedItem = state.inventory.stash_item(state.item_definition("regen_stone"))
	assert_object(host).is_not_null()
	assert_object(stone).is_not_null()
	if host == null or stone == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	await _click(popup.stash_view.tab_button(InventoryStashView.Tab.STONES))
	_driver.hover_control(popup.canvas.item_control(host.instance_id))
	await _frames(2)
	assert_int(popup.inspector.inspected_instance_id()).is_equal(host.instance_id)
	await _click(popup.stash_control(stone.instance_id))
	assert_int(popup.held_instance_id()).is_equal(stone.instance_id)
	_driver.hover_control(popup.canvas.item_control(host.instance_id))
	await _frames(2)
	assert_int(popup.inspector.inspected_instance_id()).is_equal(host.instance_id)
	var socket: Button = popup.inspector.socket_button(StoneEffect.SLOT_PRIMARY)
	assert_object(socket).is_not_null()
	if socket == null:
		return
	await _click(socket)
	await _frames(4)
	assert_int(host.slot_at(StoneEffect.SLOT_PRIMARY)).is_equal(stone.instance_id)
	assert_object(state.inventory.host_of(stone.instance_id)).is_same(host)
	assert_bool(state.inventory.stash.has(stone)).is_false()
	assert_bool(stone.is_placed()).is_false()
	assert_int(popup.held_instance_id()).is_equal(0)

	await _click(popup.inspector.socket_button(StoneEffect.SLOT_PRIMARY))
	await _frames(4)
	assert_int(host.slot_at(StoneEffect.SLOT_PRIMARY)).is_equal(0)
	assert_bool(state.inventory.stash.has(stone)).is_true()


## The socket row has to survive the trip to it. Lifting a stone must not move the panel onto the
## stone, and neither must the pointer crossing another piece on its way from the tray to the
## socket: the socket the player is aiming at has to still be on screen when they get there.
func test_a_held_stone_keeps_the_slotted_item_on_screen() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var host: PlacedItem = state.grant_item("warblade")
	var stone: PlacedItem = state.inventory.stash_item(state.item_definition("regen_stone"))
	var other: PlacedItem = state.inventory.stash_item(state.item_definition("gloom_stone"))
	assert_object(host).is_not_null()
	if host == null or stone == null or other == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	await _click(popup.stash_view.tab_button(InventoryStashView.Tab.STONES))
	_driver.hover_control(popup.canvas.item_control(host.instance_id))
	await _frames(2)
	assert_int(popup.inspector.inspected_instance_id()).is_equal(host.instance_id)

	await _click(popup.stash_control(stone.instance_id))
	assert_int(popup.held_instance_id()).is_equal(stone.instance_id)
	assert_int(popup.inspector.inspected_instance_id()).is_equal(host.instance_id)
	_driver.hover_control(popup.stash_control(other.instance_id))
	await _frames(2)
	assert_int(popup.inspector.inspected_instance_id()).is_equal(host.instance_id)

	var socket: Button = popup.inspector.socket_button(StoneEffect.SLOT_PRIMARY)
	assert_object(socket).is_not_null()
	if socket == null:
		return
	await _click(socket)
	await _frames(4)
	assert_int(host.slot_at(StoneEffect.SLOT_PRIMARY)).is_equal(stone.instance_id)


## A player who lifts the stone first - without ever pointing at the item it belongs in - still gets
## the socket row: the panel goes to the first item the bag owns that takes a stone, so the gesture
## never needs a hover the player did not know to make.
func test_a_stone_lifted_first_finds_the_item_it_belongs_in() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var host: PlacedItem = state.grant_item("warblade")
	var stone: PlacedItem = state.inventory.stash_item(state.item_definition("luck_stone"))
	assert_object(host).is_not_null()
	if host == null or stone == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	await _click(popup.stash_view.tab_button(InventoryStashView.Tab.STONES))
	await _click(popup.stash_control(stone.instance_id))
	assert_int(popup.held_instance_id()).is_equal(stone.instance_id)
	assert_int(popup.inspector.inspected_instance_id()).is_equal(host.instance_id)

	var secondary: Button = popup.inspector.socket_button(StoneEffect.SLOT_PRIMARY + 1)
	assert_object(secondary).is_not_null()
	if secondary == null:
		return
	await _click(secondary)
	await _frames(4)
	assert_int(host.slot_at(StoneEffect.SLOT_PRIMARY + 1)).is_equal(stone.instance_id)
	assert_int(host.slot_at(StoneEffect.SLOT_PRIMARY)).is_equal(0)


## A stone dragged from the tray onto a socket button lands in that socket, not in the first one and
## not back in the tray. `begin_drag` presses on the chip and drags onto the button; the release is
## the drop the window has to read as a socket.
func test_a_stone_dragged_onto_a_socket_fills_that_socket() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var host: PlacedItem = state.grant_item("warblade")
	var stone: PlacedItem = state.inventory.stash_item(state.item_definition("damage_stone"))
	assert_object(host).is_not_null()
	if host == null or stone == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	await _click(popup.stash_view.tab_button(InventoryStashView.Tab.STONES))
	_driver.hover_control(popup.canvas.item_control(host.instance_id))
	await _frames(2)
	_driver.begin_drag(
		popup.stash_control(stone.instance_id),
		popup.inspector.socket_button(StoneEffect.SLOT_PRIMARY + 1)
	)
	await _frames(2)
	assert_int(popup.held_instance_id()).is_equal(stone.instance_id)
	var secondary: Button = popup.inspector.socket_button(StoneEffect.SLOT_PRIMARY + 1)
	assert_object(secondary).is_not_null()
	if secondary == null:
		return
	_driver.end_drag(secondary.get_global_rect().get_center())
	await _frames(4)
	assert_int(host.slot_at(StoneEffect.SLOT_PRIMARY + 1)).is_equal(stone.instance_id)
	assert_int(host.slot_at(StoneEffect.SLOT_PRIMARY)).is_equal(0)
	assert_int(popup.held_instance_id()).is_equal(0)


## A stone is worth two lines its description never carries: what it does in the primary slot, where
## it twists the item's own mechanic, and what it does in a later one, where it compounds on it. Both
## are on the panel, so the slot a player drops it in is a decision rather than a guess.
func test_the_panel_states_what_a_stone_does_in_each_slot() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var stone: PlacedItem = state.inventory.stash_item(state.item_definition("regen_stone"))
	assert_object(stone).is_not_null()
	if stone == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	await _click(popup.stash_view.tab_button(InventoryStashView.Tab.STONES))
	_driver.hover_control(popup.stash_control(stone.instance_id))
	await _frames(2)
	var words: Label = popup.inspector.find_child("InspectorDescription", true, false) as Label
	assert_object(words).is_not_null()
	if words == null:
		return
	var definition: ItemDefinition = state.item_definition("regen_stone")
	assert_str(words.text).contains(StoneText.describe_op(definition, true))
	assert_str(words.text).contains(StoneText.describe_op(definition, false))

## A socketed item reads as the effect its row actually compiles to, in this item's own numbers: the
## panel must not keep promising the authored line once a stone has changed what the item does. The
## stone goes in through the socket button the player presses, so the line is proven to follow the
## same click that moved the stone.
func test_the_panel_rewrites_a_socketed_items_line() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var host: PlacedItem = state.grant_item("warblade")
	var stone: PlacedItem = state.inventory.stash_item(state.item_definition("damage_stone"))
	assert_object(host).is_not_null()
	if host == null or stone == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	_driver.hover_control(popup.canvas.item_control(host.instance_id))
	await _frames(2)
	await _click(popup.stash_view.tab_button(InventoryStashView.Tab.STONES))
	await _click(popup.stash_control(stone.instance_id))
	assert_int(popup.held_instance_id()).is_equal(stone.instance_id)
	var socket: Button = popup.inspector.socket_button(StoneEffect.SLOT_PRIMARY)
	assert_object(socket).is_not_null()
	if socket == null:
		return
	await _click(socket)
	await _frames(4)
	assert_int(host.slot_at(StoneEffect.SLOT_PRIMARY)).is_equal(stone.instance_id)
	var words: Label = popup.inspector.find_child("InspectorDescription", true, false) as Label
	assert_object(words).is_not_null()
	if words == null:
		return
	assert_str(words.text).contains("gain 2 Moxie")
	assert_bool(words.text.contains("gain 1 Moxie")).is_false()
	assert_bool(words.text.contains("+ 4")).is_false()
	var tile: Control = popup.inspector.find_child("Stat_damage_dealt_flat", true, false) as Control
	assert_object(tile).is_not_null()
	if tile == null:
		return
	assert_str((tile.get_child(0) as Label).text).is_equal("+ 4")

## The carried piece tracks the pointer the frame it moves, with no glide behind the hand: it is
## drawn at the pointer minus its grab offset, free of the grid's cell corners, while the grid
## highlight stays on the cell the drop would land on.
func test_the_carried_piece_tracks_the_pointer_wherever_it_goes() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var buckler: PlacedItem = state.grant_item("buckler")
	assert_object(buckler).is_not_null()
	if buckler == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	await _click(popup.canvas.item_control(buckler.instance_id))
	assert_bool(popup.held_preview.has_item()).is_true()
	var cell: Control = popup.canvas.cell_control(Vector2i(6, 6))
	assert_object(cell).is_not_null()
	if cell == null:
		return
	var landing: Vector2 = cell.get_global_rect().position
	var centre: Vector2 = cell.get_global_rect().get_center()
	var hold: Vector2 = popup.held_preview.grab_offset
	_driver.move_to(centre)
	assert_bool(
		popup.held_preview.content_position().is_equal_approx(centre - hold)
	).is_true()
	var off: Vector2 = centre + Vector2(11.0, -9.0)
	_driver.move_to(off)
	await _frames(1)
	assert_bool(
		popup.held_preview.content_position().is_equal_approx(off - hold)
	).is_true()
	assert_bool(popup.held_preview.content_position().is_equal_approx(landing)).is_false()
	assert_object(popup.canvas.find_child("Ghost_0_0", true, false)).is_not_null()


## A recipe preview describes an item the bag does not own yet, so its socket row must not offer a
## drop: the stone would be aimed at a host that has no instance to receive it.
func test_a_recipe_preview_does_not_offer_socket_drops() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var popup: InventoryPopup = await _show_bag(scene)
	await _click(popup.sidebar.craft_button)
	var card: Control = popup.bench_view().get_node_or_null("Craft_warblade") as Control
	assert_object(card).is_not_null()
	if card == null:
		return
	_driver.hover_control(card)
	await _frames(2)
	assert_int(popup.inspector.inspected_instance_id()).is_equal(0)
	var socket: Button = popup.inspector.socket_button(StoneEffect.SLOT_PRIMARY)
	assert_object(socket).is_not_null()
	if socket == null:
		return
	assert_bool(socket.disabled).is_true()
	assert_int(popup.inspector.socket_at(socket.get_global_rect().get_center())).is_equal(-1)

#endregion
