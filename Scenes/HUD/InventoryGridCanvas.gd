class_name InventoryGridCanvas
extends Control
## The drawn half of the shared bag: one cell per grid square, one panel per placed item, and a
## green/red preview of where the item in hand would land.
##
## Cells carry the input rather than the items where they overlap an empty square: a click on a
## cell is "put it here" and a click on an item is "pick this one up", which is the two gestures a
## packing puzzle needs. The item panels sit above the cells for that reason, and the preview sits
## above both and ignores the pointer.
##
## View-only: it reads a `GridInventory` and emits what the player did. Nothing here mutates the
## bag, so the window stays the one place that decides what a click means.

#region Signals
## A cell was clicked. The window decides whether that places the item in hand.
signal cell_pressed(cell: Vector2i)
## The pointer entered a cell, so the window can preview the item in hand there.
signal cell_hovered(cell: Vector2i)
## A placed item was clicked, so the window can pick it up.
signal item_pressed(instance_id: int)
## A placed item was right-clicked, so the window can hand it back to the stash.
signal item_alt_pressed(instance_id: int)
## The pointer was over the grid and asked for a rotation.
signal rotate_requested()
#endregion

#region Constants
const CELL_SIZE: float = 54.0
const CELL_GAP: float = 3.0
const CELL_BG: Color = Color(0.055, 0.065, 0.085, 1.0)
const CELL_BORDER: Color = Color(0.20, 0.25, 0.32, 1.0)
const COMPONENT_BG: Color = Color(0.14, 0.20, 0.27, 1.0)
const FINISHED_BG: Color = Color(0.26, 0.18, 0.33, 1.0)
const ITEM_BORDER: Color = Color(0.45, 0.78, 0.95, 0.75)
const ITEM_TEXT: Color = Color(0.86, 0.92, 0.98)
const PREVIEW_OK: Color = Color(0.30, 0.80, 0.45, 0.55)
const PREVIEW_BAD: Color = Color(0.88, 0.28, 0.28, 0.55)
const LABEL_FONT_SIZE: int = 11
#endregion

#region Public Variables
## The bag this canvas draws. Never written here.
var inventory: GridInventory = null
## Item id -> ItemDefinition, for the names and the tiers the panels wear.
var definitions: Dictionary = {}
## The item in the player's hand and how it is turned, or an empty id for none.
var preview_item_id: String = ""
var preview_rotation: int = 0
## The instance the preview is allowed to overlap - the one being moved - or -1 for a new item.
var preview_ignore_id: int = -1
#endregion

#region Private Variables
var _cells: Control
var _items: Control
var _preview: Control
var _hover_cell: Vector2i = Vector2i(-1, -1)
#endregion

#region Lifecycle Methods
func _init() -> void:
	name = "InventoryGridCanvas"
	mouse_filter = Control.MOUSE_FILTER_PASS
	for layer_name: String in ["Cells", "Items", "Preview"]:
		var layer: Control = Control.new()
		layer.name = layer_name
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(layer)
	_cells = get_node_or_null("Cells") as Control
	_items = get_node_or_null("Items") as Control
	_preview = get_node_or_null("Preview") as Control
#endregion

#region Public Methods
## Binds the bag to draw and rebuilds every cell and item panel.
func setup(p_inventory: GridInventory, p_definitions: Dictionary) -> void:
	inventory = p_inventory
	definitions = p_definitions
	rebuild()


## Redraws the cells, the placed items and the preview from the bag as it stands.
func rebuild() -> void:
	_clear(_cells)
	_clear(_items)
	_clear(_preview)
	if inventory == null:
		return
	custom_minimum_size = _grid_size()
	size = custom_minimum_size
	_build_cells()
	_build_items()
	_refresh_preview()


## Shows where `item_id`, turned `rotation`, would land if it were dropped on `cell`. An empty id
## clears the preview.
func set_preview(item_id: String, rotation: int, cell: Vector2i) -> void:
	preview_item_id = item_id
	preview_rotation = rotation
	_hover_cell = cell
	_refresh_preview()


## Drops the preview - the player put the item down or let it go.
func clear_preview() -> void:
	preview_item_id = ""
	_hover_cell = Vector2i(-1, -1)
	if _preview != null:
		_clear(_preview)


## The cell control at `cell`, so a test can drive it with a real pointer event.
func cell_control(cell: Vector2i) -> Control:
	if _cells == null:
		return null
	return _cells.get_node_or_null("Cell_%d_%d" % [cell.x, cell.y]) as Control


## The panel drawing the item `instance_id` covers, so a test can click it where a player would.
func item_control(instance_id: int) -> Control:
	if _items == null:
		return null
	return _items.get_node_or_null("Item_%d" % instance_id) as Control
#endregion

