class_name InventoryGuardPlaytestTest
extends GdUnitTestSuite
## Locks the bag window's guard rails through real input: a locked item stays in the viewer while
## another item is picked up or crafted, and a stone released over the open drawer never sockets
## into the stash chip hidden underneath it.

#region Constants
const SCENE_PATH: String = "res://Scenes/BattleScene/BattleScene.tscn"
const SEED: int = 424245
const MAX_WAIT_FRAMES: int = 900
const SETTLE_FRAMES: int = 24
## The intro, the deal and every reaction are animation-driven, and a headless run has no vsync.
const TIME_SCALE: float = 8.0
## Throwaway settings files, so a gate run never overwrites a real answer.
const CONSENT_PATH: String = "user://_bag_guard_consent.json"
const AUDIO_PATH: String = "user://_bag_guard_audio.json"
const HOTKEY_PATH: String = "user://_bag_guard_hotkeys.json"
const CONTROLLER_PATH: String = "user://_bag_guard_controller.json"
const LANGUAGE_PATH: String = "user://_bag_guard_language.json"
const DISPLAY_DIR: String = "user://_bag_guard_display"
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
## A locked item stays in the viewer whatever else the player picks up or crafts: the lock is a
## promise the panel keeps until Unlock, so grabbing another piece or building one from the bench
## must not rewrite it. The lock button is visible on any inspected instance, so the gesture is not
## hidden behind the double click.
func test_a_locked_item_keeps_the_viewer_when_another_item_is_held_or_crafted() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var blade: PlacedItem = state.grant_item("warblade")
	var shard: PlacedItem = state.grant_item("whetstone")
	state.grant_item("salve")
	state.grant_item("salve")
	state.grant_item("salve")
	assert_object(blade).is_not_null()
	assert_object(shard).is_not_null()
	if blade == null or shard == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	_driver.hover_control(popup.canvas.item_control(blade.instance_id))
	await _frames(2)
	assert_bool(popup.inspector.lock_button.is_visible_in_tree()).is_true()
	assert_str(popup.inspector.lock_button.text).is_equal(
		InventoryItemVisuals.copy(InventoryInspector.KEY_LOCK, InventoryInspector.SOURCE_LOCK)
	)
	await _click(popup.inspector.lock_button)
	assert_bool(popup.inspector.is_locked()).is_true()
	assert_int(popup.inspector.inspected_instance_id()).is_equal(blade.instance_id)
	assert_str(popup.inspector.lock_button.text).is_equal(
		InventoryItemVisuals.copy(InventoryInspector.KEY_UNLOCK, InventoryInspector.SOURCE_UNLOCK)
	)

	await _click(popup.canvas.item_control(shard.instance_id))
	assert_int(popup.held_instance_id()).is_equal(shard.instance_id)
	assert_int(popup.inspector.inspected_instance_id()).is_equal(blade.instance_id)
	assert_bool(popup.inspector.is_locked()).is_true()
	_driver.press_key(KEY_ESCAPE)
	await _frames(2)
	assert_int(popup.held_instance_id()).is_equal(0)

	await _click(popup.sidebar.craft_button)
	await _frames(2)
	var craft: Button = popup.bench_view().craft_button("choir")
	assert_object(craft).is_not_null()
	if craft != null:
		await _click(craft)
	assert_int(state.inventory.owned_count("choir")).is_equal(1)
	assert_int(popup.inspector.inspected_instance_id()).is_equal(blade.instance_id)
	assert_bool(popup.inspector.is_locked()).is_true()


## The Lock button pins the host while a stone is already in hand: locking the host must not release
## the stone the player carried to its socket, so the next press fills the slot without re-lifting.
func test_the_lock_button_keeps_a_carried_stone_in_hand() -> void:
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
	await _click(popup.stash_control(stone.instance_id))
	assert_int(popup.held_instance_id()).is_equal(stone.instance_id)
	_driver.hover_control(popup.canvas.item_control(host.instance_id))
	await _frames(2)
	assert_int(popup.inspector.inspected_instance_id()).is_equal(host.instance_id)
	await _click(popup.inspector.lock_button)
	assert_int(popup.held_instance_id()).is_equal(stone.instance_id)
	assert_bool(popup.inspector.is_locked()).is_true()
	assert_int(popup.inspector.inspected_instance_id()).is_equal(host.instance_id)
	var socket: Button = popup.inspector.socket_button(StoneEffect.SLOT_PRIMARY)
	assert_object(socket).is_not_null()
	if socket == null:
		return
	await _click(socket)
	await _frames(4)
	assert_int(host.slot_at(StoneEffect.SLOT_PRIMARY)).is_equal(stone.instance_id)
	assert_int(popup.held_instance_id()).is_equal(0)


