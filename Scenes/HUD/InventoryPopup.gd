class_name InventoryPopup
extends Control
## The shared inventory window: the grid the squad is packing, the stash of items that do not fit
## yet, the inspector that explains whichever item the pointer is on, and the crafting bench.
##
## The layout follows the decision. The bag is the window's subject, so it takes the left half at
## the largest cell size that fits, with nothing but its own rotate control under it. Everything
## else is a column on the right: the inspector (what the item under the pointer is worth), the
## stash (what is being wasted until it fits), the bench (what the parts on hand already pay for)
## and the squad bonus those placed items add.
##
## The bench and the bonus are `Scenes/HUD/FoldSection.gd` folds, closed until asked for: neither is
## what a player came here for most of the time, and an always-open recipe list is what left the
## window two-thirds empty. The stash is never folded - it is a drop target, and a target that has to
## be opened first is a target a dragged piece cannot find.
##
## A piece in hand is answered from the pointer, never from the control under it. Over a cell it is
## drawn on the very cell the drop would land on, so the piece and the green/red ghost are one
## rectangle; anywhere else it hangs on the pointer, its first cell centred on the cursor. A stashed
## item is lifted as the chip it sits in and turns into the grid piece the moment it leaves the
## tray; let go over the tray, it travels back to that chip instead of staying in the hand. The
## release that lands it is read in `_input()`: Godot delivers a release to whichever control took
## the press, so a piece lifted off the grid would otherwise be handed straight back to the cell it
## came from and the tray would never hear about the drop. A press becomes a drag only once the
## pointer has travelled, or the click that lifts a chip would put it back down on the tray it came
## from.
##
## Built in code like the pile viewer and the options window, so no `.tscn` is hand-edited for it.
## It calls down into `GameState` for every change (`move_inventory_item`, `stash_inventory_item`,
## `craft_inventory_item`) and emits `inventory_changed` so its owner can re-read the battle; it
## never touches the board itself. The bench is `Scenes/HUD/InventoryBenchView.gd`, the tray is
## `Scenes/HUD/InventoryStashView.gd`, and the small item factories the three of them draw with are
## `Scenes/HUD/InventoryItemVisuals.gd`.

#region Signals
## The window closed itself (its close button, a click on the backdrop or Escape).
signal closed()
## The bag changed, so the owner can re-read the run (the modifiers are already in sync).
signal inventory_changed()
#endregion

#region Constants
const PANEL_WIDTH: float = 1180.0
## The window takes the room a 720-high screen gives it: the item panel and the bench both grew, and
## the bench's list is the one thing that has to show a recipe card without being scrolled first.
const PANEL_HEIGHT: float = 688.0
## Screen space the panel keeps clear on every edge when the screen is smaller than it is.
const VIEWPORT_MARGIN: float = 16.0
const PADDING: int = 14
const ROW_SEPARATION: int = 8
const COLUMN_SEPARATION: int = 16
const CORNER_RADIUS: int = 0
const BORDER_WIDTH: int = 2
const BACKDROP_COLOR: Color = Color(0.0, 0.0, 0.0, 0.55)
const TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR
const SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR
const READOUT_COLOR: Color = DebugMenuPopup.READOUT_COLOR

