class_name InventoryPopup
extends Control
## The shared bag window: the grid, the stash of items that do not fit yet, and the crafting bench.
##
## Reading order matches the decision. The grid is what the squad actually gets, the stash is what
## is being wasted until it fits, and the bench says which recipes the parts on hand already pay
## for. A finished item is bigger than the components it eats, so the window is where the endgame
## packing problem is played: craft, then rearrange.
##
## Built in code like the pile viewer and the options window, so no `.tscn` is hand-edited for it.
## It calls down into `GameState` for every change (`move_inventory_item`, `stash_inventory_item`,
## `craft_inventory_item`) and emits `inventory_changed` so its owner can re-read the battle; it
## never touches the board itself.

#region Signals
## The window closed itself (its close button, a click on the backdrop or Escape).
signal closed()
## The bag changed, so the owner can re-read the run (the modifiers are already in sync).
signal inventory_changed()
#endregion

#region Constants
const PANEL_WIDTH: float = 880.0
const PANEL_HEIGHT: float = 560.0
## Screen space the panel keeps clear on every edge when the screen is smaller than it is.
const VIEWPORT_MARGIN: float = 16.0
const PADDING: int = 14
const ROW_SEPARATION: int = 8
const COLUMN_SEPARATION: int = 16
const CORNER_RADIUS: int = 0
const BORDER_WIDTH: int = 2
const BACKDROP_COLOR: Color = Color(0.0, 0.0, 0.0, 0.55)
## The palette the pile viewer and the debug palette share, so the three panels are one chrome.
const PANEL_BG: Color = DebugMenuPopup.PANEL_BG
const PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER
const TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR
const SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR
const READOUT_COLOR: Color = DebugMenuPopup.READOUT_COLOR
const TITLE_FONT_SIZE: int = 14
const HINT_FONT_SIZE: int = 12
const ROW_FONT_SIZE: int = 11
const CLOSE_BUTTON_SIZE: Vector2 = Vector2(28.0, 24.0)
const FADE_TIME: float = 0.12
## How wide the crafting column is; the grid keeps the rest.
const BENCH_WIDTH: float = 330.0

## Interface copy, from Data/Localization/ui_strings.json. The English source is the fallback
## until a translator fills the catalog in.
const KEY_TITLE: String = "ui.inventory.title"
const SOURCE_TITLE: String = "SHARED BAG"
const KEY_HINT: String = "ui.inventory.hint"
const SOURCE_HINT: String = "Placed items buff every ally. Stashed items grant nothing until they fit."
const KEY_IDLE: String = "ui.inventory.idle"
const SOURCE_IDLE: String = "Click an item to pick it up, or craft one below."
const KEY_HOLDING: String = "ui.inventory.holding"
const SOURCE_HOLDING: String = "Holding %s - click a cell to place it, R to rotate, Escape to let go."
const KEY_STASH: String = "ui.inventory.stash"
const SOURCE_STASH: String = "STASH (%d)"
const KEY_STASH_EMPTY: String = "ui.inventory.stash.empty"
const SOURCE_STASH_EMPTY: String = "Empty - every item is placed."
const KEY_CRAFT: String = "ui.inventory.craft"
const SOURCE_CRAFT: String = "CRAFTING"
const KEY_CRAFT_ACTION: String = "ui.inventory.craft.action"
const SOURCE_CRAFT_ACTION: String = "Craft"
const KEY_CRAFT_NEED: String = "ui.inventory.craft.need"
const SOURCE_CRAFT_NEED: String = "needs %s"
const KEY_CRAFTED: String = "ui.inventory.crafted"
const SOURCE_CRAFTED: String = "%s built - %s"
const KEY_CRAFTED_PLACED: String = "ui.inventory.crafted.placed"
const SOURCE_CRAFTED_PLACED: String = "placed in the bag"
const KEY_CRAFTED_STASHED: String = "ui.inventory.crafted.stashed"
const SOURCE_CRAFTED_STASHED: String = "no room yet, so it is in the stash"
const KEY_SUMMARY: String = "ui.inventory.summary"
const SOURCE_SUMMARY: String = "Squad bonus: %s"
const KEY_SUMMARY_EMPTY: String = "ui.inventory.summary.empty"
const SOURCE_SUMMARY_EMPTY: String = "Squad bonus: none - place an item."
const KEY_CELLS: String = "ui.inventory.cells"
const SOURCE_CELLS: String = "%d of %d cells used"
const KEY_CLOSE: String = "ui.inventory.close"
const SOURCE_CLOSE: String = "Close"

