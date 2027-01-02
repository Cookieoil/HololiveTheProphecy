class_name InventoryGridCanvas
extends Control
## The drawn half of the shared inventory: one cell per grid square, one tile per occupied cell of
## every placed item, and a green/red preview of where the item in hand would land.
##
## The cells are drawn tiles, not one flat backdrop, so an empty grid still reads as the places an
## item can go. An item is drawn as its own cells rather than as the box around them, so an L, a T
## or a Z reads as that shape and the gaps inside it stay free: a one-cell item can be tucked into
## the notch of an L, which is the packing decision the whole window exists for. Every cell carries
## the input it covers - a click on a tile picks that item up, a click on a bare cell drops the item
## in hand - and the preview sits above both and ignores the pointer.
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
## The pointer entered one of a placed item's tiles, so the window can describe it.
signal item_hovered(instance_id: int)
## The pointer was over the grid and asked for a rotation.
signal rotate_requested()
#endregion

#region Constants
## The bag is the window's subject, so its squares are the largest thing on screen: the widest cell
## the 1000-wide window fits beside the 440-wide detail column, and `InventoryScreenFit` shrinks it
## from here on a tighter viewport.
const CELL_SIZE: float = 48.0
const CELL_GAP: float = 3.0
## A cell is its own tile one step above the well behind the grid, so an empty bag reads as a grid
## of slots rather than as one dark void with items floating on it.
const CELL_BG: Color = Color(0.095, 0.115, 0.150, 1.0)
const CELL_BORDER: Color = Color(0.25, 0.31, 0.40, 1.0)
const CELL_BORDER_WIDTH: int = 1
## Slots and the pieces that fill them are square: a rounded corner on a cell that has to butt up
## against its neighbour reads as a gap the packing rules do not have.
const CELL_CORNER_RADIUS: int = 0
const COMPONENT_BG: Color = Color(0.14, 0.20, 0.27, 1.0)
const FINISHED_BG: Color = Color(0.26, 0.18, 0.33, 1.0)
## A stone's own tone. It is not a component and not a built item: it is the one piece whose home is
## another item's slot, so it has to be told apart from both at a glance in the grid, the tray and
## the panel. Warm gold against the components' slate blue, and against the finished items' violet.
const STONE_BG: Color = Color(0.36, 0.27, 0.10, 1.0)
const STONE_BORDER: Color = Color(0.96, 0.78, 0.34, 0.85)
const ITEM_BORDER: Color = Color(0.45, 0.78, 0.95, 0.75)
## The highlight that marks the cells the piece in hand would fill: bright enough to read around the
## solid piece that hangs over it, and only drawn for cells inside the grid.
const PREVIEW_OK: Color = Color(0.25, 0.92, 0.50, 0.85)
const PREVIEW_BAD: Color = Color(0.94, 0.26, 0.26, 0.85)
const PREVIEW_BORDER_WIDTH: int = 2
const TILE_BORDER_WIDTH: int = 2
const TILE_CORNER_RADIUS: int = 0
## The outline the item the viewer is holding wears: the same accent the locked panel frames.
const LOCK_BORDER_COLOR: Color = Color(0.96, 0.78, 0.34, 0.95)
const LOCK_BORDER_WIDTH: int = 3
## What an item in hand is drawn at: faint enough to read the grid through it, solid enough that
## the player still sees what they picked up and which way it will land.
const HELD_ALPHA: float = 0.22
const TILE_PREFIX: String = "Tile_"
## The pip an item wears per filled stone slot: small enough to sit in the silhouette's corner
## without hiding the shape, big enough to count at a glance. The primary slot's pip is the lit one,
## because the stone there replaces the item's own effect.
const PIP_SIZE: float = 6.0
const PIP_MARGIN: float = 3.0
const PIP_GAP: int = 2
const PIP_PRIMARY_BORDER: Color = Color(0.85, 0.92, 1.0, 1.0)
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
## Draws the preview as a valid landing where the bag cannot hold the piece: a stone over a socket
## it can fill is a real drop. The window decides it; the canvas never guesses on its own.
var preview_force_valid: bool = false
var _preview_valid: bool = true
## The instance the item viewer is holding, so its tiles wear the lock accent - or 0 for none.
var locked_instance_id: int = 0
## How big one cell is drawn: `CELL_SIZE` unless the window shrank it to fit the viewport.
var cell_size: float = CELL_SIZE
## Answers `(item_id, instance_id)` true when the window already describes the item, so the
## floating hover card stays shut instead of repeating the item viewer.
var tooltip_guard: Callable = Callable()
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