const TITLE_FONT_SIZE: int = 14
const HINT_FONT_SIZE: int = 12
const ROW_FONT_SIZE: int = 11
const SMALL_FONT_SIZE: int = 10
const CLOSE_BUTTON_SIZE: Vector2 = Vector2(28.0, 24.0)
const FADE_TIME: float = 0.12
## How wide the bag column is; the inspector, the stash and the folds take the rest.
const BAG_COLUMN_WIDTH: float = 540.0
## The well the grid sits in is padded less than a text panel: the cells carry their own gap, and
## every pixel here is a pixel the squares cannot use.
const GRID_PAD: int = 8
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
const KEY_IDLE: String = "ui.inventory.idle"
const SOURCE_IDLE: String = "Click an item to pick it up, or craft one below."
const KEY_HOLDING: String = "ui.inventory.holding"
const SOURCE_HOLDING: String = "Holding %s - click a cell to place it, right click or R to rotate, Escape to let go."
const KEY_BAG: String = "ui.inventory.section.bag"
const SOURCE_BAG: String = "ACTIVE INVENTORY"
const KEY_ROTATE: String = "ui.inventory.rotate"
const SOURCE_ROTATE: String = "Rotate"
const KEY_ROTATE_HINT: String = "ui.inventory.rotate.hint"
const SOURCE_ROTATE_HINT: String = "Turn the item in hand a quarter clockwise (R, or a right click on a cell)."
const KEY_STASH: String = "ui.inventory.stash"
const SOURCE_STASH: String = "STASH (%d)"
const KEY_STASH_HINT: String = "ui.inventory.stash.hint"
const SOURCE_STASH_HINT: String = "Click an item to pick it up"
const KEY_INSPECT: String = "ui.inventory.section.inspect"
const SOURCE_INSPECT: String = "ITEM"
const KEY_CRAFTED: String = "ui.inventory.crafted"
const SOURCE_CRAFTED: String = "%s built - %s"
const KEY_CRAFTED_PLACED: String = "ui.inventory.crafted.placed"
const SOURCE_CRAFTED_PLACED: String = "placed in the bag"
const KEY_CRAFTED_STASHED: String = "ui.inventory.crafted.stashed"
const SOURCE_CRAFTED_STASHED: String = "no room yet, so it is in the stash"
const KEY_BONUS: String = "ui.inventory.section.bonus"
const SOURCE_BONUS: String = "SQUAD BONUS"
const KEY_SUMMARY: String = "ui.inventory.summary"
const SOURCE_SUMMARY: String = "Placed items: %s"
const KEY_SUMMARY_EMPTY: String = "ui.inventory.summary.empty"
const SOURCE_SUMMARY_EMPTY: String = "Placed items: none - place one to share its bonus."
const KEY_SUMMARY_ENEMIES: String = "ui.inventory.summary.enemies"
const SOURCE_SUMMARY_ENEMIES: String = "Enemy side: %s"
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
var summary_label: Label
var cells_label: Label
var close_button: Button
var rotate_button: Button
var canvas: InventoryGridCanvas
## The tray the stashed items sit in. A press on it parks the item in hand; a piece dragged onto it
## lands there, which is why it is a view of its own rather than a row of chips.
var stash_view: InventoryStashView
## The panel that explains the item under the pointer, including its stone sockets.
var inspector: InventoryInspector
## The bench, folded away until a player asks for it: most visits do not craft.
var craft_fold: FoldSection
## The squad bonus those placed items add, folded the same way.
var bonus_fold: FoldSection
## The piece the player is carrying, drawn under the pointer so a player can still read what they
## hold while the pointer travels to the cells or the sockets it is aiming at.
var held_preview: InventoryHeldPreview
#endregion

#region Private Variables
var _backdrop: ColorRect
var _panel: PanelContainer
var _stash_title: Label
var _bench: InventoryBenchView
var _held_instance_id: int = 0
var _held_rotation: int = 0
var _hover_cell: Vector2i = Vector2i(-1, -1)
var _inspected_item_id: String = ""
var _inspected_instance_id: int = 0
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
	# `_input` is not enabled by defining it: Escape has to be asked for, or the press falls
	# through to the board behind the window.
	set_process_input(true)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var viewport: Viewport = get_viewport()
	if viewport != null and not viewport.size_changed.is_connected(_fit_to_viewport):
		viewport.size_changed.connect(_fit_to_viewport)
	_fit_to_viewport()


# Escape closes the window and R turns the item in hand, both before the board sees them - the
# window is modal, so a press it spends must not also reach a drag or a hotkey behind it.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	if _track_pointer(event):
		return
	var key_event: InputEventKey = event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return
	if key_event.keycode == KEY_ESCAPE:
		if _held_instance_id > 0:
			_let_go()
		else:
			close_popup()
		accept_event()
		return
	if key_event.keycode == KEY_R:
		if _held_instance_id > 0:
			rotate_held()
		accept_event()
