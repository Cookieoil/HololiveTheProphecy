class_name InventoryInspector
extends PanelContainer
## The panel that explains one item: the item's own art and its footprint, its name, and the bare icons
## of the parts it is built from and of the numbers it moves.
##
## The art is at the top of the panel's left edge and the footprint at its right edge, so the two
## pictures of the item stand at the corners the eye already sweeps, and the words between them never
## move: hovering from a one-cell component to a four-cell idol leaves every line where it was.
##
## Split out of the bag window because the window already owns the grid, the stash and the gestures,
## and because this panel is the one place an item's *rules* are drawn. It reads the bag and never
## writes it.

#region Signals
## A socket was pressed. The window decides whether that fills it from the hand or empties it.
signal socket_pressed(slot: int)
## The player asked the panel to stop holding its item against hover changes.
signal unlock_requested()
## The player asked to hold the described item in place while a stone is socketed.
signal lock_requested(instance_id: int)
#endregion

#region Constants
## The well the panel sits in, and the floor its height is allowed to fall to. The floor is the tallest
## thing the panel ever draws - a picture, the numbers it moves, a description of up to five wrapped
## lines and the socket row - so hovering from one item to the next never reflows the bench underneath
## it. A socketed item's line is generated from its compiled mechanic and can run longer than the
## authored one, which is what the extra height is for.
const HEIGHT: float = 204.0
const PADDING: int = 10
## The gap between the item's footprint and the words beside it.
const COLUMN_GAP: int = 12
## The gap between the pieces of the title row: the name, the parts it is built from and the lock.
const TITLE_SEPARATION: int = 6
## The footprint is one size for every item: a one-cell component is drawn at the same cell size as a
## three-cell one, in a box every shape shares, so the words never reflow and two items never change
## the panel's own width.
const SHAPE_CELL: float = 14.0
const SHAPE_BOX: Vector2i = Vector2i(3, 3)
## The column the footprint sits in, at the panel's right edge: one width for every item, so the words
## start at the same x whichever item is described.
const SHAPE_WIDTH: float = 44.0
## The item's own art, on the left and bare: the panel is already the frame, so a box around the
## picture would only spend width the words need.
const ART_SIZE: Vector2 = Vector2(64.0, 64.0)
const NAME_FONT_SIZE: int = 13
const ROW_FONT_SIZE: int = 12
## A socket is a square the stone drops into, the same shape as a grid cell.
const SOCKET_SIZE: Vector2 = Vector2(26.0, 26.0)
const SOCKET_GAP: int = 6
const SOCKET_LABEL_FONT_SIZE: int = 10
const SOCKET_PRIMARY_BG: Color = Color(0.16, 0.22, 0.30, 1.0)
const SOCKET_SECONDARY_BG: Color = Color(0.12, 0.16, 0.22, 1.0)
const SOCKET_PRIMARY_BORDER: Color = Color(0.55, 0.80, 0.95, 0.95)
const SOCKET_SECONDARY_BORDER: Color = Color(0.34, 0.44, 0.56, 0.95)
const SOCKET_BORDER_WIDTH: int = 2
## The lock button's fixed width: a translated lock label trims with an ellipsis (the full word
## stays in its tooltip) instead of widening the title row and pushing the panel off-screen.
const LOCK_BUTTON_WIDTH: float = 88.0

const KEY_EMPTY: String = "ui.inventory.inspect.empty"
const SOURCE_EMPTY: String = "Point at an item - in the inventory, the stash or the bench - to read what it does."
const KEY_ENEMIES: String = "ui.inventory.scope.enemies"
const SOURCE_ENEMIES: String = "Enemies"
const KEY_LOCKED: String = "ui.inventory.inspector.locked"
const SOURCE_LOCKED: String = "LOCKED"
const KEY_LOCK: String = "ui.inventory.inspector.lock"
const SOURCE_LOCK: String = "Lock"
const KEY_UNLOCK: String = "ui.inventory.inspector.unlock"
const SOURCE_UNLOCK: String = "Unlock"
#endregion

#region Public Variables
## The run whose bag is being read. Set by `setup`.
var state: GameState
## The name the panel draws, so tooling can read back what an inspection produced.
var name_label: Label
## The button that releases a locked item, so tooling can press the real one.
var lock_button: Button
#endregion

#region Private Variables
var _shape: VBoxContainer
var _icon: ItemShapeIcon
var _art: TextureRect
var _scroll: ScrollContainer
var _recipe_icons: HBoxContainer
var _title: HBoxContainer
var _description: Label
var _stats_row: Control
var _sockets: HBoxContainer
var _empty: Label
var _lock_badge: Label
var _item_id: String = ""
var _instance_id: int = 0
var _locked: bool = false
var _frame_width: float = 0.0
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


