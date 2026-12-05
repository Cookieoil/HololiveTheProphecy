class_name InventoryPopup
extends Control
## The shared inventory window: the grid the squad is packing, the stash of items that do not fit
## yet, the inspector that explains whichever item the pointer is on, and the crafting bench.
##
## The layout follows the decision. Two panels side by side: the inventory column on the left holds
## the grid (what the squad actually gets) over the stash (what is being wasted until it fits); the
## detail column on the right holds the inspector (what the item under the pointer is worth) over
## the bench (what the parts on hand already pay for). A footer states the bonus the placed items
## add and the penalty they add to the enemy side, so a stashed item can never look like it works.
##
## A finished item is bigger than the components it eats, so the window is where the endgame
## packing problem is played: craft, then rearrange. Read it left to right and it says what you
## have, what it is worth, and what it could become.
##
## Built in code like the pile viewer and the options window, so no `.tscn` is hand-edited for it.
## It calls down into `GameState` for every change (`move_inventory_item`, `stash_inventory_item`,
## `craft_inventory_item`) and emits `inventory_changed` so its owner can re-read the battle; it
## never touches the board itself. The bench is `Scenes/HUD/InventoryBenchView.gd`, and the small
## item factories both of them draw with are `Scenes/HUD/InventoryItemVisuals.gd`.

#region Signals
## The window closed itself (its close button, a click on the backdrop or Escape).
signal closed()
## The bag changed, so the owner can re-read the run (the modifiers are already in sync).
signal inventory_changed()
#endregion

#region Constants
const PANEL_WIDTH: float = 964.0
const PANEL_HEIGHT: float = 596.0
## Screen space the panel keeps clear on every edge when the screen is smaller than it is.
const VIEWPORT_MARGIN: float = 16.0
const PADDING: int = 14
const ROW_SEPARATION: int = 8
const COLUMN_SEPARATION: int = 16
const CORNER_RADIUS: int = 0
const BORDER_WIDTH: int = 2
const BACKDROP_COLOR: Color = Color(0.0, 0.0, 0.0, 0.55)
## The palette the pile viewer and the debug palette share, so the panels are one chrome.
const PANEL_BG: Color = DebugMenuPopup.PANEL_BG
const PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER
const TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR
const SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR
const READOUT_COLOR: Color = DebugMenuPopup.READOUT_COLOR
## The recessed surface the grid, the inspector and the stash tray sit in: one step below the panel.
const WELL_BG: Color = Color(0.055, 0.065, 0.085, 1.0)
const WELL_BORDER: Color = Color(0.20, 0.25, 0.32, 1.0)

const TITLE_FONT_SIZE: int = 14
const HINT_FONT_SIZE: int = 12
const ROW_FONT_SIZE: int = 11
const SMALL_FONT_SIZE: int = 10
const NAME_FONT_SIZE: int = 12
const CLOSE_BUTTON_SIZE: Vector2 = Vector2(28.0, 24.0)
const FADE_TIME: float = 0.12
## How wide the bag column is; the inspector and the bench take the rest.
const BAG_COLUMN_WIDTH: float = 430.0
const INSPECTOR_HEIGHT: float = 176.0
const STASH_HEIGHT: float = 104.0
const CHIP_HEIGHT: float = 34.0
const CHIP_CELL: float = 7.0
const INSPECTOR_CELL: float = 11.0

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
const KEY_STASH_EMPTY: String = "ui.inventory.stash.empty"
const SOURCE_STASH_EMPTY: String = "Empty - every item is placed."
const KEY_STASH_HINT: String = "ui.inventory.stash.hint"
const SOURCE_STASH_HINT: String = "Click an item to pick it up"
const KEY_INSPECT: String = "ui.inventory.section.inspect"
const SOURCE_INSPECT: String = "ITEM"
const KEY_INSPECT_EMPTY: String = "ui.inventory.inspect.empty"
const SOURCE_INSPECT_EMPTY: String = "Point at an item - in the inventory, the stash or the bench - to read what it does."
const KEY_BUILT_FROM: String = "ui.inventory.inspect.built_from"
const SOURCE_BUILT_FROM: String = "Built from %s"
const KEY_USED_IN: String = "ui.inventory.inspect.used_in"
const SOURCE_USED_IN: String = "Used in %s"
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
var stash_row: HFlowContainer
## The tray behind the stash chips: a click on its empty space parks the item in hand.
var stash_well: Control
var bench: InventoryBenchView
var inspector_name_label: Label
var inspector_description_label: Label
var inspector_stats_label: Label
var inspector_recipe_label: Label
#endregion