#endregion


#region Public Methods
## Shows the window for `run` and redraws it from the bag as it stands.
func open_with(run: GameState) -> void:
	state = run
	_let_go()
	visible = true
	canvas.setup(state.inventory, state.item_definitions())
	_bench.setup(state)
	refresh()
	modulate = Color(1.0, 1.0, 1.0, 0.0)
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, AccessibilityProfile.motion_duration(FADE_TIME))


## Redraws the grid, the stash, the bench, the inspector and the summary from the run's bag.
func refresh() -> void:
	if state == null:
		return
	canvas.setup(state.inventory, state.item_definitions())
	_bench.setup(state)
	if craft_fold != null:
		craft_fold.set_title(_bench.title_text())
	_refresh_stash()
	_refresh_inspector()
	_refresh_summary()
	_refresh_hint()


## Closes the window. The owner re-reads nothing: nothing about the board changed.
func close_popup() -> void:
	if not visible:
		return
	_let_go()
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
	return _bench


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
	_panel.add_theme_stylebox_override("panel", _panel_box())
	center.add_child(_panel)

	var margin: MarginContainer = MarginContainer.new()
	margin.name = "Margin"
	margin.add_theme_constant_override("margin_left", PADDING)
	margin.add_theme_constant_override("margin_right", PADDING)
	margin.add_theme_constant_override("margin_top", PADDING)
	margin.add_theme_constant_override("margin_bottom", PADDING)
	_panel.add_child(margin)

	var column: VBoxContainer = VBoxContainer.new()
	column.name = "Column"
	column.add_theme_constant_override("separation", ROW_SEPARATION)
	margin.add_child(column)
	column.add_child(_build_header())
	column.add_child(_build_body())

	held_preview = InventoryHeldPreview.new()
	held_preview.name = "HeldPreview"
	add_child(held_preview)


func _build_header() -> Control:
	var header: HBoxContainer = HBoxContainer.new()
	header.name = "Header"
	header.add_theme_constant_override("separation", ROW_SEPARATION)

	var titles: VBoxContainer = VBoxContainer.new()
	titles.name = "Titles"
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 2)
	titles.add_child(_build_title_row())
	hint_label = InventoryItemVisuals.wrapped_label(
		InventoryItemVisuals.copy(KEY_HINT, SOURCE_HINT), HINT_FONT_SIZE, SECTION_COLOR, "Hint"
	)
	titles.add_child(hint_label)
	header.add_child(titles)

	close_button = Button.new()
	close_button.name = "CloseButton"
	close_button.text = "X"
	close_button.tooltip_text = InventoryItemVisuals.copy(KEY_CLOSE, SOURCE_CLOSE)
	close_button.custom_minimum_size = CLOSE_BUTTON_SIZE
	close_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close_button.pressed.connect(_on_close_pressed)
	header.add_child(close_button)
	return header


# The title and the one number that says how full the bag is, on one line: the count is the
# readout a packing decision starts from, so it belongs beside the name rather than under the grid.
func _build_title_row() -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "TitleRow"
	row.add_theme_constant_override("separation", ROW_SEPARATION)
	title_label = InventoryItemVisuals.label(
		InventoryItemVisuals.copy(KEY_TITLE, SOURCE_TITLE), TITLE_FONT_SIZE, TITLE_COLOR
	)
	row.add_child(title_label)
	cells_label = InventoryItemVisuals.label("", SMALL_FONT_SIZE, SECTION_COLOR)
	cells_label.name = "Cells"
	cells_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(cells_label)
	return row


func _build_body() -> Control:
	var body: HBoxContainer = HBoxContainer.new()
	body.name = "Body"
	body.add_theme_constant_override("separation", COLUMN_SEPARATION)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_build_bag_column())
	body.add_child(_build_detail_column())
	return body