## Describes `item_id`, reading the instance `instance_id` when one is named.
func inspect(item_id: String, instance_id: int = 0) -> void:
	if _item_id == item_id and _instance_id == instance_id:
		return
	_item_id = item_id
	_instance_id = instance_id
	if _scroll != null:
		_scroll.scroll_vertical = 0
	refresh()


## The item currently described, or an empty id while the prompt is showing.
func inspected_item_id() -> String:
	return _item_id


## The instance the panel is reading, or 0 while it describes a definition alone.
func inspected_instance_id() -> int:
	return _instance_id


## Holds the described item in place while a stone is socketed into it: the panel keeps the item, and
## says so, instead of following the pointer away on the next hover.
func set_locked(locked: bool) -> void:
	if _locked == locked:
		return
	_locked = locked
	add_theme_stylebox_override(
		"panel",
		InventoryChrome.locked_well_box(PADDING) if locked
		else InventoryChrome.well_box(PADDING, 0, 1)
	)
	refresh()


## True while the panel is holding its item against hover changes.
func is_locked() -> bool:
	return _locked


## Tells the panel how wide the column it sits in is. The fit is the one bound a long name cannot
## talk its way past: the name's own minimum width feeds the panel's, so a panel shaped only by the
## row it drew could never shrink back once that name was long.
func set_frame_width(width: float) -> void:
	_frame_width = maxf(width, 0.0)
	_fit_title()


## Redraws every line from the bag as it stands. Cheap enough to run on every change: it rebuilds
## small rows, never the bag.
func refresh() -> void:
	if name_label == null or not is_inside_tree():
		return
	var definitions: Dictionary = state.item_definitions() if state != null else {}
	var definition: ItemDefinition = ItemDefinition.find(definitions, _item_id)
	var known: bool = definition != null
	var built_from: bool = known and not definition.recipe.is_empty()
	var stones: Array[ItemDefinition] = []
	if known:
		stones = _stones_of(definitions)
	var numbers: Dictionary = {}
	var effect: String = ""
	if known:
		numbers = StoneEffect.effective_modifiers(definition, stones, _bank_of())
		effect = InventoryItemVisuals.effect_text(definition, stones)
	_shape.visible = known
	_art.visible = known
	name_label.visible = known
	_recipe_icons.visible = built_from
	_description.visible = known and not effect.is_empty()
	_stats_row.visible = known and not numbers.is_empty()
	_sockets.visible = known and definition.has_stone_slots()
	_empty.visible = not known
	_lock_badge.visible = known and _locked
	lock_button.visible = known and _instance_id > 0 and definition.has_stone_slots()
	lock_button.text = InventoryItemVisuals.copy(
		KEY_UNLOCK if _locked else KEY_LOCK, SOURCE_UNLOCK if _locked else SOURCE_LOCK
	)
	lock_button.tooltip_text = lock_button.text
	if not known:
		_swap(_stats_row, InventoryItemVisuals.stat_row({}))
		_clear(_recipe_icons)
		_clear(_sockets)
		_icon.setup([], SHAPE_CELL, InventoryChrome.WELL_BG, InventoryChrome.WELL_BORDER, SHAPE_BOX)
		_fit_title()
		return
	name_label.text = definition.display_name
	name_label.tooltip_text = definition.display_name
	_description.text = effect
	_art.texture = InventoryItemVisuals.tier_art(definition)
	_art.modulate = InventoryItemVisuals.tier_art_tint(definition)
	_icon.setup(
		definition.shape.cells, SHAPE_CELL,
		InventoryItemVisuals.fill_for(definitions, definition.item_id),
		InventoryGridCanvas.border_of(definition), SHAPE_BOX
	)
	_swap(_stats_row, _stat_row_of(definition, numbers))
	_swap(_recipe_icons, InventoryItemVisuals.recipe_icon_row(definitions, definition.recipe))
	_refresh_sockets(definition, stones)
	_fit_title()


## The socket button of one slot, so tooling can press the real one instead of calling the handler.
func socket_button(slot: int) -> Button:
	if _sockets == null:
		return null
	return _sockets.get_node_or_null("Socket_%d" % slot) as Button


