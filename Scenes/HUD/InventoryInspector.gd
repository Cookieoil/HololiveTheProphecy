class_name InventoryInspector
extends PanelContainer
## The panel that explains one item: its footprint and the item's own art, its name, the bare icons of
## the parts it is built from, the bare icons of the numbers it moves, the proc it resolves with its
## stones folded in, and the stone sockets it offers.
##
## The footprint is at the top of the panel's left edge and the art at its right edge, so the two
## pictures of the item stand at the corners the eye already sweeps, and the words between them never
## move: hovering from a one-cell component to a four-cell idol leaves every line where it was.
##
## Split out of the bag window because the window already owns the grid, the stash and the gestures,
## and because this panel is the one place an item's *rules* are drawn: what a component becomes in a
## recipe, what a socketed stone did to the proc, and which stone sits in which slot. It reads the bag
## and never writes it - a socket click is `socket_pressed`, and the window is what calls down into
## `GameState`.

#region Signals
## The player pressed stone slot `slot`. Nothing has moved yet.
signal socket_pressed(slot: int)
#endregion

#region Constants
## The well the panel sits in, and the floor its height is allowed to fall to. The floor is the tallest
## thing the panel ever draws - a description, the stat row, the sockets and a two-line proc - so
## hovering from one item to the next never reflows the bench underneath it.
const HEIGHT: float = 184.0
const PADDING: int = 10
## The gap between the item's footprint and the words beside it.
const COLUMN_GAP: int = 12
## The column on the left is the item's footprint, and it is one size for every item: a one-cell
## component is drawn at the same cell size as a three-cell one, in a box every shape shares, so the
## words start at the same x and two items never change the panel's own width.
const SHAPE_CELL: float = 14.0
const SHAPE_BOX: Vector2i = Vector2i(3, 3)
## Left-aligned with the name above it, so the footprint reads as the item's picture beside the
## item's words rather than as a separate badge.
const SHAPE_WIDTH: float = 44.0
## The item's own art, on the right and bare: the panel is already the frame, so a box around the
## picture would only spend width the words need.
const ART_SIZE: Vector2 = Vector2(64.0, 64.0)
## One stone socket's square. Big enough to take a click, small enough that two fit beside the text.
const SOCKET_SIZE: Vector2 = Vector2(30.0, 30.0)
const SOCKET_GAP: int = 6
const NAME_FONT_SIZE: int = 13
const ROW_FONT_SIZE: int = 12
const SMALL_FONT_SIZE: int = 11
## The primary slot carries the stone's whole effect and every later slot only adds a smaller amount,
## so the first one is drawn white against the muted rest: the difference is real and the panel is the
## only place a player can see it before spending the stone.
const SOCKET_PRIMARY_BG: Color = Color(0.13, 0.21, 0.26, 1.0)
const SOCKET_PRIMARY_BORDER: Color = Color.WHITE
const SOCKET_PRIMARY_WIDTH: int = 2
const SOCKET_SECONDARY_BG: Color = InventoryChrome.WELL_BG
const SOCKET_SECONDARY_BORDER: Color = InventoryChrome.WELL_BORDER
const SOCKET_SECONDARY_WIDTH: int = 1

const KEY_EMPTY: String = "ui.inventory.inspect.empty"
const SOURCE_EMPTY: String = "Point at an item - in the inventory, the stash or the bench - to read what it does."
const KEY_SOCKET_PRIMARY: String = "ui.inventory.stone.primary"
const SOURCE_SOCKET_PRIMARY: String = "Primary stone slot - the full effect"
const KEY_SOCKET_SECONDARY: String = "ui.inventory.stone.secondary"
const SOURCE_SOCKET_SECONDARY: String = "Secondary stone slot - adds on top of the primary, at a smaller amount"
#endregion

#region Public Variables
## The run whose bag is being read. Set by `setup`.
var state: GameState
## The name the panel draws, so tooling can read back what an inspection produced.
var name_label: Label
#endregion

#region Private Variables
var _shape: VBoxContainer
var _icon: ItemShapeIcon
var _art: TextureRect
var _recipe_icons: HBoxContainer
var _description: Label
var _stats_row: Control
var _proc_label: Label
var _sockets: HBoxContainer
var _recipe_line: Label
var _empty: Label
var _item_id: String = ""
var _instance_id: int = 0
#endregion

#region Lifecycle Methods
func _init() -> void:
	name = "InventoryInspector"
	custom_minimum_size = Vector2(0.0, HEIGHT)
	clip_contents = true
	add_theme_stylebox_override("panel", InventoryChrome.well_box(PADDING, 0, 1))
	_build()


func _ready() -> void:
	refresh()
#endregion

#region Public Methods
## Binds the panel to `run` and redraws whatever it was describing.
func setup(run: GameState) -> void:
	state = run
	refresh()


## Describes `item_id`, and reads the stones socketed into `instance_id` when one is named.
func inspect(item_id: String, instance_id: int = 0) -> void:
	if _item_id == item_id and _instance_id == instance_id:
		return
	_item_id = item_id
	_instance_id = instance_id
	refresh()