func _build_bag_column() -> Control:
	var column: VBoxContainer = VBoxContainer.new()
	column.name = "BagColumn"
	column.custom_minimum_size = Vector2(BAG_COLUMN_WIDTH, 0.0)
	column.add_theme_constant_override("separation", ROW_SEPARATION)
	HudOptionsChrome.add_section(column, InventoryItemVisuals.copy(KEY_BAG, SOURCE_BAG))
	column.add_child(_build_grid_well())
	column.add_child(_build_grid_tools())
	return column


func _build_grid_well() -> Control:
	var well: PanelContainer = PanelContainer.new()
	well.name = "GridWell"
	well.add_theme_stylebox_override("panel", InventoryChrome.well_box(GRID_PAD, CORNER_RADIUS, 1))
	well.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var centre: CenterContainer = CenterContainer.new()
	centre.name = "GridCentre"
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	well.add_child(centre)

	canvas = InventoryGridCanvas.new()
	canvas.name = "Grid"
	canvas.cell_pressed.connect(_on_cell_pressed)
	canvas.cell_hovered.connect(_on_cell_hovered)
	canvas.item_pressed.connect(_on_item_pressed)
	canvas.item_alt_pressed.connect(_on_item_alt_pressed)
	canvas.item_hovered.connect(_on_instance_hovered)
	canvas.rotate_requested.connect(rotate_held)
	centre.add_child(canvas)
	return well


# The rotate control lives beside the grid rather than in the header: it acts on the item in hand,
# so it is dead exactly when nothing is lifted, and a press must be able to reach it without the
# pointer travelling away from the cells it is aiming at.
func _build_grid_tools() -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "GridTools"
	row.add_theme_constant_override("separation", ROW_SEPARATION)
	rotate_button = Button.new()
	rotate_button.name = "RotateButton"
	rotate_button.text = InventoryItemVisuals.copy(KEY_ROTATE, SOURCE_ROTATE)
	rotate_button.tooltip_text = InventoryItemVisuals.copy(KEY_ROTATE_HINT, SOURCE_ROTATE_HINT)
	rotate_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	# The row is a box: a FILL child would stretch the button across half the column.
	rotate_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rotate_button.pressed.connect(rotate_held)
	row.add_child(rotate_button)
	var spacer: Control = Control.new()
	spacer.name = "Spacer"
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)
	var hint: Label = InventoryItemVisuals.label(
		InventoryItemVisuals.copy(KEY_STASH_HINT, SOURCE_STASH_HINT), SMALL_FONT_SIZE, SECTION_COLOR
	)
	hint.name = "StashHint"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(hint)
	return row


func _build_stash_area() -> Control:
	stash_view = InventoryStashView.new()
	stash_view.instance_pressed.connect(_on_stash_instance_pressed)
	stash_view.instance_hovered.connect(_on_instance_hovered)
	stash_view.drop_pressed.connect(_on_stash_drop_pressed)
	stash_view.drop_released.connect(_on_stash_drop_released)
	return stash_view


func _build_detail_column() -> Control:
	var column: VBoxContainer = VBoxContainer.new()
	column.name = "DetailColumn"
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", ROW_SEPARATION)
	HudOptionsChrome.add_section(column, InventoryItemVisuals.copy(KEY_INSPECT, SOURCE_INSPECT))
	inspector = InventoryInspector.new()
	inspector.name = "Inspector"
	inspector.socket_pressed.connect(_on_socket_pressed)
	column.add_child(inspector)
	_stash_title = HudOptionsChrome.add_section(
		column, InventoryItemVisuals.copy(KEY_STASH, SOURCE_STASH) % 0
	)
	_stash_title.name = "StashTitle"
	column.add_child(_build_stash_area())
	column.add_child(_build_craft_fold())
	column.add_child(_build_bonus_fold())
	return column


func _build_craft_fold() -> Control:
	_bench = InventoryBenchView.new()
	_bench.name = "Bench"
	_bench.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bench.craft_requested.connect(_on_craft_pressed)
	_bench.item_hovered.connect(_on_item_hovered)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = "CraftScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(_bench)
	craft_fold = FoldSection.new()
	craft_fold.name = "CraftFold"
	craft_fold.setup(_bench.title_text(), false)
	craft_fold.header.name = "CraftHeader"
	craft_fold.toggled.connect(_on_craft_fold_toggled)
	craft_fold.body.add_child(scroll)
	return craft_fold