#region Private Variables
var _backdrop: ColorRect
var _panel: PanelContainer
var _stash_title: Label
var _craft_title: Label
var _inspector_icon: ItemShapeIcon
var _inspector_badges: HBoxContainer
var _inspector_empty: Label
var _held_instance_id: int = 0
var _held_rotation: int = 0
var _hover_cell: Vector2i = Vector2i(-1, -1)
var _inspected_item_id: String = ""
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
	bench.setup(state)
	refresh()
	modulate = Color(1.0, 1.0, 1.0, 0.0)
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, AccessibilityProfile.motion_duration(FADE_TIME))


## Redraws the grid, the stash, the bench, the inspector and the summary from the run's bag.
func refresh() -> void:
	if state == null:
		return
	canvas.setup(state.inventory, state.item_definitions())
	bench.setup(state)
	if _craft_title != null:
		_craft_title.text = bench.title_text()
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
	_preview_at_pointer()


## The instance currently in hand, or 0 for none. Read by tooling and by the owner's hint text.
func held_instance_id() -> int:
	return _held_instance_id


## The item the inspector is describing, or an empty id while it shows its prompt.
func inspected_item_id() -> String:
	return _inspected_item_id


## The crafting bench, so tooling can press a real Craft button through it.
func bench_view() -> InventoryBenchView:
	return bench


## The stash chip for `instance_id`, so tooling can click it where a player would pick it up.
func stash_control(instance_id: int) -> Control:
	if stash_row == null:
		return null
	return stash_row.get_node_or_null("StashItem_%d" % instance_id) as Control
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
	column.add_child(_build_footer())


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
	_stash_title = HudOptionsChrome.add_section(
		column, InventoryItemVisuals.copy(KEY_STASH, SOURCE_STASH) % 0
	)
	_stash_title.name = "StashTitle"
	column.add_child(_build_stash_area())
	return column


func _build_grid_well() -> Control:
	var well: PanelContainer = PanelContainer.new()
	well.name = "GridWell"
	well.add_theme_stylebox_override("panel", _well_box(PADDING))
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


# A click on the tray itself parks the item in hand. The stash is where an item grants nothing, so
# the gesture that sends one there has to be at least as easy as the one that lays it back down.
func _build_stash_area() -> Control:
	var well: PanelContainer = PanelContainer.new()
	well.name = "StashWell"
	well.custom_minimum_size = Vector2(0.0, STASH_HEIGHT)
	well.add_theme_stylebox_override("panel", _well_box(ROW_SEPARATION))
	well.gui_input.connect(_on_stash_input)
	stash_well = well
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = "StashScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	well.add_child(scroll)
	stash_row = HFlowContainer.new()
	stash_row.name = "Stash"
	stash_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stash_row.add_theme_constant_override("h_separation", 6)
	stash_row.add_theme_constant_override("v_separation", 6)
	scroll.add_child(stash_row)
	return well


func _build_detail_column() -> Control:
	var column: VBoxContainer = VBoxContainer.new()
	column.name = "DetailColumn"
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", ROW_SEPARATION)
	HudOptionsChrome.add_section(column, InventoryItemVisuals.copy(KEY_INSPECT, SOURCE_INSPECT))
	column.add_child(_build_inspector())
	# The bench is built first so its band can carry the count of recipes it has ready.
	var bench_scroll: Control = _build_bench()
	_craft_title = HudOptionsChrome.add_section(column, bench.title_text())
	_craft_title.name = "CraftTitle"
	column.add_child(bench_scroll)
	return column