## The slot whose socket button contains `point`, or -1. Read by the window when a carried stone is
## let go over the panel, so a drop on a socket fills that socket instead of being handed to the
## cells (or to nothing) behind it. A socket scrolled out of the panel's view is not a target: the
## scroll clips it, so its rect is not on screen even while the button reports itself visible.
func socket_at(point: Vector2) -> int:
	if _sockets == null or not _sockets.is_visible_in_tree() or _instance_id <= 0:
		return -1
	if _scroll != null and not _scroll.get_global_rect().has_point(point):
		return -1
	for slot: int in _sockets.get_child_count():
		var button: Control = _sockets.get_child(slot) as Control
		if button != null and button.get_global_rect().has_point(point):
			return slot
	return -1


#endregion

#region Private Methods
func _build() -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "InspectorRow"
	row.add_theme_constant_override("separation", COLUMN_GAP)
	add_child(row)

	_art = TextureRect.new()
	_art.name = "InspectorArt"
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_art.custom_minimum_size = ART_SIZE
	_art.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_art.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_art)

	var body: VBoxContainer = VBoxContainer.new()
	body.name = "InspectorBody"
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 4)
	row.add_child(body)
	body.add_child(_build_title())
	_scroll = ScrollContainer.new()
	_scroll.name = "InspectorScroll"
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(_scroll)
	var middle: VBoxContainer = VBoxContainer.new()
	middle.name = "InspectorMiddle"
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation", 4)
	_scroll.add_child(middle)
	_stats_row = InventoryItemVisuals.stat_row({})
	_stats_row.name = "InspectorStats"
	middle.add_child(_stats_row)
	_description = InventoryItemVisuals.wrapped_label(
		"", ROW_FONT_SIZE, InventoryItemVisuals.MUTED_COLOR, "InspectorDescription"
	)
	middle.add_child(_description)
	_sockets = HBoxContainer.new()
	_sockets.name = "InspectorSockets"
	_sockets.add_theme_constant_override("separation", SOCKET_GAP)
	middle.add_child(_sockets)
	_empty = InventoryItemVisuals.wrapped_label(
		InventoryItemVisuals.copy(KEY_EMPTY, SOURCE_EMPTY), ROW_FONT_SIZE,
		InventoryItemVisuals.MUTED_COLOR, "InspectorEmpty"
	)
	middle.add_child(_empty)
	_shape = VBoxContainer.new()
	_shape.name = "InspectorShape"
	_shape.custom_minimum_size = Vector2(SHAPE_WIDTH, 0.0)
	_shape.size_flags_horizontal = Control.SIZE_SHRINK_END
	_shape.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(_shape)
	_icon = ItemShapeIcon.new()
	_icon.name = "InspectorIcon"
	_icon.size_flags_horizontal = Control.SIZE_SHRINK_END
	_icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_shape.add_child(_icon)


func _build_title() -> HBoxContainer:
	var title: HBoxContainer = HBoxContainer.new()
	title.name = "InspectorTitle"
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_theme_constant_override("separation", TITLE_SEPARATION)
	title.resized.connect(_fit_title)
	_title = title
	name_label = InventoryItemVisuals.label("", NAME_FONT_SIZE, InventoryItemVisuals.READOUT_COLOR)
	name_label.name = "InspectorName"
	name_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.mouse_filter = Control.MOUSE_FILTER_PASS
	title.add_child(name_label)
	_recipe_icons = HBoxContainer.new()
	_recipe_icons.name = "InspectorRecipeIcons"
	_recipe_icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_child(_recipe_icons)
	var spacer: Control = Control.new()
	spacer.name = "InspectorTitleSpacer"
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_child(spacer)
	_lock_badge = InventoryItemVisuals.label(
		InventoryItemVisuals.copy(KEY_LOCKED, SOURCE_LOCKED), SOCKET_LABEL_FONT_SIZE,
		InventoryChrome.LOCK_ACCENT
	)
	_lock_badge.name = "InspectorLockedBadge"
	title.add_child(_lock_badge)
	lock_button = Button.new()
	lock_button.name = "InspectorUnlockButton"
	lock_button.text = InventoryItemVisuals.copy(KEY_UNLOCK, SOURCE_UNLOCK)
	lock_button.custom_minimum_size = Vector2(LOCK_BUTTON_WIDTH, 0.0)
	lock_button.clip_text = true
	lock_button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lock_button.focus_mode = Control.FOCUS_NONE
	lock_button.add_theme_font_size_override("font_size", SOCKET_LABEL_FONT_SIZE)
	lock_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	lock_button.pressed.connect(_on_lock_pressed)
	title.add_child(lock_button)
	return title


func _stones_of(definitions: Dictionary) -> Array[ItemDefinition]:
	if state == null or _instance_id <= 0:
		return []
	var instance: PlacedItem = state.inventory.find(_instance_id)
	if instance == null:
		return []
	return state.inventory.socketed_definitions(instance, definitions)