func _build_bonus_fold() -> Control:
	bonus_fold = FoldSection.new()
	bonus_fold.name = "BonusFold"
	bonus_fold.setup(InventoryItemVisuals.copy(KEY_BONUS, SOURCE_BONUS), true)
	bonus_fold.header.name = "BonusHeader"
	summary_label = InventoryItemVisuals.wrapped_label("", ROW_FONT_SIZE, READOUT_COLOR, "Summary")
	bonus_fold.body.add_child(summary_label)
	return bonus_fold


func _panel_box() -> StyleBoxFlat:
	return InventoryChrome.panel_box(CORNER_RADIUS, BORDER_WIDTH)


func _fit_to_viewport() -> void:
	if _panel == null:
		return
	var screen: Vector2 = get_viewport_rect().size
	if screen.x <= 0.0 or screen.y <= 0.0:
		return
	var room: Vector2 = screen - Vector2(VIEWPORT_MARGIN, VIEWPORT_MARGIN) * 2.0
	_panel.custom_minimum_size = Vector2(
		minf(PANEL_WIDTH, room.x),
		minf(PANEL_HEIGHT, room.y)
	)


func _refresh_stash() -> void:
	if stash_view == null or state == null:
		return
	stash_view.setup(state)
	_stash_title.text = InventoryItemVisuals.copy(KEY_STASH, SOURCE_STASH) % stash_view.count()


# The inspector is its own panel (`Scenes/HUD/InventoryInspector.gd`); this window only tracks the id.
func _refresh_inspector() -> void:
	if inspector == null or state == null:
		return
	inspector.state = state
	inspector.refresh()


func _refresh_summary() -> void:
	if summary_label == null or state == null:
		return
	var definitions: Dictionary = state.item_definitions()
	var placed: PackedStringArray = InventoryItemVisuals.stat_parts(
		state.inventory.totals_for_scope(definitions, ItemDefinition.SCOPE_ALLIES)
	)
	var lines: PackedStringArray = PackedStringArray()
	if placed.is_empty():
		lines.append(InventoryItemVisuals.copy(KEY_SUMMARY_EMPTY, SOURCE_SUMMARY_EMPTY))
	else:
		lines.append(InventoryItemVisuals.copy(KEY_SUMMARY, SOURCE_SUMMARY) % ", ".join(placed))
	var enemies: PackedStringArray = InventoryItemVisuals.stat_parts(
		state.inventory.totals_for_scope(definitions, ItemDefinition.SCOPE_ENEMIES)
	)
	if not enemies.is_empty():
		lines.append(InventoryItemVisuals.copy(
			KEY_SUMMARY_ENEMIES, SOURCE_SUMMARY_ENEMIES
		) % ", ".join(enemies))
	summary_label.text = "\n".join(lines)
	_refresh_cells()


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
		hint_label.text = InventoryItemVisuals.copy(KEY_IDLE, SOURCE_IDLE)
		return
	var instance: PlacedItem = state.inventory.find(_held_instance_id)
	var item_id: String = instance.item_id if instance != null else ""
	hint_label.text = InventoryItemVisuals.copy(KEY_HOLDING, SOURCE_HOLDING) % \
		InventoryItemVisuals.item_name(state.item_definitions(), item_id)