func _build_bench() -> Control:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = "CraftScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bench = InventoryBenchView.new()
	bench.name = "Bench"
	bench.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bench.craft_requested.connect(_on_craft_pressed)
	bench.item_hovered.connect(_on_item_hovered)
	scroll.add_child(bench)
	return scroll


func _build_inspector() -> Control:
	var well: PanelContainer = PanelContainer.new()
	well.name = "Inspector"
	well.custom_minimum_size = Vector2(0.0, INSPECTOR_HEIGHT)
	well.clip_contents = true
	well.add_theme_stylebox_override("panel", _well_box(PADDING))
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "InspectorRow"
	row.add_theme_constant_override("separation", COLUMN_SEPARATION)
	well.add_child(row)

	_inspector_icon = ItemShapeIcon.new()
	_inspector_icon.name = "InspectorIcon"
	_inspector_icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(_inspector_icon)

	var body: VBoxContainer = VBoxContainer.new()
	body.name = "InspectorBody"
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 4)
	row.add_child(body)
	inspector_name_label = InventoryItemVisuals.label("", NAME_FONT_SIZE, READOUT_COLOR)
	inspector_name_label.name = "InspectorName"
	body.add_child(inspector_name_label)
	_inspector_badges = HBoxContainer.new()
	_inspector_badges.name = "InspectorBadges"
	_inspector_badges.add_theme_constant_override("separation", 6)
	body.add_child(_inspector_badges)
	inspector_description_label = InventoryItemVisuals.wrapped_label(
		"", ROW_FONT_SIZE, SECTION_COLOR, "InspectorDescription"
	)
	body.add_child(inspector_description_label)
	inspector_stats_label = InventoryItemVisuals.wrapped_label(
		"", ROW_FONT_SIZE, TITLE_COLOR, "InspectorStats"
	)
	body.add_child(inspector_stats_label)
	inspector_recipe_label = InventoryItemVisuals.wrapped_label(
		"", SMALL_FONT_SIZE, SECTION_COLOR, "InspectorRecipe"
	)
	body.add_child(inspector_recipe_label)
	_inspector_empty = InventoryItemVisuals.wrapped_label(
		InventoryItemVisuals.copy(KEY_INSPECT_EMPTY, SOURCE_INSPECT_EMPTY), ROW_FONT_SIZE,
		SECTION_COLOR, "InspectorEmpty"
	)
	body.add_child(_inspector_empty)
	return well


func _build_footer() -> Control:
	var footer: VBoxContainer = VBoxContainer.new()
	footer.name = "Footer"
	footer.add_theme_constant_override("separation", 4)
	HudOptionsChrome.add_section(footer, InventoryItemVisuals.copy(KEY_BONUS, SOURCE_BONUS))
	summary_label = InventoryItemVisuals.wrapped_label("", ROW_FONT_SIZE, READOUT_COLOR, "Summary")
	footer.add_child(summary_label)
	return footer


func _panel_box() -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = PANEL_BG
	box.border_color = PANEL_BORDER
	box.set_border_width_all(BORDER_WIDTH)
	box.set_corner_radius_all(CORNER_RADIUS)
	return box


func _well_box(pad: int) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = WELL_BG
	box.border_color = WELL_BORDER
	box.set_border_width_all(1)
	box.set_corner_radius_all(CORNER_RADIUS)
	box.content_margin_left = float(pad)
	box.content_margin_right = float(pad)
	box.content_margin_top = float(pad)
	box.content_margin_bottom = float(pad)
	return box