## What each modifier key is called in the summary strip, as `[key, english]` so the line reads
## in the player's language while the number stays the number the pipeline uses.
const STAT_LABELS: Dictionary = {
	"damage_dealt_flat": ["ui.inventory.stat.damage", "Damage"],
	"damage_dealt_multiplier": ["ui.inventory.stat.damage", "Damage"],
	"damage_taken_flat": ["ui.inventory.stat.damage_taken", "Damage taken"],
	"damage_taken_multiplier": ["ui.inventory.stat.damage_taken", "Damage taken"],
	"heal_flat": ["ui.inventory.stat.heal", "Healing"],
	"heal_multiplier": ["ui.inventory.stat.heal", "Healing"],
	"shield_flat": ["ui.inventory.stat.shield", "Shield"],
	"shield_multiplier": ["ui.inventory.stat.shield", "Shield"],
}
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
var canvas: InventoryGridCanvas
var stash_row: HBoxContainer
var craft_list: VBoxContainer
#endregion

#region Private Variables
var _backdrop: ColorRect
var _panel: PanelContainer
var _bench: VBoxContainer
var _held_instance_id: int = 0
var _held_rotation: int = 0
var _hover_cell: Vector2i = Vector2i(-1, -1)
var _stash_title: Label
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
	refresh()
	modulate = Color(1.0, 1.0, 1.0, 0.0)
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, AccessibilityProfile.motion_duration(FADE_TIME))


## Redraws the grid, the stash, the bench and the summary from the run's bag.
func refresh() -> void:
	if state == null:
		return
	canvas.setup(state.inventory, state.item_definitions())
	_refresh_stash()
	_refresh_bench()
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


func _build_header() -> Control:
	var header: HBoxContainer = HBoxContainer.new()
	header.name = "Header"
	header.add_theme_constant_override("separation", ROW_SEPARATION)

	var titles: VBoxContainer = VBoxContainer.new()
	titles.name = "Titles"
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 2)
	title_label = _label(_copy(KEY_TITLE, SOURCE_TITLE), TITLE_FONT_SIZE, TITLE_COLOR)
	hint_label = _label(_copy(KEY_HINT, SOURCE_HINT), HINT_FONT_SIZE, SECTION_COLOR)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	titles.add_child(title_label)
	titles.add_child(hint_label)
	header.add_child(titles)

	close_button = Button.new()
	close_button.name = "CloseButton"
	close_button.text = _copy(KEY_CLOSE, SOURCE_CLOSE)
	close_button.custom_minimum_size = CLOSE_BUTTON_SIZE
	close_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close_button.pressed.connect(_on_close_pressed)
	header.add_child(close_button)
	return header


func _build_body() -> Control:
	var body: HBoxContainer = HBoxContainer.new()
	body.name = "Body"
	body.add_theme_constant_override("separation", COLUMN_SEPARATION)
	body.add_child(_build_grid_column())
	body.add_child(_build_bench())
	return body