func _set_inspected(item_id: String, instance_id: int = 0) -> void:
	if _inspected_item_id == item_id and _inspected_instance_id == instance_id:
		return
	_inspected_item_id = item_id
	_inspected_instance_id = instance_id
	if inspector == null:
		_refresh_inspector()
		return
	inspector.state = state
	inspector.inspect(item_id, instance_id)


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
	# A held stone leaves the inspector where it is - the item under it is what the socket click acts
	# on, and the stone itself is on the pointer, readable in the carried piece.
	var held_definition: ItemDefinition = state.item_definition(instance.item_id)
	if held_definition == null or not held_definition.is_stone():
		_set_inspected(instance.item_id, instance_id)
	# The picked-up item's tiles stop taking clicks, so a press on its own footprint lands on the
	# cell beneath and rotates or nudges it in place instead of picking the same item up again.
	canvas.rebuild()
	if not _pointer_valid:
		_pointer = get_local_mouse_position()
		_pointer_valid = true
	# The drag starts where the press went down, so a click that never travels is not a drop.
	_dragging = false
	_drag_origin = _pointer
	if held_preview != null:
		held_preview.show_item(
			canvas, state.item_definition(instance.item_id), _held_rotation, _pointer
		)
	_preview_at_pointer()
	_refresh_hint()


func _let_go() -> void:
	_release_hand()
	if held_preview != null:
		held_preview.clear()


func _release_hand() -> void:
	_held_instance_id = 0
	_held_rotation = 0
	_held_from_stash = false
	_hover_cell = Vector2i(-1, -1)
	_dragging = false
	if canvas != null:
		canvas.preview_ignore_id = -1
		canvas.clear_preview()
	if stash_view != null:
		stash_view.set_drop_preview("", false)
		stash_view.set_lifted(0)
	_refresh_hint()


func _track_pointer(event: InputEvent) -> bool:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		_move_pointer(motion.position)
		return true
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null:
		return false
	_move_pointer(click.position)
	if click.button_index == MOUSE_BUTTON_LEFT and not click.pressed and _dragging:
		_drop_at_pointer()
	return false


func _move_pointer(position: Vector2) -> void:
	_pointer = position
	_pointer_valid = true
	if _held_instance_id <= 0:
		return
	if not _dragging and _pointer.distance_to(_drag_origin) > DRAG_THRESHOLD:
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
	canvas.set_preview(instance.item_id, _held_rotation, _hover_cell)
	_sync_held_preview()


func _cell_under_pointer() -> Vector2i:
	if canvas == null or state == null or not _pointer_over(canvas):
		return Vector2i(-1, -1)
	var local: Vector2 = canvas.get_global_transform_with_canvas().affine_inverse() * _pointer
	var step: float = InventoryGridCanvas.CELL_SIZE + InventoryGridCanvas.CELL_GAP
	var cell: Vector2i = Vector2i(int(floorf(local.x / step)), int(floorf(local.y / step)))
	if not state.inventory.is_inside(cell):
		return Vector2i(-1, -1)
	var within: Vector2 = local - Vector2(float(cell.x) * step, float(cell.y) * step)
	if within.x > InventoryGridCanvas.CELL_SIZE or within.y > InventoryGridCanvas.CELL_SIZE:
		return Vector2i(-1, -1)
	return cell


func _drop_at_pointer() -> void:
	if _pointer_over(stash_view):
		_stash_held()
		return
	var cell: Vector2i = _cell_under_pointer()
	if cell.x >= 0:
		_on_cell_pressed(cell)


func _sync_held_preview() -> void:
	if held_preview == null or _held_instance_id <= 0:
		return
	held_preview.set_chip_mode(_held_from_stash and _pointer_over(stash_view))
	if canvas != null:
		held_preview.set_placement_valid(canvas.preview_fits())
	var cell: Control = null
	if canvas != null and _hover_cell.x >= 0 and _hover_cell.y >= 0:
		cell = canvas.cell_control(_hover_cell)
	if cell == null:
		held_preview.move_to(_pointer)
		return
	held_preview.snap_to(_to_local_point(cell.get_global_rect().position))


func _sync_stash_drop() -> void:
	if stash_view == null or state == null:
		return
	var instance: PlacedItem = state.inventory.find(_held_instance_id)
	var item_id: String = instance.item_id if instance != null else ""
	var lands: bool = _held_instance_id > 0 and not _held_from_stash and _pointer_over(stash_view)
	stash_view.set_drop_preview(item_id, lands)