## The drawer covers the tray, so opening it releases the stone in hand: nothing is left to socket
## into the chip hidden underneath, and a press on that covered surface never fills a slot sight unseen.
func test_opening_the_drawer_releases_the_stone_before_it_can_socket_a_hidden_chip() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var host: PlacedItem = state.inventory.stash_item(state.item_definition("hollow_idol"))
	var stone: PlacedItem = state.grant_item("damage_stone")
	assert_object(host).is_not_null()
	assert_object(stone).is_not_null()
	if host == null or stone == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	var chip: Control = popup.stash_control(host.instance_id)
	assert_object(chip).is_not_null()
	if chip == null:
		return
	var hidden: Vector2 = chip.get_global_rect().get_center()
	await _click(popup.canvas.item_control(stone.instance_id))
	assert_int(popup.held_instance_id()).is_equal(stone.instance_id)
	await _click(popup.sidebar.craft_button)
	assert_bool(popup.sidebar.is_drawer_open()).is_true()
	assert_bool(popup.sidebar.drawer.get_global_rect().has_point(hidden)).is_true()
	assert_int(popup.held_instance_id()).is_equal(0)
	_driver.hover_at(hidden)
	await _frames(2)
	_driver.click_at(hidden)
	await _frames(4)
	for slot: int in host.socket_count():
		assert_int(host.slot_at(slot)).is_equal(0)


## A stone dragged from the tray and dropped onto a placed item on the grid fills that item's first
## socket - the same result as clicking the item while the stone is in hand - instead of being left
## stuck to the pointer because the cell it landed on is occupied by the host.
func test_a_stone_dropped_onto_a_placed_item_sockets_it() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var host: PlacedItem = state.grant_item("warblade")
	var stone: PlacedItem = state.inventory.stash_item(state.item_definition("damage_stone"))
	assert_object(host).is_not_null()
	assert_object(stone).is_not_null()
	if host == null or stone == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	await _click(popup.stash_view.tab_button(InventoryStashView.Tab.STONES))
	var chip: Control = popup.stash_control(stone.instance_id)
	var target: Control = popup.canvas.item_control(host.instance_id)
	assert_object(chip).is_not_null()
	assert_object(target).is_not_null()
	if chip == null or target == null:
		return
	var landing: Vector2 = target.get_global_rect().get_center()
	var report: Dictionary = _driver.begin_drag(chip, target)
	assert_bool(UiInteractionDriver.report_ok(report)).override_failure_message(
		UiInteractionDriver.report_reason(report)
	).is_true()
	await _frames(2)
	assert_bool(popup.canvas.preview_fits()).is_true()
	_driver.end_drag(landing)
	await _frames(6)
	assert_int(host.slot_at(StoneEffect.SLOT_PRIMARY)).is_equal(stone.instance_id)
	assert_int(popup.held_instance_id()).is_equal(0)


## A stone dragged onto a stashed host fills that host's socket instead of parking the stone, and the
## tray keeps the pile the chip is on even though the pointer crosses the tray's header on the way: a
## pile that switched the moment the tray was entered would take the target from the pointer.
func test_a_stone_dragged_onto_a_stashed_host_keeps_its_pile_on_screen() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var host: PlacedItem = state.inventory.stash_item(state.item_definition("hollow_idol"))
	var stone: PlacedItem = state.grant_item("damage_stone")
	assert_object(host).is_not_null()
	assert_object(stone).is_not_null()
	if host == null or stone == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	assert_int(popup.stash_view.active_tab()).is_equal(InventoryStashView.Tab.ITEMS)
	var chip: Control = popup.stash_control(host.instance_id)
	var source: Control = popup.canvas.item_control(stone.instance_id)
	assert_object(chip).is_not_null()
	assert_object(source).is_not_null()
	if chip == null or source == null:
		return
	var header: Vector2 = Vector2(
		chip.get_global_rect().get_center().x, popup.stash_view.get_global_rect().position.y + 8.0
	)
	var route: Array[Vector2] = [header]
	var report: Dictionary = _driver.begin_drag(source, chip, route)
	assert_bool(UiInteractionDriver.report_ok(report)).override_failure_message(
		UiInteractionDriver.report_reason(report)
	).is_true()
	await _frames(2)
	assert_int(popup.stash_view.active_tab()).is_equal(InventoryStashView.Tab.ITEMS)
	_driver.end_drag(chip.get_global_rect().get_center())
	await _frames(6)
	assert_int(host.slot_at(StoneEffect.SLOT_PRIMARY)).is_equal(stone.instance_id)
	assert_int(popup.held_instance_id()).is_equal(0)