## The item currently described, or an empty id while the prompt is showing.
func inspected_item_id() -> String:
	return _item_id


## The instance whose stones the panel is reading, or 0 while it describes a definition alone.
func inspected_instance_id() -> int:
	return _instance_id


## The stone socket of `slot`, so tooling can press the real one.
func socket_button(slot: int) -> Button:
	if _sockets == null:
		return null
	return _sockets.get_node_or_null("Socket_%d" % slot) as Button


## How many stone sockets the described item offers, or 0 while nothing is described.
func socket_count() -> int:
	return _sockets.get_child_count() if _sockets != null else 0



#region Private Methods
func _build() -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "InspectorRow"
	row.add_theme_constant_override("separation", COLUMN_GAP)
	add_child(row)

	# The footprint is the item's picture, on the left and aligned with the name: it is the one thing
	# a player packing the bag has to read off the panel, and it needs no frame around it.
	_shape = VBoxContainer.new()
	_shape.name = "InspectorShape"
	_shape.custom_minimum_size = Vector2(SHAPE_WIDTH, 0.0)
	_shape.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_shape.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(_shape)
	_icon = ItemShapeIcon.new()
	_icon.name = "InspectorIcon"
	_icon.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_shape.add_child(_icon)

	var body: VBoxContainer = VBoxContainer.new()
	body.name = "InspectorBody"
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 4)
	row.add_child(body)
	# The name and the parts it is built from share one line, the shape a card's own item row wears:
	# the parts are bare icons, and a hover names each one.
	var title: HBoxContainer = HBoxContainer.new()
	title.name = "InspectorTitle"
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_theme_constant_override("separation", 6)
	body.add_child(title)
	name_label = InventoryItemVisuals.label("", NAME_FONT_SIZE, InventoryItemVisuals.READOUT_COLOR)
	name_label.name = "InspectorName"
	title.add_child(name_label)
	_recipe_icons = HBoxContainer.new()
	_recipe_icons.name = "InspectorRecipeIcons"
	_recipe_icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_child(_recipe_icons)
	_description = InventoryItemVisuals.wrapped_label(
		"", ROW_FONT_SIZE, InventoryItemVisuals.MUTED_COLOR, "InspectorDescription"
	)
	body.add_child(_description)
	_stats_row = InventoryItemVisuals.stat_icon_row({})
	_stats_row.name = "InspectorStats"
	body.add_child(_stats_row)
	# The sockets sit directly under the numbers the item moves: they are the same readout continued -
	# what the item does, then what can be done to it.
	_sockets = HBoxContainer.new()
	_sockets.name = "InspectorSockets"
	_sockets.add_theme_constant_override("separation", SOCKET_GAP)
	_sockets.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	body.add_child(_sockets)
	_proc_label = InventoryItemVisuals.wrapped_label(
		"", ROW_FONT_SIZE, InventoryItemVisuals.TITLE_COLOR, "InspectorProc"
	)
	body.add_child(_proc_label)
	_recipe_line = InventoryItemVisuals.wrapped_label(
		"", SMALL_FONT_SIZE, InventoryItemVisuals.MUTED_COLOR, "InspectorRecipe"
	)
	body.add_child(_recipe_line)
	_empty = InventoryItemVisuals.wrapped_label(
		InventoryItemVisuals.copy(KEY_EMPTY, SOURCE_EMPTY), ROW_FONT_SIZE,
		InventoryItemVisuals.MUTED_COLOR, "InspectorEmpty"
	)
	body.add_child(_empty)
	# The item's own art, on the far right and outside the words: it is what the thing looks like, and
	# the panel it sits in is the only frame it gets.
	_art = TextureRect.new()
	_art.name = "InspectorArt"
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_art.custom_minimum_size = ART_SIZE
	_art.size_flags_horizontal = Control.SIZE_SHRINK_END
	_art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# The art is a picture, not a target: a control that took the pointer would starve the sockets.
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_art)
#endregion