func _pointer_over(control: Control) -> bool:
	if control == null or not control.is_visible_in_tree():
		return false
	return control.get_global_rect().has_point(_pointer)


func _to_local_point(canvas_point: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * canvas_point


func _apply_change() -> void:
	refresh()
	inventory_changed.emit()


func _stash_held() -> void:
	if state == null or _held_instance_id <= 0:
		return
	var instance: PlacedItem = state.inventory.find(_held_instance_id)
	if instance != null and state.inventory.stash.has(instance):
		_return_held_to_stash()
		return
	if not state.stash_inventory_item(_held_instance_id):
		return
	_let_go()
	_apply_change()


# A stashed item let go over the tray it was lifted from has not moved: the piece travels back to the
# chip it came from and the tray takes it back.
func _return_held_to_stash() -> void:
	var instance_id: int = _held_instance_id
	var chip: Control = stash_view.chip(instance_id) if stash_view != null else null
	if chip == null or held_preview == null:
		_let_go()
		return
	var target: Vector2 = _to_local_point(chip.get_global_rect().position)
	_release_hand()
	held_preview.return_to(target, AccessibilityProfile.motion_duration(RETURN_TIME))


func _on_craft_fold_toggled(open: bool) -> void:
	var flags: int = Control.SIZE_EXPAND_FILL if open else Control.SIZE_FILL
	craft_fold.size_flags_vertical = flags
	craft_fold.body.size_flags_vertical = flags
	if stash_view != null:
		stash_view.size_flags_vertical = (
			Control.SIZE_FILL if open else Control.SIZE_EXPAND_FILL
		)


func _announce_craft(crafted: PlacedItem) -> void:
	if hint_label == null or state == null:
		return
	var where: String = InventoryItemVisuals.copy(KEY_CRAFTED_STASHED, SOURCE_CRAFTED_STASHED)
	if crafted.is_placed():
		where = InventoryItemVisuals.copy(KEY_CRAFTED_PLACED, SOURCE_CRAFTED_PLACED)
	hint_label.text = InventoryItemVisuals.copy(KEY_CRAFTED, SOURCE_CRAFTED) % [
		InventoryItemVisuals.item_name(state.item_definitions(), crafted.item_id), where
	]
#endregion


#region Signal Handlers
func _on_close_pressed() -> void:
	close_popup()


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
	_hold(instance_id)


func _on_item_alt_pressed(instance_id: int) -> void:
	if state == null:
		return
	if _held_instance_id == instance_id:
		_let_go()
	if not state.stash_inventory_item(instance_id):
		return
	_apply_change()


func _on_stash_drop_pressed() -> void:
	_stash_held()


func _on_stash_drop_released() -> void:
	if not _dragging:
		return
	_stash_held()


func _on_stash_instance_pressed(instance_id: int) -> void:
	_hold(instance_id)


func _on_instance_hovered(instance_id: int) -> void:
	if state == null:
		return
	var instance: PlacedItem = state.inventory.find(instance_id)
	if instance != null:
		_set_inspected(instance.item_id, instance_id)


func _on_item_hovered(item_id: String) -> void:
	_set_inspected(item_id, 0)


# A socket takes the stone in hand, or hands its own back to the stash when the hand is empty.
func _on_socket_pressed(slot: int) -> void:
	if state == null or _inspected_instance_id <= 0:
		return
	var host: PlacedItem = state.inventory.find(_inspected_instance_id)
	if host == null:
		return
	if _held_instance_id > 0:
		if state.socket_inventory_stone(_inspected_instance_id, slot, _held_instance_id):
			_let_go()
			_apply_change()
		return
	if host.stone_in(slot) != null and state.unsocket_inventory_stone(_inspected_instance_id, slot) != null:
		_apply_change()


func _on_craft_pressed(recipe_id: String) -> void:
	if state == null:
		return
	var crafted: PlacedItem = state.craft_inventory_item(recipe_id)
	if crafted == null:
		return
	_let_go()
	_apply_change()
	_announce_craft(crafted)
	_set_inspected(crafted.item_id, crafted.instance_id)
#endregion