func _build_grid_column() -> Control:
	var column: VBoxContainer = VBoxContainer.new()
	column.name = "GridColumn"
	column.add_theme_constant_override("separation", ROW_SEPARATION)

	canvas = InventoryGridCanvas.new()
	canvas.name = "Grid"
	canvas.cell_pressed.connect(_on_cell_pressed)
	canvas.cell_hovered.connect(_on_cell_hovered)
	canvas.item_pressed.connect(_on_item_pressed)
	canvas.item_alt_pressed.connect(_on_item_alt_pressed)
	canvas.rotate_requested.connect(rotate_held)
	column.add_child(canvas)

	cells_label = _label("", ROW_FONT_SIZE, READOUT_COLOR)
	cells_label.name = "Cells"
	column.add_child(cells_label)

	var stash_title: Label = _label(_copy(KEY_STASH, SOURCE_STASH) % 0, ROW_FONT_SIZE, SECTION_COLOR)
	stash_title.name = "StashTitle"
	_stash_title = stash_title
	column.add_child(stash_title)

	stash_row = HBoxContainer.new()
	stash_row.name = "Stash"
	stash_row.add_theme_constant_override("separation", ROW_SEPARATION)
	column.add_child(stash_row)
	return column


func _build_bench() -> Control:
	_bench = VBoxContainer.new()
	_bench.name = "Bench"
	_bench.custom_minimum_size = Vector2(BENCH_WIDTH, 0.0)
	_bench.add_theme_constant_override("separation", ROW_SEPARATION)
	_bench.add_child(_label(_copy(KEY_CRAFT, SOURCE_CRAFT), ROW_FONT_SIZE, SECTION_COLOR))

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = "CraftScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	craft_list = VBoxContainer.new()
	craft_list.name = "CraftList"
	craft_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	craft_list.add_theme_constant_override("separation", ROW_SEPARATION)
	scroll.add_child(craft_list)
	_bench.add_child(scroll)

	summary_label = _label("", ROW_FONT_SIZE, READOUT_COLOR)
	summary_label.name = "Summary"
	summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bench.add_child(summary_label)
	return _bench


func _label(text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _panel_box() -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = PANEL_BG
	box.border_color = PANEL_BORDER
	box.set_border_width_all(BORDER_WIDTH)
	box.set_corner_radius_all(CORNER_RADIUS)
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


static func _copy(key: String, source: String) -> String:
	return TranslationLoader.translate_key(key, source)


func _refresh_stash() -> void:
	if stash_row == null or state == null:
		return
	_clear_children(stash_row)
	var stashed: Array[PlacedItem] = state.inventory.stash
	if _stash_title != null:
		_stash_title.text = _copy(KEY_STASH, SOURCE_STASH) % stashed.size()
	if stashed.is_empty():
		stash_row.add_child(_label(_copy(KEY_STASH_EMPTY, SOURCE_STASH_EMPTY), ROW_FONT_SIZE, SECTION_COLOR))
		return
	for instance: PlacedItem in stashed:
		var button: Button = Button.new()
		button.name = "StashItem_%d" % instance.instance_id
		button.text = _item_name(instance.item_id)
		button.add_theme_font_size_override("font_size", ROW_FONT_SIZE)
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.pressed.connect(_on_stash_pressed.bind(instance.instance_id))
		stash_row.add_child(button)


func _refresh_bench() -> void:
	if craft_list == null or state == null:
		return
	_clear_children(craft_list)
	var ids: Array = state.item_definitions().keys()
	ids.sort()
	for raw_id: Variant in ids:
		var definition: ItemDefinition = state.item_definition(str(raw_id))
		if definition == null or definition.recipe.is_empty():
			continue
		craft_list.add_child(_craft_row(definition))


func _craft_row(definition: ItemDefinition) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Craft_%s" % definition.item_id
	row.add_theme_constant_override("separation", ROW_SEPARATION)

	var text: VBoxContainer = VBoxContainer.new()
	text.name = "Text"
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 0)
	text.add_child(_label(definition.display_name, ROW_FONT_SIZE, READOUT_COLOR))
	var missing: PackedStringArray = state.inventory.missing_components(
		definition.item_id, state.item_definitions()
	)
	var requirement: String = _names(definition.recipe)
	if not missing.is_empty():
		requirement = _copy(KEY_CRAFT_NEED, SOURCE_CRAFT_NEED) % _names(missing)
	text.add_child(_label(requirement, ROW_FONT_SIZE, SECTION_COLOR))
	row.add_child(text)

	var button: Button = Button.new()
	button.name = "CraftButton_%s" % definition.item_id
	button.text = _copy(KEY_CRAFT_ACTION, SOURCE_CRAFT_ACTION)
	button.disabled = not missing.is_empty()
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(_on_craft_pressed.bind(definition.item_id))
	row.add_child(button)
	return row