#region Public Methods
## Redraws every line from the bag as it stands. Cheap enough to run on every change: it rebuilds
## small rows, never the bag.
func refresh() -> void:
	if name_label == null or not is_inside_tree():
		return
	var definitions: Dictionary = state.item_definitions() if state != null else {}
	var definition: ItemDefinition = ItemDefinition.find(definitions, _item_id)
	var stones: Array[PlacedItem] = _stones_of()
	var known: bool = definition != null
	var built_from: bool = known and not definition.recipe.is_empty()
	# The recipe is read by the bare icons beside the name, so the line only carries the inverse
	# relation: which items eat this one.
	var used_in: String = ""
	if known and not built_from:
		used_in = InventoryItemVisuals.recipe_text(definitions, definition)
	var proc: String = ""
	if known:
		proc = InventoryItemVisuals.proc_text(definitions, definition, stones)
	_shape.visible = known
	_art.visible = known
	name_label.visible = known
	_recipe_icons.visible = built_from
	_description.visible = known and not definition.description.is_empty()
	_stats_row.visible = known and definition.has_modifiers()
	_proc_label.visible = not proc.is_empty()
	_sockets.visible = known and definition.is_socketable()
	_recipe_line.visible = not used_in.is_empty()
	_empty.visible = not known
	_recipe_line.text = used_in
	_proc_label.text = proc
	if not known:
		_swap(_stats_row, InventoryItemVisuals.stat_icon_row({}))
		_clear(_recipe_icons)
		_clear(_sockets)
		_icon.setup([], SHAPE_CELL, InventoryChrome.WELL_BG, InventoryChrome.WELL_BORDER, SHAPE_BOX)
		return
	name_label.text = definition.display_name
	_description.text = definition.description
	_art.texture = InventoryItemVisuals.tier_art(definition)
	_icon.setup(
		definition.shape.cells, SHAPE_CELL,
		InventoryItemVisuals.fill_for(definitions, definition.item_id),
		InventoryGridCanvas.ITEM_BORDER, SHAPE_BOX
	)
	_swap(_stats_row, InventoryItemVisuals.stat_icon_row(definition.modifiers))
	_swap(_recipe_icons, InventoryItemVisuals.recipe_icon_row(definitions, definition.recipe))
	_refresh_sockets(definition, stones)
#endregion



#region Private Methods
# The stones in the described instance, in slot order. Empty while the panel describes a definition
# alone - a bench recipe has no instance yet, so it has nothing socketed.
func _stones_of() -> Array[PlacedItem]:
	if state == null or _instance_id <= 0:
		return []
	var instance: PlacedItem = state.inventory.find(_instance_id)
	return instance.socketed if instance != null else []


# One button per stone slot, in slot order. A held stone goes into the slot on a click and the stone
# already there hands itself back to the stash, so swapping is the same gesture as filling.
func _refresh_sockets(definition: ItemDefinition, stones: Array[PlacedItem]) -> void:
	_clear(_sockets)
	for slot: int in definition.stone_slots:
		_sockets.add_child(_socket_button(slot, stones))


func _socket_button(slot: int, stones: Array[PlacedItem]) -> Button:
	var stone: PlacedItem = _stone_at(stones, slot)
	var primary: bool = slot == 0
	var key: String = KEY_SOCKET_PRIMARY if primary else KEY_SOCKET_SECONDARY
	var source: String = SOURCE_SOCKET_PRIMARY if primary else SOURCE_SOCKET_SECONDARY
	var button: Button = Button.new()
	button.name = "Socket_%d" % slot
	button.custom_minimum_size = SOCKET_SIZE
	button.focus_mode = Control.FOCUS_NONE
	button.expand_icon = true
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	# A square with no rounded corner, in the same shape as a grid slot: a socket is a cell the stone
	# goes into, and the first one is drawn lit because it is the one that carries the full effect.
	var rest: StyleBoxFlat = _socket_box(primary, false)
	var glow: StyleBoxFlat = _socket_box(primary, true)
	for state_name: String in ["normal", "disabled"]:
		button.add_theme_stylebox_override(state_name, rest)
	for state_name: String in ["hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state_name, glow)
	button.pressed.connect(_on_socket_pressed.bind(slot))
	if stone == null:
		button.text = "+"
		button.tooltip_text = InventoryItemVisuals.copy(key, source)
		return button
	button.icon = InventoryItemVisuals.tier_art(state.item_definition(stone.item_id))
	button.tooltip_text = InventoryItemVisuals.item_name(state.item_definitions(), stone.item_id)
	return button


func _socket_box(primary: bool, lit: bool) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = SOCKET_PRIMARY_BG if primary else SOCKET_SECONDARY_BG
	box.border_color = SOCKET_PRIMARY_BORDER if primary else SOCKET_SECONDARY_BORDER
	if lit:
		box.bg_color = box.bg_color.lightened(0.10)
		box.border_color = box.border_color.lightened(0.25)
	box.set_border_width_all(SOCKET_PRIMARY_WIDTH if primary else SOCKET_SECONDARY_WIDTH)
	box.set_corner_radius_all(0)
	return box


func _stone_at(stones: Array[PlacedItem], slot: int) -> PlacedItem:
	if slot < 0 or slot >= stones.size():
		return null
	return stones[slot]


# Repaints a row that is one child: the new content is moved in child by child so the row keeps its
# place in the panel, and the wrapper the factory returned is dropped.
func _swap(row: Control, content: Control) -> void:
	if row == null or content == null:
		return
	_clear(row)
	for child: Node in content.get_children():
		content.remove_child(child)
		row.add_child(child)
	content.queue_free()


func _clear(node: Node) -> void:
	if node == null:
		return
	for child: Node in node.get_children():
		node.remove_child(child)
		child.queue_free()
#endregion


#region Signal Handlers
func _on_socket_pressed(slot: int) -> void:
	socket_pressed.emit(slot)
#endregion


## The proc sentence on screen, as a player reads it.
func proc_text() -> String:
	return _proc_label.text if _proc_label != null else ""
#endregion