func _bank_of() -> Dictionary:
	if state == null or _instance_id <= 0:
		return {}
	var instance: PlacedItem = state.inventory.find(_instance_id)
	if instance == null:
		return {}
	return instance.socket_gain


func _stat_row_of(definition: ItemDefinition, numbers: Dictionary) -> Control:
	var row: Control = InventoryItemVisuals.stat_row(numbers)
	if definition.scope != ItemDefinition.SCOPE_ENEMIES:
		return row
	var caption: Label = InventoryItemVisuals.label(
		InventoryItemVisuals.copy(KEY_ENEMIES, SOURCE_ENEMIES), ROW_FONT_SIZE,
		InventoryItemVisuals.MUTED_COLOR
	)
	caption.name = "InspectorStatsScope"
	row.add_child(caption)
	row.move_child(caption, 0)
	return row


func _refresh_sockets(definition: ItemDefinition, stones: Array[ItemDefinition]) -> void:
	_clear(_sockets)
	for slot: int in definition.stone_slots:
		_sockets.add_child(
			_socket_button(definition, slot, StoneEffect.stone_at(stones, slot), _instance_id > 0)
		)


func _socket_button(
	definition: ItemDefinition, slot: int, stone: ItemDefinition, interactive: bool
) -> Button:
	var primary: bool = slot == StoneEffect.SLOT_PRIMARY
	var button: Button = Button.new()
	button.name = "Socket_%d" % slot
	button.custom_minimum_size = SOCKET_SIZE
	button.focus_mode = Control.FOCUS_NONE
	button.expand_icon = true
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var rest: StyleBoxFlat = _socket_box(primary, false)
	var glow: StyleBoxFlat = _socket_box(primary, true)
	for state_name: String in ["normal", "disabled"]:
		button.add_theme_stylebox_override(state_name, rest)
	for state_name: String in ["hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state_name, glow)
	button.pressed.connect(_on_socket_pressed.bind(slot))
	var role: String = StoneText.role_label(slot)
	if not interactive:
		button.disabled = true
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if stone == null:
		button.text = "+"
		if interactive:
			button.tooltip_text = "%s\n%s" % [
				role,
				InventoryItemVisuals.copy(StoneText.KEY_SOCKET_FILL, StoneText.SOURCE_SOCKET_FILL)
			]
		else:
			button.tooltip_text = role
		return button
	button.icon = InventoryItemVisuals.tier_art(stone)
	button.tooltip_text = "%s\n%s\n%s" % [
		role, stone.display_name, StoneText.describe_socket(definition, stone, primary, slot)
	]
	return button



func _socket_box(primary: bool, lit: bool) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = SOCKET_PRIMARY_BG if primary else SOCKET_SECONDARY_BG
	box.border_color = SOCKET_PRIMARY_BORDER if primary else SOCKET_SECONDARY_BORDER
	if lit:
		box.bg_color = box.bg_color.lightened(0.10)
		box.border_color = box.border_color.lightened(0.25)
	box.set_border_width_all(SOCKET_BORDER_WIDTH)
	box.set_corner_radius_all(0)
	return box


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


# NAME: the label hugs its text and trims with an ellipsis only when the row leaves it less room.
func _fit_title() -> void:
	if name_label == null or _title == null or _frame_width <= 0.0:
		return
	var taken: float = 0.0
	var gaps: int = 1
	for part: Control in [_recipe_icons, _lock_badge, lock_button]:
		if part != null and part.visible:
			taken += part.get_combined_minimum_size().x
			gaps += 1
	var separations: float = float(TITLE_SEPARATION) * float(gaps)
	# CHROME: measured off the drawn row, so art, footprint, padding and border need no second copy.
	var chrome: float = maxf(size.x - _title.size.x, 0.0)
	var body_w: float = _frame_width - chrome
	if _title.size.x > 0.0:
		body_w = minf(body_w, _title.size.x)
	var room: float = maxf(0.0, body_w - taken - separations)
	name_label.custom_minimum_size.x = minf(ceilf(_name_width(name_label.text)), room)


func _name_width(text: String) -> float:
	var font: Font = name_label.get_theme_font("font")
	if font == null:
		return 0.0
	return font.get_string_size(
		text, HORIZONTAL_ALIGNMENT_LEFT, -1, name_label.get_theme_font_size("font_size")
	).x
#endregion

#region Signal Handlers
func _on_socket_pressed(slot: int) -> void:
	socket_pressed.emit(slot)


func _on_lock_pressed() -> void:
	if _locked:
		unlock_requested.emit()
		return
	lock_requested.emit(_instance_id)
#endregion
