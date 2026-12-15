class_name InventoryPopup
extends Control
## The shared inventory window: the grid the squad is packing, the stash of items that do not fit
## yet, the item viewer beside it and the tray under both; tools live in the sidebar rail.
##
## The layout follows the decision. The bag is the window's subject, so it takes the upper left at
## the largest cell size the tray under it leaves; the item viewer is the column beside it, and the
## tray spans the width under both, split between items and stones. Crafting and the squad bonus
## live in a rail on the left (`Scenes/HUD/InventorySidebar.gd`) that opens over the bag, so neither
## crowds it and the grid never reflows when one opens.
##
## A piece in hand is answered from the pointer, never from the control under it; the release that
## lands it is read in `_input()`, because Godot delivers a release to whichever control took the
## press. The stone in hand is the one thing that changes what the panel shows: it keeps describing
## the item the stone is for, so the socket row cannot disappear from under the pointer carrying it.
##
## Built in code, so no `.tscn` is hand-edited. It calls down into `GameState` for every change
## (`move_inventory_item`, `stash_inventory_item`, `craft_inventory_item`) and emits
## `inventory_changed` so its owner can re-read the battle.

#region Signals
## The window closed itself (its close button, a click on the backdrop or Escape).
signal closed()
## The bag changed, so the owner can re-read the run (the modifiers are already in sync).
signal inventory_changed()
#endregion

#region Constants
const BACKDROP_COLOR: Color = Color(0.0, 0.0, 0.0, 0.55)
const FADE_TIME: float = 0.12
## The scrim that dims the bag behind an open sidebar drawer, so a covered surface reads as blocked.
const SCRIM_COLOR: Color = Color(0.0, 0.0, 0.0, 0.45)
## How far the pointer has to travel before a press becomes a drag. Godot's own drag threshold is
## about this; a shorter one turns the tremor of a click into a drop somewhere else.
const DRAG_THRESHOLD: float = 8.0
## How long the piece takes to travel back to the chip it was lifted from, in seconds.
const RETURN_TIME: float = 0.18

## Interface copy, from Data/Localization/ui_strings.json. The English source is the fallback
## until a translator fills the catalog in.
const KEY_TITLE: String = "ui.inventory.title"
const SOURCE_TITLE: String = "INVENTORY"
const KEY_HINT: String = "ui.inventory.hint"
const SOURCE_HINT: String = "Placed items buff every ally. Stashed items grant nothing until they fit."
const KEY_HOLDING: String = "ui.inventory.holding"
const SOURCE_HOLDING: String = "Holding %s - click a cell to place it, right click or R to rotate, double click to lock it, Escape to let go."
const KEY_CRAFTED: String = "ui.inventory.crafted"
const SOURCE_CRAFTED: String = "%s built - %s"
const KEY_CRAFTED_PLACED: String = "ui.inventory.crafted.placed"
const SOURCE_CRAFTED_PLACED: String = "placed in the bag"
const KEY_CRAFTED_STASHED: String = "ui.inventory.crafted.stashed"
const SOURCE_CRAFTED_STASHED: String = "no room yet, so it is in the stash"
const KEY_CELLS: String = "ui.inventory.cells"
const SOURCE_CELLS: String = "%d of %d cells used"
const KEY_CLOSE: String = "ui.inventory.close"
const SOURCE_CLOSE: String = "Close"
#endregion

#region Public Variables
## The run whose bag this window shows. Set by the binding before `open_with`.
var state: GameState
## The window's own controls, exposed so tooling can click them with real input and read the
## result back without reaching into private state.
var title_label: Label
var hint_label: Label
var cells_label: Label
var close_button: Button
var rotate_button: Button
var canvas: InventoryGridCanvas
## The tray the stashed items sit in. A press on it parks the item in hand; a piece dragged onto it
## lands there, which is why it is a view of its own rather than a row of chips.
var stash_view: InventoryStashView
## The panel that explains the item under the pointer - and holds it while it is locked.
var inspector: InventoryInspector
## The rail the crafting bench and the squad bonus fold into, so neither crowds the bag.
var sidebar: InventorySidebar
## The board's one hover slab, injected by the binding so a piece in the hand can hold it shut.
var tooltip_overlay: HudTooltipOverlay
## The piece the player is carrying, drawn under the pointer so a player can still read what they
## hold while the pointer travels to the cells it is aiming at.
var held_preview: InventoryHeldPreview
#endregion