#region Private Methods
func _build_cells() -> void:
	for y: int in inventory.height:
		for x: int in inventory.width:
			var cell: Vector2i = Vector2i(x, y)
			var square: ColorRect = ColorRect.new()
			square.name = "Cell_%d_%d" % [x, y]
			square.color = CELL_BG
			square.position = _cell_rect(cell).position
			square.size = Vector2(CELL_SIZE, CELL_SIZE)
			square.mouse_filter = Control.MOUSE_FILTER_STOP
			square.gui_input.connect(_on_cell_input.bind(cell))
			square.mouse_entered.connect(_on_cell_entered.bind(cell))
			_cells.add_child(square)


func _build_items() -> void:
	for instance: PlacedItem in inventory.placed:
		var definition: ItemDefinition = ItemDefinition.find(definitions, instance.item_id)
		var panel: Panel = Panel.new()
		panel.name = "Item_%d" % instance.instance_id
		panel.position = _cell_rect(instance.origin).position
		panel.size = _footprint_size(instance.offsets())
		panel.add_theme_stylebox_override("panel", _item_box(definition))
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		panel.gui_input.connect(_on_item_input.bind(instance.instance_id))
		panel.add_child(_item_label(definition, instance.item_id))
		_items.add_child(panel)


func _item_label(definition: ItemDefinition, item_id: String) -> Label:
	var label: Label = Label.new()
	label.name = "Name"
	label.text = definition.display_name if definition != null else item_id
	label.add_theme_font_size_override("font_size", LABEL_FONT_SIZE)
	label.add_theme_color_override("font_color", ITEM_TEXT)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.offset_left = 3.0
	label.offset_right = -3.0
	return label


func _refresh_preview() -> void:
	_clear(_preview)
	if inventory == null or preview_item_id.is_empty():
		return
	if not inventory.is_inside(_hover_cell):
		return
	var definition: ItemDefinition = ItemDefinition.find(definitions, preview_item_id)
	if definition == null:
		return
	var offsets: Array[Vector2i] = definition.shape.rotated(preview_rotation).cells
	var valid: bool = inventory.can_place_offsets(offsets, _hover_cell, preview_ignore_id)
	for offset: Vector2i in offsets:
		var ghost: Panel = Panel.new()
		ghost.name = "Ghost_%d_%d" % [offset.x, offset.y]
		ghost.position = _cell_rect(_hover_cell + offset).position
		ghost.size = Vector2(CELL_SIZE, CELL_SIZE)
		ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ghost.add_theme_stylebox_override("panel", _preview_box(valid))
		_preview.add_child(ghost)


func _cell_rect(cell: Vector2i) -> Rect2:
	var step: float = CELL_SIZE + CELL_GAP
	return Rect2(Vector2(float(cell.x) * step, float(cell.y) * step), Vector2(CELL_SIZE, CELL_SIZE))


# The panel an item covers is its footprint's extent, gap included, so two items touching do not
# leave a seam between their borders.
func _footprint_size(offsets: Array[Vector2i]) -> Vector2:
	var extent: Vector2i = Vector2i(1, 1)
	for offset: Vector2i in offsets:
		extent.x = maxi(extent.x, offset.x + 1)
		extent.y = maxi(extent.y, offset.y + 1)
	return Vector2(
		float(extent.x) * CELL_SIZE + float(extent.x - 1) * CELL_GAP,
		float(extent.y) * CELL_SIZE + float(extent.y - 1) * CELL_GAP
	)


func _grid_size() -> Vector2:
	return Vector2(
		float(inventory.width) * CELL_SIZE + float(inventory.width - 1) * CELL_GAP,
		float(inventory.height) * CELL_SIZE + float(inventory.height - 1) * CELL_GAP
	)


func _item_box(definition: ItemDefinition) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = COMPONENT_BG
	if definition != null and definition.tier == ItemDefinition.TIER_FINISHED:
		box.bg_color = FINISHED_BG
	box.border_color = ITEM_BORDER
	box.set_border_width_all(2)
	box.set_corner_radius_all(3)
	return box


func _preview_box(valid: bool) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = PREVIEW_OK if valid else PREVIEW_BAD
	box.border_color = box.bg_color.lightened(0.35)
	box.set_border_width_all(1)
	box.set_corner_radius_all(3)
	return box


# Detached immediately and freed at the end of the frame: a rebuild can be triggered by an item's
# own `gui_input`, and freeing the node that is emitting would take the signal handler with it.
func _clear(layer: Control) -> void:
	if layer == null:
		return
	for child: Node in layer.get_children():
		layer.remove_child(child)
		child.queue_free()
#endregion

#region Signal Handlers
func _on_cell_input(event: InputEvent, cell: Vector2i) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or not click.pressed:
		return
	if click.button_index == MOUSE_BUTTON_LEFT:
		cell_pressed.emit(cell)
	elif click.button_index == MOUSE_BUTTON_RIGHT:
		rotate_requested.emit()


func _on_cell_entered(cell: Vector2i) -> void:
	cell_hovered.emit(cell)


func _on_item_input(event: InputEvent, instance_id: int) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or not click.pressed:
		return
	if click.button_index == MOUSE_BUTTON_LEFT:
		item_pressed.emit(instance_id)
	elif click.button_index == MOUSE_BUTTON_RIGHT:
		item_alt_pressed.emit(instance_id)
#endregion