## Clicking a stashed host while a stone is in hand fills its first socket, exactly as clicking a
## placed host does: the click-to-place the window's hint advertises has to reach the tray too, or
## the press drops the stone and hands the player the host instead.
func test_clicking_a_stashed_host_while_holding_a_stone_sockets_it() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var host: PlacedItem = state.inventory.stash_item(state.item_definition("hollow_idol"))
	var stone: PlacedItem = state.grant_item("damage_stone")
	assert_object(host).is_not_null()
	assert_object(stone).is_not_null()
	if host == null or stone == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	await _click(popup.canvas.item_control(stone.instance_id))
	assert_int(popup.held_instance_id()).is_equal(stone.instance_id)
	var chip: Control = popup.stash_control(host.instance_id)
	assert_object(chip).is_not_null()
	if chip == null:
		return
	await _click(chip)
	assert_int(host.slot_at(StoneEffect.SLOT_PRIMARY)).is_equal(stone.instance_id)
	assert_int(popup.held_instance_id()).is_equal(0)


## The scrim dims the bag behind an open drawer, so a press on that dimmed surface closes the drawer
## instead of being swallowed: a covered surface reads as blocked, not as dead.
func test_clicking_the_scrim_closes_the_open_drawer() -> void:
	var scene: BattleScene = await _open()
	_clear_bag(scene)
	var popup: InventoryPopup = await _show_bag(scene)
	await _click(popup.sidebar.craft_button)
	assert_bool(popup.sidebar.is_drawer_open()).is_true()
	var point: Vector2 = popup.inspector.get_global_rect().get_center()
	_driver.click_at(point)
	await _frames(2)
	assert_bool(popup.sidebar.is_drawer_open()).is_false()


## Escape unwinds one layer at a time: it closes the open drawer before it closes the window, so a
## player who opened Craft by accident does not lose the whole inventory.
func test_escape_closes_the_drawer_before_the_window() -> void:
	var scene: BattleScene = await _open()
	_clear_bag(scene)
	var popup: InventoryPopup = await _show_bag(scene)
	await _click(popup.sidebar.craft_button)
	assert_bool(popup.sidebar.is_drawer_open()).is_true()
	_driver.press_key(KEY_ESCAPE)
	await _frames(2)
	assert_bool(popup.sidebar.is_drawer_open()).is_false()
	assert_bool(popup.is_open()).is_true()


## Reopening the bag starts from the closed rail: a drawer left open when the window closed must not
## come back covering the grid on the next open.
func test_reopening_the_window_starts_with_the_drawer_closed() -> void:
	var scene: BattleScene = await _open()
	_clear_bag(scene)
	var popup: InventoryPopup = await _show_bag(scene)
	await _click(popup.sidebar.craft_button)
	assert_bool(popup.sidebar.is_drawer_open()).is_true()
	await _click(popup.close_button)
	await _frames(2)
	assert_bool(popup.is_open()).is_false()
	await _click(_bag_button(scene))
	await _frames(4)
	assert_bool(popup.is_open()).is_true()
	assert_bool(popup.sidebar.is_drawer_open()).is_false()


## Opening a drawer drops the piece in hand: a carried piece cannot float over a bag the drawer just
## covered, where every drop target behind the scrim is blocked.
func test_opening_a_drawer_releases_the_piece_in_hand() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var item: PlacedItem = state.grant_item("warblade")
	assert_object(item).is_not_null()
	if item == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	await _click(popup.canvas.item_control(item.instance_id))
	assert_int(popup.held_instance_id()).is_equal(item.instance_id)
	await _click(popup.sidebar.craft_button)
	assert_bool(popup.sidebar.is_drawer_open()).is_true()
	assert_int(popup.held_instance_id()).is_equal(0)


