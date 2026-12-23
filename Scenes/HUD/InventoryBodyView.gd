class_name InventoryBodyView
extends RefCounted
## The bag window's body furniture, built in one place so the window script stays under its size
## ceiling: the main column, the grid well, the item viewer with the tray docked under it, the
## sidebar rail and the scrim that dims them. The window connects every signal itself.

#region Constants
const KEY_BAG: String = "ui.inventory.section.bag"
const SOURCE_BAG: String = "ACTIVE INVENTORY"
const KEY_ROTATE: String = "ui.inventory.rotate"
const SOURCE_ROTATE: String = "Rotate"
const KEY_ROTATE_HINT: String = "ui.inventory.rotate.hint"
const SOURCE_ROTATE_HINT: String = "Turn the item in hand a quarter clockwise (R, or a right click on a cell)."
const KEY_INSPECT: String = "ui.inventory.section.inspect"
const SOURCE_INSPECT: String = "ITEM"
#endregion

#region Public Variables
## The body `Control` everything below hangs off; the window adds it to its column.
var body: Control
var main: Control
var bag_column: Control
var bag_band: Control
var rotate_button: Button
var canvas: InventoryGridCanvas
var stash_view: InventoryStashView
var inspector: InventoryInspector
var sidebar: InventorySidebar
var scrim: ColorRect
#endregion

#region Public Methods
## Builds the body subtree. The caller adds `body` to its column and wires every signal, because
## the window owns the handlers and the state they read.
## @param scrim_color the dim the drawer scrim paints over the body
func build(scrim_color: Color) -> Control:
	body = Control.new()
	body.name = "Body"
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main = _build_main_column()
	main.name = "MainColumn"
	body.add_child(main)
	main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main.offset_left = InventorySidebar.RAIL_WIDTH + float(InventoryScreenFit.COLUMN_SEPARATION)
	scrim = ColorRect.new()
	scrim.name = "Scrim"
	scrim.color = scrim_color
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	scrim.visible = false
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.add_child(scrim)
	sidebar = InventorySidebar.new()
	sidebar.name = "Sidebar"
	body.add_child(sidebar)
	sidebar.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	return body
#endregion

#region Private Methods
func _build_main_column() -> Control:
	var column: VBoxContainer = VBoxContainer.new()
	column.name = "MainColumn"
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", InventoryScreenFit.ROW_SEPARATION)
	var top: HBoxContainer = HBoxContainer.new()
	top.name = "TopRow"
	top.add_theme_constant_override("separation", InventoryScreenFit.COLUMN_SEPARATION)
	top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top.add_child(_build_bag_column())
	top.add_child(_build_detail_column())
	column.add_child(top)
	return column


func _build_bag_column() -> Control:
	var column: VBoxContainer = VBoxContainer.new()
	column.name = "BagColumn"
	column.custom_minimum_size = Vector2(InventoryScreenFit.BAG_COLUMN_WIDTH, 0.0)
	bag_column = column
	column.add_theme_constant_override("separation", InventoryScreenFit.ROW_SEPARATION)
	var band: HBoxContainer = InventoryChrome.add_band(
		column, "GridBand", InventoryItemVisuals.copy(KEY_BAG, SOURCE_BAG)
	)
	bag_band = column.get_node_or_null("GridBand") as Control
	var spacer: Control = Control.new()
	spacer.name = "GridBandSpacer"
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.add_child(spacer)
	rotate_button = Button.new()
	rotate_button.name = "RotateButton"
	rotate_button.text = InventoryItemVisuals.copy(KEY_ROTATE, SOURCE_ROTATE)
	rotate_button.tooltip_text = InventoryItemVisuals.copy(KEY_ROTATE_HINT, SOURCE_ROTATE_HINT)
	rotate_button.focus_mode = Control.FOCUS_NONE
	rotate_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	band.add_child(rotate_button)
	column.add_child(_build_grid_well())
	return column


func _build_grid_well() -> Control:
	var well: PanelContainer = PanelContainer.new()
	well.name = "GridWell"
	well.add_theme_stylebox_override(
		"panel", InventoryChrome.well_box(
			InventoryScreenFit.GRID_PAD, InventoryScreenFit.CORNER_RADIUS, 1
		)
	)
	well.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	well.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var centre: CenterContainer = CenterContainer.new()
	centre.name = "GridCentre"
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	well.add_child(centre)
	canvas = InventoryGridCanvas.new()
	canvas.name = "Grid"
	centre.add_child(canvas)
	return well


func _build_stash_area() -> Control:
	stash_view = InventoryStashView.new()
	return stash_view


func _build_detail_column() -> Control:
	var column: VBoxContainer = VBoxContainer.new()
	column.name = "DetailColumn"
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", InventoryScreenFit.ROW_SEPARATION)
	InventoryChrome.add_band(
		column, "DetailBand", InventoryItemVisuals.copy(KEY_INSPECT, SOURCE_INSPECT)
	)
	inspector = InventoryInspector.new()
	inspector.name = "Inspector"
	column.add_child(inspector)
	column.add_child(_build_stash_area())
	return column
#endregion