func _refresh_summary() -> void:
	if summary_label == null or state == null:
		return
	var totals: Dictionary = state.inventory.totals(state.item_definitions())
	var keys: Array = totals.keys()
	keys.sort()
	var parts: PackedStringArray = PackedStringArray()
	for raw_key: Variant in keys:
		var key: String = str(raw_key)
		parts.append(_stat_text(key, totals[raw_key]))
	if parts.is_empty():
		summary_label.text = _copy(KEY_SUMMARY_EMPTY, SOURCE_SUMMARY_EMPTY)
	else:
		summary_label.text = _copy(KEY_SUMMARY, SOURCE_SUMMARY) % ", ".join(parts)
	if cells_label != null:
		var used: int = 0
		for instance: PlacedItem in state.inventory.placed:
			used += instance.offsets().size()
		cells_label.text = _copy(KEY_CELLS, SOURCE_CELLS) % [
			used, state.inventory.width * state.inventory.height
		]


func _refresh_hint() -> void:
	if hint_label == null:
		return
	if _held_instance_id <= 0 or state == null:
		hint_label.text = _copy(KEY_IDLE, SOURCE_IDLE)
		return
	var instance: PlacedItem = state.inventory.find(_held_instance_id)
	var item_id: String = instance.item_id if instance != null else ""
	hint_label.text = _copy(KEY_HOLDING, SOURCE_HOLDING) % _item_name(item_id)


func _stat_text(key: String, raw_amount: Variant) -> String:
	var labels: Array = STAT_LABELS.get(key, [])
	var name: String = key
	if labels.size() == 2:
		name = _copy(str(labels[0]), str(labels[1]))
	var amount: float = ModifierKeys.number(raw_amount)
	if key.ends_with(ModifierKeys.KEY_MULTIPLIER):
		return "%s ×%.2f" % [name, amount]
	return "%s +%d" % [name, roundi(amount)]


func _names(item_ids: PackedStringArray) -> String:
	var names: PackedStringArray = PackedStringArray()
	for item_id: String in item_ids:
		names.append(_item_name(item_id))
	return " + ".join(names)


func _item_name(item_id: String) -> String:
	var definition: ItemDefinition = state.item_definition(item_id) if state != null else null
	return definition.display_name if definition != null else item_id


func _hold(instance_id: int) -> void:
	if state == null:
		return
	var instance: PlacedItem = state.inventory.find(instance_id)
	if instance == null:
		return
	_held_instance_id = instance_id
	_held_rotation = instance.rotation
	canvas.preview_ignore_id = instance_id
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
	if hint_label == null:
		return
	var where: String = _copy(KEY_CRAFTED_STASHED, SOURCE_CRAFTED_STASHED)
	if crafted.is_placed():
		where = _copy(KEY_CRAFTED_PLACED, SOURCE_CRAFTED_PLACED)
	hint_label.text = _copy(KEY_CRAFTED, SOURCE_CRAFTED) % [_item_name(crafted.item_id), where]


func _clear_children(node: Node) -> void:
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


func _on_stash_pressed(instance_id: int) -> void:
	_hold(instance_id)


func _on_craft_pressed(recipe_id: String) -> void:
	if state == null:
		return
	var crafted: PlacedItem = state.craft_inventory_item(recipe_id)
	if crafted == null:
		return
	_let_go()
	_apply_change()
	_announce_craft(crafted)
#endregion