## A double click locks the item without leaving a copy in the hand: the second press is consumed by
## the window, so the grabbed tile it would otherwise hit never picks the piece back up.
func test_a_double_click_locks_the_item_without_leaving_it_in_hand() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var blade: PlacedItem = state.grant_item("warblade")
	assert_object(blade).is_not_null()
	if blade == null:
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
	assert_int(popup.held_instance_id()).is_equal(0)
	assert_int(popup.inspector.inspected_instance_id()).is_equal(blade.instance_id)


## A drop that lands nowhere leaves nothing armed: after a refused drag the next press is a press,
## not the release half of a drag that parks the piece in the tray and switches the pile under it.
func test_a_refused_drag_does_not_stash_the_piece_on_the_next_click() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var shard: PlacedItem = state.grant_item("whetstone")
	var wall: PlacedItem = state.grant_item("banner")
	assert_object(shard).is_not_null()
	assert_object(wall).is_not_null()
	if shard == null or wall == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	var source: Control = popup.canvas.item_control(shard.instance_id)
	var occupied: Control = popup.canvas.item_control(wall.instance_id)
	assert_object(source).is_not_null()
	assert_object(occupied).is_not_null()
	if source == null or occupied == null:
		return
	var report: Dictionary = _driver.begin_drag(source, occupied)
	assert_bool(UiInteractionDriver.report_ok(report)).override_failure_message(
		UiInteractionDriver.report_reason(report)
	).is_true()
	_driver.end_drag(occupied.get_global_rect().get_center())
	await _frames(2)
	assert_int(popup.held_instance_id()).is_equal(shard.instance_id)
	assert_int(state.inventory.placed.size()).is_equal(2)
	var items_tab: Button = popup.stash_view.tab_button(InventoryStashView.Tab.ITEMS)
	assert_object(items_tab).is_not_null()
	if items_tab == null:
		return
	await _click(items_tab)
	assert_int(popup.held_instance_id()).is_equal(shard.instance_id)
	assert_int(popup.stash_view.active_tab()).is_equal(InventoryStashView.Tab.ITEMS)
	assert_int(state.inventory.stash.size()).is_equal(0)


## A stone right-clicked off the grid is in the pile the player is not looking at: the tray has to
## show it, or parking the piece reads as deleting it.
func test_right_clicking_a_placed_stone_shows_it_in_the_stones_pile() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var stone: PlacedItem = state.grant_item("damage_stone")
	assert_object(stone).is_not_null()
	if stone == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	assert_int(popup.stash_view.active_tab()).is_equal(InventoryStashView.Tab.ITEMS)
	var tile: Control = popup.canvas.item_control(stone.instance_id)
	assert_object(tile).is_not_null()
	if tile == null:
		return
	var point: Vector2 = tile.get_global_rect().get_center()
	_driver.press_button_at(MOUSE_BUTTON_RIGHT, point)
	_driver.release_button_at(MOUSE_BUTTON_RIGHT, point)
	await _frames(2)
	assert_int(state.inventory.stash.size()).is_equal(1)
	assert_int(popup.stash_view.active_tab()).is_equal(InventoryStashView.Tab.STONES)


## A stone in a support slot is drawn as a support stone: the lit pip marks the primary slot, so a
## slot 1 stone with slot 0 empty must not claim the item's own effect was rewritten.
func test_a_support_stone_pip_does_not_wear_the_primary_border() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var host: PlacedItem = state.grant_item("warblade")
	var stone: PlacedItem = state.inventory.stash_item(state.item_definition("damage_stone"))
	assert_object(host).is_not_null()
	assert_object(stone).is_not_null()
	if host == null or stone == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	await _click(popup.stash_view.tab_button(InventoryStashView.Tab.STONES))
	_driver.hover_control(popup.canvas.item_control(host.instance_id))
	await _frames(2)
	await _click(popup.stash_control(stone.instance_id))
	assert_int(popup.held_instance_id()).is_equal(stone.instance_id)
	_driver.hover_control(popup.canvas.item_control(host.instance_id))
	await _frames(2)
	var socket: Button = popup.inspector.socket_button(1)
	assert_object(socket).is_not_null()
	if socket == null:
		return
	await _click(socket)
	await _frames(4)
	assert_int(host.slot_at(1)).is_equal(stone.instance_id)
	assert_int(host.slot_at(StoneEffect.SLOT_PRIMARY)).is_equal(0)
	var wrapper: Control = popup.canvas.find_child(
		"Item_%d" % host.instance_id, true, false
	) as Control
	assert_object(wrapper).is_not_null()
	if wrapper == null:
		return
	var pip: Panel = wrapper.find_child("Pip_1", true, false) as Panel
	assert_object(pip).is_not_null()
	if pip == null:
		return
	var box: StyleBoxFlat = pip.get_theme_stylebox("panel") as StyleBoxFlat
	assert_object(box).is_not_null()
	if box == null:
		return
	assert_int(box.border_width_top).is_equal(1)