func _chip_box(item_id: String) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = InventoryItemVisuals.fill_for(state.item_definitions(), item_id)
	box.border_color = InventoryGridCanvas.ITEM_BORDER
	box.set_border_width_all(1)
	box.set_corner_radius_all(2)
	box.content_margin_left = float(ROW_SEPARATION)
	box.content_margin_right = float(ROW_SEPARATION)
	box.content_margin_top = 5.0
	box.content_margin_bottom = 5.0
	return box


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
	if stash_row == null or state == null:
		return
	_clear_children(stash_row)
	var stashed: Array[PlacedItem] = state.inventory.stash
	if _stash_title != null:
		_stash_title.text = InventoryItemVisuals.copy(KEY_STASH, SOURCE_STASH) % stashed.size()
	if stashed.is_empty():
		stash_row.add_child(InventoryItemVisuals.label(
			InventoryItemVisuals.copy(KEY_STASH_EMPTY, SOURCE_STASH_EMPTY), ROW_FONT_SIZE, SECTION_COLOR
		))
		return
	for instance: PlacedItem in stashed:
		stash_row.add_child(_stash_chip(instance))


func _stash_chip(instance: PlacedItem) -> Control:
	var definitions: Dictionary = state.item_definitions()
	var chip: PanelContainer = PanelContainer.new()
	chip.name = "StashItem_%d" % instance.instance_id
	chip.custom_minimum_size = Vector2(0.0, CHIP_HEIGHT)
	chip.mouse_filter = Control.MOUSE_FILTER_STOP
	chip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	chip.add_theme_stylebox_override("panel", _chip_box(instance.item_id))
	chip.tooltip_text = InventoryItemVisuals.item_name(definitions, instance.item_id)
	chip.gui_input.connect(_on_stash_chip_input.bind(instance.instance_id))
	chip.mouse_entered.connect(_on_instance_hovered.bind(instance.instance_id))
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Chip"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	chip.add_child(row)
	row.add_child(InventoryItemVisuals.shape_icon(definitions, instance.item_id, CHIP_CELL))
	row.add_child(InventoryItemVisuals.label(
		InventoryItemVisuals.item_name(definitions, instance.item_id), ROW_FONT_SIZE, READOUT_COLOR
	))
	return chip


func _refresh_inspector() -> void:
	if _inspector_badges == null:
		return
	var definition: ItemDefinition = null
	if state != null and not _inspected_item_id.is_empty():
		definition = state.item_definition(_inspected_item_id)
	var stats: String = InventoryItemVisuals.definition_stats(definition)
	var recipe: String = _recipe_text(definition)
	var known: bool = definition != null
	_inspector_icon.visible = known
	inspector_name_label.visible = known
	_inspector_badges.visible = known
	inspector_description_label.visible = known
	inspector_stats_label.visible = not stats.is_empty()
	inspector_recipe_label.visible = not recipe.is_empty()
	_inspector_empty.visible = not known
	inspector_stats_label.text = stats
	inspector_recipe_label.text = recipe
	if not known:
		_inspector_icon.setup([], INSPECTOR_CELL, WELL_BG, WELL_BORDER)
		return
	inspector_name_label.text = definition.display_name
	inspector_description_label.text = definition.description
	_inspector_icon.setup(
		definition.shape.cells, INSPECTOR_CELL,
		InventoryItemVisuals.fill_for(state.item_definitions(), definition.item_id),
		InventoryGridCanvas.ITEM_BORDER
	)
	_refresh_badges(definition)


func _refresh_badges(definition: ItemDefinition) -> void:
	_clear_children(_inspector_badges)
	_inspector_badges.add_child(InventoryItemVisuals.icon_badge(
		InventoryItemVisuals.tier_art(definition),
		InventoryItemVisuals.TITLE_COLOR,
		InventoryItemVisuals.tier_text(definition)
	))
	_inspector_badges.add_child(InventoryItemVisuals.icon_badge(
		InventoryItemVisuals.scope_art(definition),
		InventoryItemVisuals.scope_color(definition),
		InventoryItemVisuals.scope_text(definition)
	))