#region Private Variables
var _backdrop: ColorRect
var _panel: PanelContainer
var _body: Control
var _main: Control
var _bag_column: Control
var _bag_band: Control
var _scrim: ColorRect
var _held_instance_id: int = 0
var _held_rotation: int = 0
var _hover_cell: Vector2i = Vector2i(-1, -1)
var _inspected_item_id: String = ""
var _inspected_instance_id: int = 0
var _locked_instance_id: int = 0
var _last_slotted_instance_id: int = 0
var _pointer: Vector2 = Vector2.ZERO
var _pointer_valid: bool = false
var _drag_origin: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _held_from_stash: bool = false
#endregion


#region Lifecycle Methods
func _init() -> void:
	name = "InventoryPopup"
	visible = false
	# Opaque to clicks: the window must never let a click through to the hand behind it.
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_layout()


func _ready() -> void:
	set_process_input(true)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var viewport: Viewport = get_viewport()
	if viewport != null and not viewport.size_changed.is_connected(_fit_to_viewport):
		viewport.size_changed.connect(_fit_to_viewport)
	_fit_to_viewport()


# MODAL: `_input()` owns pointer/Escape/R; BattleScene.has_blocking_modal_open() gates keys/pad.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	if _track_lock_gesture(event):
		get_viewport().set_input_as_handled()
		return
	if _track_pointer(event):
		return
	var key_event: InputEventKey = event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return
	if key_event.keycode == KEY_ESCAPE:
		if _held_instance_id > 0:
			_let_go()
		elif sidebar != null and sidebar.is_drawer_open():
			sidebar.close_drawer()
		else:
			close_popup()
		get_viewport().set_input_as_handled()
		return
	if key_event.keycode == KEY_R:
		if _held_instance_id > 0:
			rotate_held()
		get_viewport().set_input_as_handled()
#endregion


#region Public Methods
## Shows the window for `run` and redraws it from the bag as it stands. A run restarts instance ids,
## so the item viewer starts on its prompt instead of on the last run's pick.
func open_with(run: GameState) -> void:
	state = run
	_let_go()
	unlock_inspected()
	_last_slotted_instance_id = 0
	_set_inspected("", 0)
	if sidebar != null:
		sidebar.close_drawer()
	visible = true
	_fit_to_viewport()
	_sync_scrim()
	canvas.setup(state.inventory, state.item_definitions())
	sidebar.setup(state)
	refresh()
	modulate = Color(1.0, 1.0, 1.0, 0.0)
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, AccessibilityProfile.motion_duration(FADE_TIME))


## Redraws the grid, the tray, the sidebar's views, the item viewer and the summary from the bag.
func refresh() -> void:
	if state == null:
		return
	if _held_instance_id > 0 and state.inventory.find(_held_instance_id) == null:
		_let_go()
	if _locked_instance_id > 0 and state.inventory.find(_locked_instance_id) == null:
		unlock_inspected()
	if _inspected_instance_id > 0 and state.inventory.find(_inspected_instance_id) == null:
		_set_inspected("", 0)
	if _last_slotted_instance_id > 0 and state.inventory.find(_last_slotted_instance_id) == null:
		_last_slotted_instance_id = 0
	canvas.setup(state.inventory, state.item_definitions())
	sidebar.refresh()
	_refresh_stash()
	_refresh_inspector()
	_refresh_cells()
	_refresh_hint()