## A stone taken out of a socket lands in the tray, so the switch must name the pile it landed in: a
## stone the tray is not showing reads as one the panel deleted.
func test_unsocketing_a_stone_shows_the_pile_it_landed_in() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var host: PlacedItem = state.grant_item("warblade")
	var stone: PlacedItem = state.inventory.stash_item(state.item_definition("damage_stone"))
	assert_object(host).is_not_null()
	assert_object(stone).is_not_null()
	if host == null or stone == null:
		return
	assert_bool(
		InventorySockets.socket(state, host.instance_id, stone.instance_id, StoneEffect.SLOT_PRIMARY)
	).is_true()
	var popup: InventoryPopup = await _show_bag(scene)
	assert_int(popup.stash_view.active_tab()).is_equal(InventoryStashView.Tab.ITEMS)
	_driver.hover_control(popup.canvas.item_control(host.instance_id))
	await _frames(2)
	var socket: Button = popup.inspector.socket_button(StoneEffect.SLOT_PRIMARY)
	assert_object(socket).is_not_null()
	if socket == null:
		return
	await _click(socket)
	await _frames(4)
	assert_int(host.slot_at(StoneEffect.SLOT_PRIMARY)).is_equal(0)
	assert_int(popup.stash_view.active_tab()).is_equal(InventoryStashView.Tab.STONES)
	assert_object(popup.stash_control(stone.instance_id)).is_not_null()


## A piece put back on the tray's pile while the tray shows the other one reappears where the player
## put it: a landing out of sight reads as a press that did nothing.
func test_returning_a_stashed_piece_shows_the_pile_it_is_on() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var stone: PlacedItem = state.inventory.stash_item(state.item_definition("damage_stone"))
	assert_object(stone).is_not_null()
	if stone == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	await _click(popup.stash_view.tab_button(InventoryStashView.Tab.STONES))
	await _click(popup.stash_control(stone.instance_id))
	assert_int(popup.held_instance_id()).is_equal(stone.instance_id)
	await _click(popup.stash_view.tab_button(InventoryStashView.Tab.ITEMS))
	assert_int(popup.held_instance_id()).is_equal(stone.instance_id)
	var floor_point: Vector2 = _stash_floor(popup)
	_driver.press_button_at(MOUSE_BUTTON_LEFT, floor_point)
	_driver.release_button_at(MOUSE_BUTTON_LEFT, floor_point)
	await _frames(2)
	assert_int(popup.held_instance_id()).is_equal(0)
	assert_int(popup.stash_view.active_tab()).is_equal(InventoryStashView.Tab.STONES)
	assert_object(popup.stash_control(stone.instance_id)).is_not_null()


## The tray's header is the strip that switches its pile: a press that misses a tab by a few pixels
## must not park the piece in hand the way a press on the well under it does.
func test_the_tray_header_does_not_park_the_piece_in_hand() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var piece: PlacedItem = state.grant_item("banner")
	assert_object(piece).is_not_null()
	if piece == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	await _click(popup.canvas.item_control(piece.instance_id))
	assert_int(popup.held_instance_id()).is_equal(piece.instance_id)
	var title: Control = popup.stash_view.find_child("StashTitle", true, false) as Control
	assert_object(title).is_not_null()
	if title == null:
		return
	var header_point: Vector2 = title.get_global_rect().get_center()
	_driver.press_button_at(MOUSE_BUTTON_LEFT, header_point)
	_driver.release_button_at(MOUSE_BUTTON_LEFT, header_point)
	await _frames(2)
	assert_int(popup.held_instance_id()).is_equal(piece.instance_id)
	assert_int(state.inventory.stash.size()).is_equal(0)