# What the item is made of, or what it is a part of: the recipe relation is the one thing a player
# choosing between two components needs and the cards cannot show.
func _recipe_text(definition: ItemDefinition) -> String:
	if definition == null or state == null:
		return ""
	var definitions: Dictionary = state.item_definitions()
	if not definition.recipe.is_empty():
		return InventoryItemVisuals.copy(KEY_BUILT_FROM, SOURCE_BUILT_FROM) \
			% InventoryItemVisuals.names(definitions, definition.recipe)
	var users: PackedStringArray = PackedStringArray()
	var ids: Array = definitions.keys()
	ids.sort()
	for raw_id: Variant in ids:
		var other: ItemDefinition = state.item_definition(str(raw_id))
		if other != null and other.recipe.has(definition.item_id):
			users.append(str(raw_id))
	if users.is_empty():
		return ""
	return InventoryItemVisuals.copy(KEY_USED_IN, SOURCE_USED_IN) \
		% InventoryItemVisuals.names(definitions, users)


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


func _set_inspected(item_id: String) -> void:
	if _inspected_item_id == item_id:
		return
	_inspected_item_id = item_id
	_refresh_inspector()


func _hold(instance_id: int) -> void:
	if state == null:
		return
	var instance: PlacedItem = state.inventory.find(instance_id)
	if instance == null:
		return
	_held_instance_id = instance_id
	_held_rotation = instance.rotation
	canvas.preview_ignore_id = instance_id
	_set_inspected(instance.item_id)
	# The picked-up item's tiles stop taking clicks, so a press on its own footprint lands on the
	# cell beneath and rotates or nudges it in place instead of picking the same item up again.
	canvas.rebuild()
	_preview_at_pointer()
	_refresh_hint()


func _let_go() -> void:
	_held_instance_id = 0
	_held_rotation = 0
	_hover_cell = Vector2i(-1, -1)
	if canvas != null:
		canvas.preview_ignore_id = -1
		canvas.clear_preview()
	_refresh_hint()


func _preview_at_pointer() -> void:
	if canvas == null or state == null or _held_instance_id <= 0:
		return
	var instance: PlacedItem = state.inventory.find(_held_instance_id)
	if instance == null:
		return
	canvas.set_preview(instance.item_id, _held_rotation, _hover_cell)


func _apply_change() -> void:
	refresh()
	inventory_changed.emit()


func _announce_craft(crafted: PlacedItem) -> void:
	if hint_label == null or state == null:
		return
	var where: String = InventoryItemVisuals.copy(KEY_CRAFTED_STASHED, SOURCE_CRAFTED_STASHED)
	if crafted.is_placed():
		where = InventoryItemVisuals.copy(KEY_CRAFTED_PLACED, SOURCE_CRAFTED_PLACED)
	hint_label.text = InventoryItemVisuals.copy(KEY_CRAFTED, SOURCE_CRAFTED) % [
		InventoryItemVisuals.item_name(state.item_definitions(), crafted.item_id), where
	]


func _clear_children(node: Node) -> void:
	if node == null:
		return
	for child: Node in node.get_children():
		node.remove_child(child)
		child.queue_free()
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


func _on_stash_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if state == null or _held_instance_id <= 0:
		return
	if not state.stash_inventory_item(_held_instance_id):
		return
	_let_go()
	_apply_change()


func _on_stash_chip_input(event: InputEvent, instance_id: int) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	_hold(instance_id)


func _on_instance_hovered(instance_id: int) -> void:
	if state == null:
		return
	var instance: PlacedItem = state.inventory.find(instance_id)
	if instance != null:
		_set_inspected(instance.item_id)


func _on_item_hovered(item_id: String) -> void:
	_set_inspected(item_id)


func _on_craft_pressed(recipe_id: String) -> void:
	if state == null:
		return
	var crafted: PlacedItem = state.craft_inventory_item(recipe_id)
	if crafted == null:
		return
	_let_go()
	_apply_change()
	_announce_craft(crafted)
	_set_inspected(crafted.item_id)
#endregion