## Closes the window. The owner re-reads nothing: nothing about the board changed.
func close_popup() -> void:
	if not visible:
		return
	_let_go()
	unlock_inspected()
	visible = false
	closed.emit()


## True while the window is on screen.
func is_open() -> bool:
	return visible


## Turns the item in hand a quarter clockwise and previews it where the pointer last was.
func rotate_held() -> void:
	if _held_instance_id <= 0:
		return
	_held_rotation = posmod(_held_rotation + 1, 4)
	if held_preview != null:
		held_preview.rotate(_held_rotation)
	_preview_at_pointer()


## The instance currently in hand, or 0 for none. Read by tooling and by the owner's hint text.
func held_instance_id() -> int:
	return _held_instance_id


## The item the inspector is describing, or an empty id while it shows its prompt.
func inspected_item_id() -> String:
	return _inspected_item_id


## The crafting bench, so tooling can press a real Craft button through it.
func bench_view() -> InventoryBenchView:
	return sidebar.bench_view if sidebar != null else null


## The stash chip for `instance_id`, so tooling can click it where a player would pick it up.
func stash_control(instance_id: int) -> Control:
	return stash_view.chip(instance_id) if stash_view != null else null
#endregion


#region Private Methods
func _build_layout() -> void:
	_backdrop = ColorRect.new()
	_backdrop.name = "Backdrop"
	_backdrop.color = BACKDROP_COLOR
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.gui_input.connect(_on_backdrop_input)
	add_child(_backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.name = "Center"
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_theme_stylebox_override(
		"panel",
		InventoryChrome.panel_box(
			InventoryScreenFit.CORNER_RADIUS, InventoryScreenFit.BORDER_WIDTH
		)
	)
	center.add_child(_panel)

	var margin: MarginContainer = MarginContainer.new()
	margin.name = "Margin"
	margin.add_theme_constant_override("margin_left", InventoryScreenFit.PADDING)
	margin.add_theme_constant_override("margin_right", InventoryScreenFit.PADDING)
	margin.add_theme_constant_override("margin_top", InventoryScreenFit.PADDING)
	margin.add_theme_constant_override("margin_bottom", InventoryScreenFit.PADDING)
	_panel.add_child(margin)

	var column: VBoxContainer = VBoxContainer.new()
	column.name = "Column"
	column.add_theme_constant_override("separation", InventoryScreenFit.ROW_SEPARATION)
	margin.add_child(column)
	column.add_child(_build_header())
	column.add_child(_build_body())

	held_preview = InventoryHeldPreview.new()
	held_preview.name = "HeldPreview"
	add_child(held_preview)


func _build_header() -> Control:
	var view: InventoryHeaderView = InventoryHeaderView.new()
	view.build(
		InventoryItemVisuals.copy(KEY_TITLE, SOURCE_TITLE),
		InventoryItemVisuals.copy(KEY_HINT, SOURCE_HINT),
		InventoryItemVisuals.copy(KEY_CLOSE, SOURCE_CLOSE)
	)
	title_label = view.title_label
	cells_label = view.cells_label
	hint_label = view.hint_label
	close_button = view.close_button
	close_button.pressed.connect(_on_close_pressed)
	return view.header


func _build_body() -> Control:
	var view: InventoryBodyView = InventoryBodyView.new()
	_body = view.build(SCRIM_COLOR)
	_main = view.main
	_bag_column = view.bag_column
	_bag_band = view.bag_band
	_scrim = view.scrim
	_scrim.gui_input.connect(_on_scrim_input)
	rotate_button = view.rotate_button
	canvas = view.canvas
	stash_view = view.stash_view
	inspector = view.inspector
	sidebar = view.sidebar
	rotate_button.pressed.connect(rotate_held)
	canvas.cell_pressed.connect(_on_cell_pressed)
	canvas.cell_hovered.connect(_on_cell_hovered)
	canvas.item_pressed.connect(_on_item_pressed)
	canvas.item_alt_pressed.connect(_on_item_alt_pressed)
	canvas.item_hovered.connect(_on_instance_hovered)
	canvas.rotate_requested.connect(rotate_held)
	stash_view.instance_pressed.connect(_on_stash_instance_pressed)
	stash_view.instance_hovered.connect(_on_instance_hovered)
	stash_view.drop_pressed.connect(_on_stash_drop_pressed)
	inspector.socket_pressed.connect(_on_socket_pressed)
	inspector.unlock_requested.connect(unlock_inspected)
	inspector.lock_requested.connect(_lock_inspected)
	sidebar.bench_view.craft_requested.connect(_on_craft_pressed)
	sidebar.bench_view.item_hovered.connect(_on_item_hovered)
	sidebar.section_changed.connect(_on_sidebar_section_changed)
	_main.minimum_size_changed.connect(_sync_body_min_size)
	canvas.tooltip_guard = _tooltip_is_redundant
	stash_view.tooltip_guard = _tooltip_is_redundant
	sidebar.bench_view.tooltip_guard = _tooltip_is_redundant
	return _body


func _fit_to_viewport() -> void:
	if _panel == null:
		return
	var screen: Vector2 = get_viewport_rect().size
	if screen.x <= 0.0 or screen.y <= 0.0:
		return
	_apply_screen_fit(InventoryScreenFit.panel_size(screen))


func _apply_screen_fit(panel_size: Vector2) -> void:
	_panel.custom_minimum_size = panel_size
	var bag: Vector2i = Vector2i(
		state.inventory.width if state != null else GridInventory.DEFAULT_WIDTH,
		state.inventory.height if state != null else GridInventory.DEFAULT_HEIGHT
	)
	var band: Vector2 = _bag_band.get_combined_minimum_size() if _bag_band != null else Vector2.ZERO
	var inset: float = float(InventoryScreenFit.PADDING + InventoryScreenFit.BORDER_WIDTH) * 2.0
	var layout: InventoryScreenFit.Fit = InventoryScreenFit.fit(
		panel_size, bag, band, inset,
		float(InventoryScreenFit.ROW_SEPARATION),
		float(InventoryScreenFit.COLUMN_SEPARATION),
		InventoryScreenFit.GRID_PAD
	)
	if stash_view != null:
		stash_view.custom_minimum_size = Vector2(0.0, layout.stash_height)
	if canvas != null:
		canvas.set_cell_size(layout.cell_size)
	if _bag_column != null:
		_bag_column.custom_minimum_size = Vector2(layout.bag_width, 0.0)
	_sync_body_min_size()


func _sync_body_min_size() -> void:
	if _body == null or _main == null:
		return
	_body.custom_minimum_size = InventoryScreenFit.body_minimum_size(
		_main.get_combined_minimum_size(), float(InventoryScreenFit.COLUMN_SEPARATION)
	)


func _refresh_stash() -> void:
	if stash_view == null or state == null:
		return
	stash_view.setup(state)


func _set_tooltip_suppressed(suppressed: bool) -> void:
	if tooltip_overlay != null and is_instance_valid(tooltip_overlay):
		tooltip_overlay.set_suppressed(suppressed)


func _refresh_inspector() -> void:
	if inspector == null or state == null:
		return
	inspector.state = state
	inspector.refresh()


func _refresh_cells() -> void:
	if cells_label == null or state == null:
		return
	var used: int = 0
	for instance: PlacedItem in state.inventory.placed:
		used += instance.offsets().size()
	cells_label.text = InventoryItemVisuals.copy(KEY_CELLS, SOURCE_CELLS) % [
		used, state.inventory.width * state.inventory.height
	]


func _refresh_hint() -> void:
	if hint_label == null or state == null:
		return
	if rotate_button != null:
		rotate_button.disabled = _held_instance_id <= 0
	if _held_instance_id <= 0:
		_set_hint(InventoryItemVisuals.copy(KEY_HINT, SOURCE_HINT))
		return
	var instance: PlacedItem = state.inventory.find(_held_instance_id)
	var item_id: String = instance.item_id if instance != null else ""
	_set_hint(InventoryItemVisuals.copy(KEY_HOLDING, SOURCE_HOLDING) % \
		InventoryItemVisuals.item_name(state.item_definitions(), item_id))


func _set_hint(text: String) -> void:
	hint_label.text = text
	hint_label.tooltip_text = text


func _sync_scrim() -> void:
	if _scrim == null:
		return
	_scrim.visible = sidebar != null and sidebar.is_drawer_open()


func _set_inspected(item_id: String, instance_id: int = 0) -> void:
	if _locked_instance_id > 0 and instance_id != _locked_instance_id:
		return
	if _inspected_item_id == item_id and _inspected_instance_id == instance_id:
		return
	_inspected_item_id = item_id
	_inspected_instance_id = instance_id
	if inspector == null:
		_refresh_inspector()
		return
	inspector.state = state
	inspector.inspect(item_id, instance_id)


func _tooltip_is_redundant(item_id: String, instance_id: int) -> bool:
	return item_id == _inspected_item_id and instance_id == _inspected_instance_id


func _stone_focus() -> int:
	if _locked_instance_id > 0:
		return _locked_instance_id
	return InventorySockets.hold_focus(state, _inspected_instance_id, _last_slotted_instance_id)


func _lock_inspected(instance_id: int) -> void:
	if state == null:
		return
	var instance: PlacedItem = state.inventory.find(instance_id)
	if instance == null:
		return
	if not InventorySockets.is_socket_target(state, instance_id):
		return
	if _held_instance_id == instance_id:
		_let_go()
	if _locked_instance_id == instance_id:
		unlock_inspected()
		return
	_locked_instance_id = instance_id
	_last_slotted_instance_id = instance_id
	_set_inspected(instance.item_id, instance_id)
	inspector.set_locked(true)
	canvas.locked_instance_id = instance_id
	canvas.rebuild()
	_refresh_hint()


## Releases the locked item, so the item viewer follows the pointer again.
func unlock_inspected() -> void:
	if _locked_instance_id <= 0:
		return
	_locked_instance_id = 0
	if inspector != null:
		inspector.set_locked(false)
	if canvas != null:
		canvas.locked_instance_id = 0
		canvas.rebuild()
	_refresh_hint()


func _track_lock_gesture(event: InputEvent) -> bool:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or not click.pressed or not click.double_click:
		return false
	if click.button_index != MOUSE_BUTTON_LEFT or _held_instance_id <= 0:
		return false
	if click.position.distance_to(_drag_origin) > DRAG_THRESHOLD:
		return false
	if not InventorySockets.is_socket_target(state, _held_instance_id):
		return false
	_lock_inspected(_held_instance_id)
	return true


func _hold(instance_id: int) -> void:
	if state == null:
		return
	var instance: PlacedItem = state.inventory.find(instance_id)
	if instance == null:
		return
	_held_instance_id = instance_id
	_held_rotation = instance.rotation
	_held_from_stash = state.inventory.stash.has(instance)
	canvas.preview_ignore_id = instance_id
	stash_view.set_lifted(instance_id if _held_from_stash else 0)
	var held_definition: ItemDefinition = state.item_definition(instance.item_id)
	if held_definition != null and held_definition.is_stone():
		var focus: int = _stone_focus()
		_last_slotted_instance_id = focus
		var host: PlacedItem = state.inventory.find(focus)
		if host != null:
			_set_inspected(host.item_id, focus)
	else:
		_set_inspected(instance.item_id, instance_id)
	canvas.rebuild()
	if not _pointer_valid:
		_pointer = get_viewport().get_mouse_position()
		_pointer_valid = true
	_dragging = false
	_drag_origin = _pointer
	if held_preview != null:
		held_preview.show_item(
			canvas, state.item_definition(instance.item_id), _held_rotation, _to_local_point(_pointer)
		)
	_preview_at_pointer()
	_sync_stash_drop()
	_set_tooltip_suppressed(true)
	_refresh_hint()


func _let_go() -> void:
	_release_hand()
	if held_preview != null:
		held_preview.clear()


func _release_hand(keep_slot: bool = false) -> void:
	_held_instance_id = 0
	_held_rotation = 0
	_held_from_stash = false
	_hover_cell = Vector2i(-1, -1)
	_dragging = false
	_set_tooltip_suppressed(false)
	if canvas != null:
		canvas.preview_ignore_id = -1
		canvas.clear_preview()
	if stash_view != null:
		stash_view.set_drop_preview("", false)
		if not keep_slot:
			stash_view.set_lifted(0, true)
	_refresh_hint()


func _track_pointer(event: InputEvent) -> bool:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		_move_pointer(motion.position, (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0)
		return true
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null:
		return false
	_move_pointer(click.position)
	if click.pressed and click.button_index == MOUSE_BUTTON_RIGHT and _held_instance_id > 0:
		rotate_held()
		get_viewport().set_input_as_handled()
		return true
	if click.button_index == MOUSE_BUTTON_LEFT and not click.pressed and _dragging:
		_dragging = false
		_drop_at_pointer()
	return false


# DRAG: only a held button turns travel into a drag, so click-to-place never arms a drop.
func _move_pointer(pointer_position: Vector2, button_held: bool = false) -> void:
	_pointer = pointer_position
	_pointer_valid = true
	if _held_instance_id <= 0:
		return
	if not _dragging and button_held and _pointer.distance_to(_drag_origin) > DRAG_THRESHOLD:
		_dragging = true
	_preview_at_pointer()
	_sync_stash_drop()


func _preview_at_pointer() -> void:
	if canvas == null or state == null or _held_instance_id <= 0:
		return
	var instance: PlacedItem = state.inventory.find(_held_instance_id)
	if instance == null:
		return
	_hover_cell = _cell_under_pointer()
	canvas.preview_force_valid = InventorySockets.can_fill_slot(state, _held_instance_id, _instance_under_pointer())
	canvas.set_preview(instance.item_id, _held_rotation, _hover_cell)
	_sync_held_preview()


func _cell_under_pointer() -> Vector2i:
	if canvas == null or state == null or not _pointer_over(canvas):
		return Vector2i(-1, -1)
	var local: Vector2 = canvas.get_global_transform_with_canvas().affine_inverse() * _pointer
	var step: float = canvas.cell_size + InventoryGridCanvas.CELL_GAP
	var cell: Vector2i = Vector2i(int(floorf(local.x / step)), int(floorf(local.y / step)))
	if not state.inventory.is_inside(cell):
		return Vector2i(-1, -1)
	var within: Vector2 = local - Vector2(float(cell.x) * step, float(cell.y) * step)
	if within.x > canvas.cell_size or within.y > canvas.cell_size:
		return Vector2i(-1, -1)
	return cell


func _instance_under_pointer() -> int:
	if state == null or canvas == null or not _pointer_over(canvas):
		return 0
	var cell: Vector2i = _cell_under_pointer()
	if cell.x < 0:
		return 0
	var instance: PlacedItem = state.inventory.item_at(cell)
	if instance == null or instance.instance_id == _held_instance_id:
		return 0
	return instance.instance_id


func _drop_at_pointer() -> void:
	if _socket_at_drop():
		return
	if _pointer_over_stash_drop():
		_stash_held()
		return
	var cell: Vector2i = _cell_under_pointer()
	if cell.x >= 0:
		_on_cell_pressed(cell)


func _socket_at_drop() -> bool:
	if sidebar != null and sidebar.is_drawer_open():
		return false
	var slot: int = inspector.socket_at(_pointer) if inspector != null else -1
	var host: int = _inspected_instance_id
	if slot < 0:
		host = stash_view.instance_at(_pointer) if stash_view != null else 0
	if slot < 0 and host <= 0:
		host = _instance_under_pointer()
	if host <= 0:
		return false
	return _socket_held_into(host, slot)


func _sync_held_preview() -> void:
	if held_preview == null or _held_instance_id <= 0:
		return
	held_preview.set_chip_mode(_held_from_stash and _pointer_over_stash_drop())
	if canvas != null:
		held_preview.set_placement_valid(canvas.preview_fits())
	var cell: Control = null
	if canvas != null and _hover_cell.x >= 0 and _hover_cell.y >= 0:
		cell = canvas.cell_control(_hover_cell)
	if cell == null:
		held_preview.move_to(_to_local_point(_pointer))
		return
	held_preview.snap_to(_to_local_point(cell.get_global_rect().position))


# DROP: the pile switches on release; a switch in flight takes the aimed chip from the pointer.
func _sync_stash_drop() -> void:
	if stash_view == null or state == null:
		return
	var instance: PlacedItem = state.inventory.find(_held_instance_id)
	var item_id: String = instance.item_id if instance != null else ""
	var over: bool = _pointer_over_stash_drop()
	var host: int = stash_view.instance_at(_pointer) if over else 0
	if InventorySockets.can_fill_slot(state, _held_instance_id, host):
		stash_view.set_drop_preview("", false)
		return
	var lands: bool = _held_instance_id > 0 and not _held_from_stash and over
	stash_view.set_drop_preview(item_id, lands)


func _pointer_over(control: Control) -> bool:
	if control == null or not control.is_visible_in_tree():
		return false
	if sidebar != null and sidebar.is_drawer_open():
		return false
	return control.get_global_rect().has_point(_pointer)


# PILE: the header strip switches the tray's pile, so a drag that ends on it is not a drop.
func _pointer_over_stash_drop() -> bool:
	if not _pointer_over(stash_view):
		return false
	return not stash_view.header_rect().has_point(_pointer)


func _to_local_point(canvas_point: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * canvas_point


func _apply_change() -> void:
	refresh()
	inventory_changed.emit()


func _socket_held_into(host_id: int, slot: int = -1) -> bool:
	if state == null or _held_instance_id <= 0 or host_id == _held_instance_id:
		return false
	var displaced: PlacedItem = InventorySockets.displaced_by_socket(state, host_id, slot)
	if not InventorySockets.socket(state, host_id, _held_instance_id, slot):
		return false
	if displaced != null and displaced.instance_id != _held_instance_id:
		_reveal_in_stash(displaced.item_id)
	_let_go()
	_apply_change()
	return true


func _stash_held() -> void:
	if state == null or _held_instance_id <= 0:
		return
	var instance: PlacedItem = state.inventory.find(_held_instance_id)
	if instance != null and state.inventory.stash.has(instance):
		_return_held_to_stash()
		return
	if not state.stash_inventory_item(_held_instance_id):
		return
	_reveal_in_stash(instance.item_id)
	_let_go()
	_apply_change()


# PILE: a hidden chip is switched into view and faded back in; a flight would aim at an unlaid rect.
func _return_held_to_stash() -> void:
	var instance_id: int = _held_instance_id
	var instance: PlacedItem = state.inventory.find(instance_id)
	var chip: Control = stash_view.chip(instance_id) if stash_view != null else null
	if chip == null:
		if instance != null:
			_reveal_in_stash(instance.item_id)
		_let_go()
		return
	if held_preview == null:
		_let_go()
		return
	var target: Vector2 = _to_local_point(chip.get_global_rect().position)
	_release_hand(true)
	held_preview.return_to(target, AccessibilityProfile.motion_duration(RETURN_TIME), _fill_stash_slot)


func _fill_stash_slot() -> void:
	if stash_view != null:
		stash_view.set_lifted(0)


func _reveal_in_stash(item_id: String) -> void:
	if stash_view != null:
		stash_view.show_tab_for(item_id)


func _announce_craft(crafted: PlacedItem) -> void:
	if hint_label == null or state == null:
		return
	var where: String = InventoryItemVisuals.copy(KEY_CRAFTED_STASHED, SOURCE_CRAFTED_STASHED)
	if crafted.is_placed():
		where = InventoryItemVisuals.copy(KEY_CRAFTED_PLACED, SOURCE_CRAFTED_PLACED)
	hint_label.text = InventoryItemVisuals.copy(KEY_CRAFTED, SOURCE_CRAFTED) % [
		InventoryItemVisuals.item_name(state.item_definitions(), crafted.item_id), where
	]
	hint_label.tooltip_text = hint_label.text
#endregion


#region Signal Handlers
func _on_sidebar_section_changed(_section: int) -> void:
	if sidebar != null and sidebar.is_drawer_open() and _held_instance_id > 0:
		_let_go()
	_sync_scrim()


func _on_close_pressed() -> void:
	close_popup()


func _on_scrim_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if sidebar != null:
		sidebar.close_drawer()
	_scrim.accept_event()


func _on_backdrop_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	close_popup()


func _on_cell_pressed(cell: Vector2i) -> void:
	if state == null or _held_instance_id <= 0:
		return
	if not state.move_inventory_item(_held_instance_id, cell, _held_rotation):
		return
	_let_go()
	_apply_change()


func _on_cell_hovered(cell: Vector2i) -> void:
	_hover_cell = cell
	_preview_at_pointer()


func _on_item_pressed(instance_id: int) -> void:
	if _held_instance_id == instance_id:
		_let_go()
		return
	if _held_instance_id > 0 and _socket_held_into(instance_id):
		return
	_hold(instance_id)


func _on_item_alt_pressed(instance_id: int) -> void:
	if state == null or _held_instance_id > 0:
		return
	var instance: PlacedItem = state.inventory.find(instance_id)
	if instance == null or not state.stash_inventory_item(instance_id):
		return
	_reveal_in_stash(instance.item_id)
	_apply_change()


func _on_stash_drop_pressed() -> void:
	_stash_held()


func _on_stash_instance_pressed(instance_id: int) -> void:
	if _held_instance_id > 0 and _socket_held_into(instance_id):
		return
	_hold(instance_id)


func _on_instance_hovered(instance_id: int) -> void:
	if state == null or _locked_instance_id > 0:
		return
	if InventorySockets.keeps_focus(state, _held_instance_id, _inspected_instance_id, instance_id):
		return
	var instance: PlacedItem = state.inventory.find(instance_id)
	if instance == null:
		return
	if InventorySockets.is_socket_target(state, instance_id):
		_last_slotted_instance_id = instance_id
	_set_inspected(instance.item_id, instance_id)


func _on_item_hovered(item_id: String) -> void:
	if _locked_instance_id > 0:
		return
	if InventorySockets.keeps_focus(state, _held_instance_id, _inspected_instance_id, 0):
		return
	_set_inspected(item_id, 0)


func _on_socket_pressed(slot: int) -> void:
	if state == null or _inspected_instance_id <= 0:
		return
	if _held_instance_id > 0:
		_socket_held_into(_inspected_instance_id, slot)
		return
	var removed: PlacedItem = InventorySockets.unsocket(state, _inspected_instance_id, slot)
	if removed == null:
		return
	_reveal_in_stash(removed.item_id)
	_apply_change()


func _on_craft_pressed(recipe_id: String) -> void:
	if state == null:
		return
	var crafted: PlacedItem = state.craft_inventory_item(recipe_id)
	if crafted == null:
		return
	_let_go()
	if not crafted.is_placed():
		_reveal_in_stash(crafted.item_id)
	_apply_change()
	_announce_craft(crafted)
	_set_inspected(crafted.item_id, crafted.instance_id)
#endregion