## A socket pip is drawn inside the cell it marks: a choir's footprint corner is empty, so a pip
## anchored to the box would hang over the grid beside the item - or over a neighbour's cell.
func test_a_socket_pip_sits_inside_the_cell_it_marks() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var host: PlacedItem = state.grant_item("choir")
	var stone: PlacedItem = state.inventory.stash_item(state.item_definition("damage_stone"))
	assert_object(host).is_not_null()
	assert_object(stone).is_not_null()
	if host == null or stone == null:
		return
	assert_bool(InventorySockets.socket(state, host.instance_id, stone.instance_id, 1)).is_true()
	var popup: InventoryPopup = await _show_bag(scene)
	var wrapper: Control = popup.canvas.find_child(
		"Item_%d" % host.instance_id, true, false
	) as Control
	assert_object(wrapper).is_not_null()
	if wrapper == null:
		return
	var pip: Panel = wrapper.find_child("Pip_1", true, false) as Panel
	assert_object(pip).is_not_null()
	if pip == null:
		return
	var marked: Vector2i = host.origin + Vector2i(1, 1)
	var tile: Control = wrapper.get_node_or_null(
		"Tile_%d_%d_%d" % [host.instance_id, marked.x, marked.y]
	) as Control
	assert_object(tile).is_not_null()
	if tile == null:
		return
	assert_float(pip.size.y).is_equal(InventoryGridCanvas.PIP_SIZE)
	assert_bool(tile.get_global_rect().encloses(pip.get_global_rect())).is_true()


## A full socket row fits the cell it marks on the smallest grid the window shrinks to: three pips
## at their full size plus their gaps are wider than a `MIN_CELL_SIZE` cell, so the row has to give
## ground instead of spilling out over the grid beside the item.
func test_a_full_socket_row_fits_the_cell_when_the_grid_shrinks() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var host: PlacedItem = state.grant_item("choir")
	assert_object(host).is_not_null()
	if host == null:
		return
	for slot: int in host.socket_count():
		var stone: PlacedItem = state.inventory.stash_item(state.item_definition("damage_stone"))
		assert_object(stone).is_not_null()
		if stone == null:
			return
		assert_bool(InventorySockets.socket(state, host.instance_id, stone.instance_id, slot)).is_true()
	var popup: InventoryPopup = await _show_bag(scene)
	popup.canvas.set_cell_size(InventoryScreenFit.MIN_CELL_SIZE)
	await _frames(2)
	assert_float(popup.canvas.cell_size).is_equal(InventoryScreenFit.MIN_CELL_SIZE)
	var wrapper: Control = popup.canvas.find_child(
		"Item_%d" % host.instance_id, true, false
	) as Control
	assert_object(wrapper).is_not_null()
	if wrapper == null:
		return
	var marked: Vector2i = host.origin + Vector2i(1, 1)
	var tile: Control = wrapper.get_node_or_null(
		"Tile_%d_%d_%d" % [host.instance_id, marked.x, marked.y]
	) as Control
	assert_object(tile).is_not_null()
	if tile == null:
		return
	for slot: int in host.socket_count():
		var pip: Panel = wrapper.find_child("Pip_%d" % slot, true, false) as Panel
		assert_object(pip).is_not_null()
		if pip == null:
			return
		assert_bool(tile.get_global_rect().encloses(pip.get_global_rect())).is_true()
	var primary: Panel = wrapper.find_child(
		"Pip_%d" % StoneEffect.SLOT_PRIMARY, true, false
	) as Panel
	assert_object(primary).is_not_null()
	if primary == null:
		return
	var style: StyleBoxFlat = primary.get_theme_stylebox("panel") as StyleBoxFlat
	assert_object(style).is_not_null()
	if style == null:
		return
	assert_int(style.border_width_left).is_equal(1)


## A piece dragged across the window and let go on the tray's header stays in hand: that strip
## switches the pile, so it must not park the piece the way the well under it does.
func test_a_drag_released_on_the_tray_header_keeps_the_piece_in_hand() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var piece: PlacedItem = state.grant_item("banner")
	assert_object(piece).is_not_null()
	if piece == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	var tile: Control = popup.canvas.item_control(piece.instance_id)
	assert_object(tile).is_not_null()
	var title: Control = popup.stash_view.find_child("StashTitle", true, false) as Control
	assert_object(title).is_not_null()
	if tile == null or title == null:
		return
	_driver.drag_between(tile.get_global_rect().get_center(), title.get_global_rect().get_center())
	await _frames(2)
	assert_int(popup.held_instance_id()).is_equal(piece.instance_id)
	assert_int(state.inventory.stash.size()).is_equal(0)