## Resizes every cell so the bag fits a smaller viewport, rebuilding the drawn grid once it moved.
func set_cell_size(p_cell_size: float) -> void:
	var next: float = maxf(p_cell_size, 1.0)
	if is_equal_approx(cell_size, next):
		return
	cell_size = next
	rebuild()


## `point` (in the viewport's canvas space) in this canvas's own pixels.
func local_point(point: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * point


## The cell a canvas-local `point` sits in, or (-1, -1) outside the bag's grid. A point in the gap
## between two cells belongs to the cell before it, so a drag never loses its target for three pixels.
func cell_at(point: Vector2) -> Vector2i:
	if inventory == null:
		return Vector2i(-1, -1)
	var step: float = cell_size + CELL_GAP
	var cell: Vector2i = Vector2i(int(floorf(point.x / step)), int(floorf(point.y / step)))
	if not inventory.is_inside(cell):
		return Vector2i(-1, -1)
	return cell


## The origin cell a piece grabbed at `grab_offset` (canvas-local pixels from its top-left corner)
## lands on when the pointer is at `point`. Not clamped to the grid: a piece dragged past the top or
## left edge has an origin outside it, and the preview reads that as a refusal.
func origin_at(point: Vector2, grab_offset: Vector2) -> Vector2i:
	if inventory == null:
		return Vector2i(-1, -1)
	var step: float = cell_size + CELL_GAP
	var origin: Vector2 = point - grab_offset
	return Vector2i(int(roundf(origin.x / step)), int(roundf(origin.y / step)))


## The offset from `instance`'s footprint top-left corner to `point` (canvas-local pixels), so a
## piece lifted off the grid stays under the hand that picked it up instead of jumping its first
## cell under the pointer. A stash instance has no footprint, so it answers the first cell's centre.
func grab_offset_for(instance: PlacedItem, point: Vector2) -> Vector2:
	var half: Vector2 = Vector2(cell_size, cell_size) * 0.5
	if instance == null or not instance.is_placed():
		return half
	var step: float = cell_size + CELL_GAP
	var top_left: Vector2 = Vector2(float(instance.origin.x) * step, float(instance.origin.y) * step)
	var offset: Vector2 = point - top_left
	var extent: Vector2 = _footprint_size(instance.offsets())
	return Vector2(clampf(offset.x, 0.0, extent.x), clampf(offset.y, 0.0, extent.y))


## The fill an item's own cells are drawn with: the finished tone for a built item, the warm stone
## tone for a socketable one, the component tone otherwise. Every surface that draws an item - the
## grid, the carried piece, the tray chips and the panel's footprint - asks here, so a stone can
## never look like a component in one of them and not in another.
static func fill_of(definition: ItemDefinition) -> Color:
	if definition == null:
		return COMPONENT_BG
	match definition.tier:
		ItemDefinition.TIER_FINISHED:
			return FINISHED_BG
		ItemDefinition.TIER_STONE:
			return STONE_BG
	return COMPONENT_BG


## The outline an item's cells wear: gold on a stone, so a piece whose home is another item's slot
## reads as one even where the fill is a single small square.
static func border_of(definition: ItemDefinition) -> Color:
	if definition != null and definition.tier == ItemDefinition.TIER_STONE:
		return STONE_BORDER
	return ITEM_BORDER


## The silhouette of `definition`, turned `p_rotation`, as a free-standing control: one tile per
## occupied cell with the seams inside the shape filled in. The grid uses it for a placed item, the
## window for the piece a player is carrying, so both draw one shape from one piece of code - and
## neither writes the item's name on it, because a piece is read by its shape: the words live in the
## inspector and on a hover, where they cannot spill over the neighbouring cells.
## @param p_cell_size  how big one cell of the silhouette is
## @param alpha        the whole piece's opacity, 1.0 for a solid one
func build_silhouette(
	definition: ItemDefinition, p_rotation: int, p_cell_size: float, alpha: float
) -> Control:
	var silhouette: Control = Control.new()
	silhouette.name = "Silhouette"
	silhouette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if definition == null:
		return silhouette
	var offsets: Array[Vector2i] = definition.shape.rotated(p_rotation).cells
	silhouette.custom_minimum_size = _footprint_of(offsets, p_cell_size)
	silhouette.size = silhouette.custom_minimum_size
	silhouette.modulate = Color(1.0, 1.0, 1.0, alpha)
	for offset: Vector2i in offsets:
		var tile: Panel = Panel.new()
		tile.name = "Held_%d_%d" % [offset.x, offset.y]
		var rect: Rect2 = ItemShapeIcon.fill_rect(offset, p_cell_size, CELL_GAP)
		tile.position = rect.position
		tile.size = rect.size
		tile.add_theme_stylebox_override("panel", _fill_box(definition))
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		silhouette.add_child(tile)
	silhouette.add_child(_outline_of(definition, offsets, false, p_cell_size))
	return silhouette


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


## Shows where `item_id`, turned `p_rotation`, would land if it were dropped on `cell`. An empty id
## clears the preview.
func set_preview(item_id: String, p_rotation: int, cell: Vector2i) -> void:
	preview_item_id = item_id
	preview_rotation = p_rotation
	_hover_cell = cell
	_refresh_preview()


## Drops the preview - the player put the item down or let it go.
func clear_preview() -> void:
	preview_item_id = ""
	preview_force_valid = false
	_preview_valid = true
	_hover_cell = Vector2i(-1, -1)
	if _preview != null:
		_clear(_preview)


## Whether the item in hand could land where the last preview put it. True while nothing is
## previewed, so a piece held over the panels is never painted as a refusal.
func preview_fits() -> bool:
	return _preview_valid


## The cell control at `cell`, so a test can drive it with a real pointer event.
func cell_control(cell: Vector2i) -> Control:
	if _cells == null:
		return null
	return _cells.get_node_or_null("Cell_%d_%d" % [cell.x, cell.y]) as Control


## One tile of the item `instance_id`, so a test can click it where a player would. The first
## occupied cell is always returned, so a click aimed at it can never land in a shape's gap.
func item_control(instance_id: int) -> Control:
	if _items == null:
		return null
	var wrapper: Control = _items.get_node_or_null("Item_%d" % instance_id) as Control
	if wrapper == null:
		return null
	var prefix: String = "%s%d_" % [TILE_PREFIX, instance_id]
	for child: Node in wrapper.get_children():
		var tile: Control = child as Control
		if tile != null and tile.name.begins_with(prefix):
			return tile
	return null
#endregion

#region Private Methods
func _build_cells() -> void:
	var box: StyleBoxFlat = _cell_box()
	for y: int in inventory.height:
		for x: int in inventory.width:
			var cell: Vector2i = Vector2i(x, y)
			var square: Panel = Panel.new()
			square.name = "Cell_%d_%d" % [x, y]
			square.add_theme_stylebox_override("panel", box)
			square.position = _cell_rect(cell).position
			square.size = Vector2(cell_size, cell_size)
			square.mouse_filter = Control.MOUSE_FILTER_STOP
			square.gui_input.connect(_on_cell_input.bind(cell))
			square.mouse_entered.connect(_on_cell_entered.bind(cell))
			_cells.add_child(square)


func _cell_box() -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = CELL_BG
	box.border_color = CELL_BORDER
	box.set_border_width_all(CELL_BORDER_WIDTH)
	box.set_corner_radius_all(CELL_CORNER_RADIUS)
	return box


func _build_items() -> void:
	for instance: PlacedItem in inventory.placed:
		_items.add_child(_item_node(instance))


func _item_node(instance: PlacedItem) -> Control:
	var definition: ItemDefinition = ItemDefinition.find(definitions, instance.item_id)
	var offsets: Array[Vector2i] = instance.offsets()
	var held: bool = instance.instance_id == preview_ignore_id
	var wrapper: Control = Control.new()
	wrapper.name = "Item_%d" % instance.instance_id
	wrapper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrapper.position = _cell_rect(instance.origin).position
	wrapper.size = _footprint_size(offsets)
	for offset: Vector2i in offsets:
		wrapper.add_child(_item_tile(instance, definition, offset, held))
	var outline: ItemShapeIcon = _outline_of(
		definition, offsets, instance.instance_id == locked_instance_id, cell_size
	)
	if held:
		outline.modulate = Color(1.0, 1.0, 1.0, HELD_ALPHA)
	wrapper.add_child(outline)
	if not held:
		var pips: Control = _socket_pips(instance)
		if pips != null:
			wrapper.add_child(pips)
	return wrapper


func _item_tile(
	instance: PlacedItem, definition: ItemDefinition, offset: Vector2i, held: bool
) -> Control:
	var tile: Panel = Panel.new()
	tile.name = "%s%d_%d_%d" % [
		TILE_PREFIX, instance.instance_id, instance.origin.x + offset.x, instance.origin.y + offset.y
	]
	var rect: Rect2 = ItemShapeIcon.fill_rect(offset, cell_size, CELL_GAP)
	tile.position = rect.position
	tile.size = rect.size
	tile.add_theme_stylebox_override("panel", _fill_box(definition))
	tile.modulate = Color(1.0, 1.0, 1.0, HELD_ALPHA) if held else Color.WHITE
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE if held else Control.MOUSE_FILTER_STOP
	if not held:
		tile.tooltip_text = definition.display_name if definition != null else instance.item_id
		tile.set_meta(HudTooltipOverlay.TOOLTIP_BUILDER_META, _tooltip_content.bind(instance))
		tile.gui_input.connect(_on_item_input.bind(instance.instance_id))
		tile.mouse_entered.connect(_on_item_entered.bind(instance.instance_id))
	return tile


func _socket_pips(instance: PlacedItem) -> Control:
	if instance == null or inventory == null:
		return null
	var filled: Array[String] = []
	var filled_slots: Array[int] = []
	for slot: int in instance.socket_count():
		var stone: PlacedItem = inventory.find(instance.slot_at(slot))
		if stone != null:
			filled.append(stone.item_id)
			filled_slots.append(slot)
	if filled.is_empty():
		return null
	var pip_size: float = _pip_size(filled.size())
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "SocketPips"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", PIP_GAP)
	row.size = Vector2(_pip_width(filled.size(), pip_size), pip_size)
	row.position = (
		_cell_rect(_pip_corner(instance.offsets())).end
		- Vector2(PIP_MARGIN, PIP_MARGIN)
		- row.size
	)
	for index: int in filled.size():
		var slot: int = filled_slots[index]
		var pip: Panel = Panel.new()
		pip.name = "Pip_%d" % slot
		pip.custom_minimum_size = Vector2(pip_size, pip_size)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip.add_theme_stylebox_override(
			"panel", _pip_box(filled[index], slot == StoneEffect.SLOT_PRIMARY, pip_size)
		)
		row.add_child(pip)
	return row


# PIP: the occupied cell nearest the bottom-right; a footprint's corner is empty on an L or a T.
func _pip_corner(offsets: Array[Vector2i]) -> Vector2i:
	var corner: Vector2i = Vector2i.ZERO
	for offset: Vector2i in offsets:
		if offset.y > corner.y or (offset.y == corner.y and offset.x > corner.x):
			corner = offset
	return corner


# PIP: one pip's drawn size, shrunk from `PIP_SIZE` so a full row still fits a `MIN_CELL_SIZE` cell.
func _pip_size(count: int) -> float:
	var room: float = cell_size - PIP_MARGIN * 2.0 - float(maxi(count - 1, 0) * PIP_GAP)
	return minf(PIP_SIZE, maxf(room, 1.0) / float(maxi(count, 1)))


# PIP: the row's own width, which a Control outside a container never gets from its children.
func _pip_width(count: int, p_size: float) -> float:
	return float(count) * p_size + float(maxi(count - 1, 0) * PIP_GAP)


# PIP: the border thins with the pip, so a shrunk primary still shows its stone, not a white square.
func _pip_box(item_id: String, primary: bool, pip_size: float) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	var definition: ItemDefinition = ItemDefinition.find(definitions, item_id)
	box.bg_color = fill_of(definition)
	box.border_color = PIP_PRIMARY_BORDER if primary else border_of(definition)
	box.set_border_width_all(2 if primary and pip_size >= PIP_SIZE else 1)
	box.set_corner_radius_all(1)
	return box


func _tooltip_content(instance: PlacedItem) -> Control:
	if tooltip_guard.is_valid():
		var suppressed: Variant = tooltip_guard.call(instance.item_id, instance.instance_id)
		if suppressed == true:
			return null
	return InventoryTooltipBuilder.for_instance(definitions, inventory, instance)


func _refresh_preview() -> void:
	_clear(_preview)
	_preview_valid = true
	if inventory == null or preview_item_id.is_empty():
		return
	var definition: ItemDefinition = ItemDefinition.find(definitions, preview_item_id)
	if definition == null:
		return
	var offsets: Array[Vector2i] = definition.shape.rotated(preview_rotation).cells
	# DROP: an out-of-grid origin still marks its in-grid cells, so an edge drag reads refused.
	_preview_valid = preview_force_valid or inventory.can_place_offsets(
		offsets, _hover_cell, preview_ignore_id
	)
	var valid: bool = _preview_valid
	for offset: Vector2i in offsets:
		var cell: Vector2i = _hover_cell + offset
		if not inventory.is_inside(cell):
			continue
		var ghost: Panel = Panel.new()
		ghost.name = "Ghost_%d_%d" % [offset.x, offset.y]
		ghost.position = _cell_rect(cell).position
		ghost.size = Vector2(cell_size, cell_size)
		ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ghost.add_theme_stylebox_override("panel", _preview_box(valid))
		_preview.add_child(ghost)


func _cell_rect(cell: Vector2i) -> Rect2:
	var step: float = cell_size + CELL_GAP
	return Rect2(Vector2(float(cell.x) * step, float(cell.y) * step), Vector2(cell_size, cell_size))


func _footprint_size(offsets: Array[Vector2i]) -> Vector2:
	return _footprint_of(offsets, cell_size)


func _footprint_of(offsets: Array[Vector2i], p_cell_size: float) -> Vector2:
	var extent: Vector2i = Vector2i(1, 1)
	for offset: Vector2i in offsets:
		extent.x = maxi(extent.x, offset.x + 1)
		extent.y = maxi(extent.y, offset.y + 1)
	return Vector2(
		float(extent.x) * p_cell_size + float(extent.x - 1) * CELL_GAP,
		float(extent.y) * p_cell_size + float(extent.y - 1) * CELL_GAP
	)


func _grid_size() -> Vector2:
	return Vector2(
		float(inventory.width) * cell_size + float(inventory.width - 1) * CELL_GAP,
		float(inventory.height) * cell_size + float(inventory.height - 1) * CELL_GAP
	)


func _fill_box(definition: ItemDefinition) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = fill_of(definition)
	box.set_corner_radius_all(TILE_CORNER_RADIUS)
	return box


# EDGE: one outline stepped by the grid gap; drawn per tile it leaves a stub in the notch.
func _outline_of(
	definition: ItemDefinition, offsets: Array[Vector2i], locked: bool, p_cell_size: float
) -> ItemShapeIcon:
	var outline: ItemShapeIcon = ItemShapeIcon.new()
	outline.name = "ItemOutline"
	outline.cell_gap = CELL_GAP
	outline.outline_width = float(LOCK_BORDER_WIDTH if locked else TILE_BORDER_WIDTH)
	outline.setup(
		offsets, p_cell_size, Color(0.0, 0.0, 0.0, 0.0),
		LOCK_BORDER_COLOR if locked else border_of(definition), Vector2i.ZERO
	)
	outline.size = outline.custom_minimum_size
	return outline


func _preview_box(valid: bool) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = PREVIEW_OK if valid else PREVIEW_BAD
	box.border_color = box.bg_color.lightened(0.35)
	box.set_border_width_all(PREVIEW_BORDER_WIDTH)
	box.set_corner_radius_all(TILE_CORNER_RADIUS)
	return box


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


func _on_item_entered(instance_id: int) -> void:
	item_hovered.emit(instance_id)


func _on_item_input(event: InputEvent, instance_id: int) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or not click.pressed:
		return
	if click.button_index == MOUSE_BUTTON_LEFT:
		item_pressed.emit(instance_id)
	elif click.button_index == MOUSE_BUTTON_RIGHT:
		item_alt_pressed.emit(instance_id)
#endregion