## A stashed piece carried onto the header keeps its grid look: the strip takes the pointer off the
## chip, not the piece out of the tray, so the chip the player sees is never the one they get back.
func test_a_stashed_piece_dragged_onto_the_header_keeps_its_grid_look() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var piece: PlacedItem = state.grant_item("banner")
	assert_object(piece).is_not_null()
	if piece == null:
		return
	assert_bool(state.stash_inventory_item(piece.instance_id)).is_true()
	var popup: InventoryPopup = await _show_bag(scene)
	await _frames(2)
	var chip: Control = popup.stash_control(piece.instance_id)
	var title: Control = popup.stash_view.find_child("StashTitle", true, false) as Control
	assert_object(chip).is_not_null()
	assert_object(title).is_not_null()
	if chip == null or title == null:
		return
	var report: Dictionary = _driver.begin_drag(chip, title)
	assert_bool(UiInteractionDriver.report_ok(report)).override_failure_message(
		UiInteractionDriver.report_reason(report)
	).is_true()
	await _frames(2)
	assert_bool(popup.held_preview.is_chip_mode()).is_false()
	_driver.end_drag(title.get_global_rect().get_center())
	await _frames(2)
	assert_int(popup.held_instance_id()).is_equal(piece.instance_id)
	assert_int(state.inventory.stash.size()).is_equal(1)


## A piece the bench builds with nowhere to place it lands in the tray, so the switch must name the
## pile it landed in: a landing out of sight is the same "where did it go?" the other three paths
## were fixed for.
func test_crafting_a_piece_onto_the_tray_shows_the_pile_it_landed_in() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	for index: int in range(16):
		assert_object(state.grant_item("bulwark")).is_not_null()
	for index: int in range(3):
		assert_object(state.inventory.stash_item(state.item_definition("salve"))).is_not_null()
	var popup: InventoryPopup = await _show_bag(scene)
	await _click(popup.stash_view.tab_button(InventoryStashView.Tab.STONES))
	assert_int(popup.stash_view.active_tab()).is_equal(InventoryStashView.Tab.STONES)
	await _click(popup.sidebar.craft_button)
	var craft: Button = popup.bench_view().craft_button("choir")
	assert_object(craft).is_not_null()
	if craft == null:
		return
	await _click(craft)
	assert_int(state.inventory.owned_count("choir")).is_equal(1)
	assert_int(popup.stash_view.active_tab()).is_equal(InventoryStashView.Tab.ITEMS)
	assert_int(state.inventory.stash.size()).is_equal(1)
	if state.inventory.stash.is_empty():
		return
	var crafted: PlacedItem = state.inventory.find(state.inventory.stash[0].instance_id)
	assert_object(crafted).is_not_null()
	assert_object(popup.stash_control(state.inventory.stash[0].instance_id)).is_not_null()


## A stone dropped into a slot that already holds one swaps the old stone into the tray, so the
## switch must name the pile it landed in: the piece the player now misses is the one they did not
## carry, and the pile showing the piece in hand is the wrong pile to leave them on.
func test_replacing_a_socketed_stone_shows_where_the_old_one_landed() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var host: PlacedItem = state.grant_item("warblade")
	var carried: PlacedItem = state.grant_item("damage_stone")
	var seated: PlacedItem = state.inventory.stash_item(state.item_definition("regen_stone"))
	assert_object(host).is_not_null()
	assert_object(carried).is_not_null()
	assert_object(seated).is_not_null()
	if host == null or carried == null or seated == null:
		return
	assert_bool(
		InventorySockets.socket(state, host.instance_id, seated.instance_id, StoneEffect.SLOT_PRIMARY)
	).is_true()
	var popup: InventoryPopup = await _show_bag(scene)
	assert_int(popup.stash_view.active_tab()).is_equal(InventoryStashView.Tab.ITEMS)
	_driver.hover_control(popup.canvas.item_control(host.instance_id))
	await _frames(2)
	await _click(popup.canvas.item_control(carried.instance_id))
	assert_int(popup.held_instance_id()).is_equal(carried.instance_id)
	_driver.hover_control(popup.canvas.item_control(host.instance_id))
	await _frames(2)
	var socket: Button = popup.inspector.socket_button(StoneEffect.SLOT_PRIMARY)
	assert_object(socket).is_not_null()
	if socket == null:
		return
	assert_int(popup.inspector.inspected_instance_id()).is_equal(host.instance_id)
	assert_int(host.slot_at(StoneEffect.SLOT_PRIMARY)).is_equal(seated.instance_id)
	await _click(socket)
	assert_int(host.slot_at(StoneEffect.SLOT_PRIMARY)).is_equal(carried.instance_id)
	assert_bool(state.inventory.stash.has(seated)).is_true()
	assert_int(popup.stash_view.active_tab()).is_equal(InventoryStashView.Tab.STONES)
	assert_object(popup.stash_control(seated.instance_id)).is_not_null()


## The lock exists so a stone can travel to a host's socket without the viewer following the
## pointer, so a piece that offers no slot has nothing to hold: locking one would strand the viewer
## on it and hide every host the stone in hand is meant for.
func test_a_piece_with_no_socket_cannot_be_locked() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var stone: PlacedItem = state.grant_item("whetstone")
	assert_object(stone).is_not_null()
	if stone == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	var tile: Control = popup.canvas.item_control(stone.instance_id)
	assert_object(tile).is_not_null()
	if tile == null:
		return
	_driver.hover_control(tile)
	await _frames(2)
	assert_bool(popup.inspector.lock_button.is_visible_in_tree()).is_false()
	var report: Dictionary = _driver.double_click_control(tile)
	assert_bool(UiInteractionDriver.report_ok(report)).override_failure_message(
		UiInteractionDriver.report_reason(report)
	).is_true()
	await _frames(2)
	assert_bool(popup.inspector.is_locked()).is_false()
	assert_int(popup.held_instance_id()).is_equal(0)


## A right click is the rotate gesture the hint promises, so with a piece in hand it must turn that
## piece even when the pointer sits over a neighbour: the neighbour is what the carried piece is
## aimed *at*, and stashing it is a placed item vanishing under a press the player made to turn.
func test_a_right_click_while_carrying_turns_the_piece_instead_of_stashing_its_neighbour() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	var carried: PlacedItem = state.grant_item("banner")
	var neighbour: PlacedItem = state.grant_item("bulwark")
	assert_object(carried).is_not_null()
	assert_object(neighbour).is_not_null()
	if carried == null or neighbour == null:
		return
	var popup: InventoryPopup = await _show_bag(scene)
	await _click(popup.canvas.item_control(carried.instance_id))
	assert_int(popup.held_instance_id()).is_equal(carried.instance_id)
	var before: Vector2 = popup.held_preview.content_size()
	assert_bool(is_equal_approx(before.x, before.y)).is_false()
	var target: Control = popup.canvas.item_control(neighbour.instance_id)
	assert_object(target).is_not_null()
	if target == null:
		return
	var point: Vector2 = target.get_global_rect().get_center()
	_driver.press_button_at(MOUSE_BUTTON_RIGHT, point)
	_driver.release_button_at(MOUSE_BUTTON_RIGHT, point)
	await _frames(3)
	assert_bool(state.inventory.stash.has(neighbour)).is_false()
	assert_object(state.inventory.find(neighbour.instance_id)).is_not_null()
	assert_int(popup.held_instance_id()).is_equal(carried.instance_id)
	var after: Vector2 = popup.held_preview.content_size()
	assert_float(after.x).is_equal(before.y)
	assert_float(after.y).is_equal(before.x)


## The window is modal and read on the keyboard, so nothing in it may take focus: a focused button
## eats the Space/Enter the board's own hotkeys read, and the bag's X closing on one is a window
## shutting under a press aimed at a cell.
func test_no_control_in_the_bag_window_takes_keyboard_focus() -> void:
	var scene: BattleScene = await _open()
	var state: GameState = _clear_bag(scene)
	assert_object(state).is_not_null()
	var popup: InventoryPopup = await _show_bag(scene)
	await _click(popup.stash_view.tab_button(InventoryStashView.Tab.STONES))
	await _click(popup.sidebar.craft_button)
	var owner: Control = scene.get_viewport().gui_get_focus_owner()
	assert_bool(owner != null and popup.is_ancestor_of(owner)).is_false()
	assert_int(popup.close_button.focus_mode).is_equal(Control.FOCUS_NONE)
	assert_int(popup.rotate_button.focus_mode).is_equal(Control.FOCUS_NONE)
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


# FLOOR: the empty part of the tray under its chips, where a press is a press on the well itself.
func _stash_floor(popup: InventoryPopup) -> Vector2:
	var rect: Rect2 = popup.stash_view.get_global_rect()
	return Vector2(rect.get_center().x, rect.end.y - 6.0)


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
