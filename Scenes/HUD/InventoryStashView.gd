class_name InventoryStashView
extends PanelContainer
## The stash tray: the items the bag has no room for yet, where they grant nothing until they fit.
##
## Split out of the bag window because the tray is the one surface the window both *draws* and
## *drops onto*: a piece dragged off the grid has to be able to land here, and a landing needs a
## preview of what is about to appear. That is a target with a state, which is a control's job.
##
## Read-only towards the run, like every other view in this UI: a press on a chip is
## `instance_pressed`, a press or a release on the tray is `drop_pressed` / `drop_released`, and the
## window is what calls down into `GameState`.

#region Signals
## The player pressed the chip of a stashed item, so the window can pick it up.
signal instance_pressed(instance_id: int)
## The pointer entered a chip, so the window can describe it.
signal instance_hovered(instance_id: int)
## The player pressed the tray itself while holding an item, the click that parks it.
signal drop_pressed()
## The player released over the tray, which is how a dragged piece is dropped into it.
signal drop_released()
#endregion

#region Constants
const CHIP_HEIGHT: float = 40.0
const CHIP_CELL: float = 8.0
const CHIP_GAP: int = 6
const CHIP_PAD_H: float = 8.0
const CHIP_PAD_V: float = 5.0
const ROW_FONT_SIZE: int = 12
const BORDER_WIDTH: int = 1
const CORNER_RADIUS: int = 0
const PAD: int = 8
const MIN_HEIGHT: float = 130.0
## The tray lights up while a piece is over it: the one surface in the window that takes a *drag*
## has to say so before the player lets go, or the drop is a guess.
const DROP_BORDER: Color = InventoryItemVisuals.OK_COLOR
const DROP_WIDTH: int = 2
## What the chip that is about to appear is drawn at: enough to read, plainly not there yet.
const PREVIEW_ALPHA: float = 0.45

const KEY_EMPTY: String = "ui.inventory.stash.empty"
const SOURCE_EMPTY: String = "Empty - every item is placed."
#endregion

#region Public Variables
## The run whose stash is drawn. Set by `setup`.
var state: GameState
#endregion

#region Private Variables
var _scroll: ScrollContainer
var _row: HFlowContainer
var _preview: Control = null
var _drop_item_id: String = ""
#endregion

#region Lifecycle Methods
func _init() -> void:
	name = "StashWell"
	custom_minimum_size = Vector2(0.0, MIN_HEIGHT)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", _well_box(false))
	gui_input.connect(_on_well_input)

	_scroll = ScrollContainer.new()
	_scroll.name = "StashScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# The tray's own clicks have to reach the panel wherever the pointer lands inside it: the scroll
	# takes the hit for most of the well, and a drop that landed in the scroll's dead space would be a
	# drop the window never heard about.
	_scroll.gui_input.connect(_on_well_input)
	add_child(_scroll)
	_row = HFlowContainer.new()
	_row.name = "Stash"
	_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_row.add_theme_constant_override("h_separation", CHIP_GAP)
	_row.add_theme_constant_override("v_separation", CHIP_GAP)
	_row.gui_input.connect(_on_well_input)
	_scroll.add_child(_row)
#endregion

#region Public Methods
## Binds the tray to `run` and draws its chips.
func setup(run: GameState) -> void:
	state = run
	refresh()


## Redraws every chip from the run's stash, keeping whatever drop preview is up.
func refresh() -> void:
	_clear_row()
	if state == null:
		return
	if state.inventory.stash.is_empty():
		_row.add_child(InventoryItemVisuals.wrapped_label(
			InventoryItemVisuals.copy(KEY_EMPTY, SOURCE_EMPTY), ROW_FONT_SIZE,
			InventoryItemVisuals.MUTED_COLOR, "StashEmpty"
		))
		_refresh_preview()
		return
	for instance: PlacedItem in state.inventory.stash:
		_row.add_child(_chip(instance.item_id, instance.instance_id))
	_refresh_preview()


## How many chips the tray holds, so the section title can state the count.
func count() -> int:
	return state.inventory.stash.size() if state != null else 0


## The chip of one stashed instance, so a test can click it where a player would.
func chip(instance_id: int) -> Control:
	return _row.get_node_or_null("StashItem_%d" % instance_id) as Control


## Shows or hides the chip that is about to appear. `item_id` names the piece being carried; an
## empty id - or `active` false - takes the preview away again.
func set_drop_preview(item_id: String, active: bool) -> void:
	var wanted: String = item_id if active else ""
	if _drop_item_id == wanted:
		return
	_drop_item_id = wanted
	add_theme_stylebox_override("panel", _well_box(active))
	_refresh_preview()


## True while the tray is lit as a drop target.
func is_drop_target() -> bool:
	return not _drop_item_id.is_empty()


## The preview chip, so a test can prove a carried item was previewed before it landed.
func drop_preview() -> Control:
	return _preview
#endregion

#region Private Methods
func _refresh_preview() -> void:
	if _preview != null and is_instance_valid(_preview):
		_row.remove_child(_preview)
		_preview.queue_free()
	_preview = null
	if _drop_item_id.is_empty() or state == null:
		return
	_preview = _chip(_drop_item_id, 0)
	_preview.name = "StashDropPreview"
	_preview.modulate = Color(1.0, 1.0, 1.0, PREVIEW_ALPHA)
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_child(_preview)


# One chip: the item's own shape, then its name. `instance_id` 0 is the drop preview, which has no
# instance yet - nothing about a chip needs one beyond its node name.
func _chip(item_id: String, instance_id: int) -> Control:
	var chip: PanelContainer = PanelContainer.new()
	chip.name = "StashItem_%d" % instance_id if instance_id > 0 else "StashChip"
	chip.custom_minimum_size = Vector2(0.0, CHIP_HEIGHT)
	chip.mouse_filter = Control.MOUSE_FILTER_STOP
	chip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	chip.add_theme_stylebox_override("panel", _chip_box(item_id))
	chip.tooltip_text = InventoryItemVisuals.item_name(state.item_definitions(), item_id)
	chip.gui_input.connect(_on_chip_input.bind(instance_id))
	chip.mouse_entered.connect(_on_chip_entered.bind(instance_id))
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Chip"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", CHIP_GAP)
	chip.add_child(row)
	var icon: ItemShapeIcon = InventoryItemVisuals.shape_icon(
		state.item_definitions(), item_id, CHIP_CELL
	)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var label: Label = InventoryItemVisuals.label(
		InventoryItemVisuals.item_name(state.item_definitions(), item_id), ROW_FONT_SIZE,
		InventoryItemVisuals.READOUT_COLOR
	)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	return chip


func _chip_box(item_id: String) -> StyleBoxFlat:
	return InventoryChrome.chip_box(
		InventoryItemVisuals.fill_for(state.item_definitions(), item_id),
		InventoryGridCanvas.ITEM_BORDER, CORNER_RADIUS, CHIP_PAD_H, CHIP_PAD_V
	)


func _well_box(lit: bool) -> StyleBoxFlat:
	var box: StyleBoxFlat = InventoryChrome.well_box(PAD, CORNER_RADIUS, BORDER_WIDTH)
	if lit:
		box.border_color = DROP_BORDER
		box.set_border_width_all(DROP_WIDTH)
	return box


func _clear_row() -> void:
	_preview = null
	for child: Node in _row.get_children():
		_row.remove_child(child)
		child.queue_free()
#endregion

#region Signal Handlers
# A press on the tray parks the item in hand; a release over it lands a piece dragged there. A
# press on a chip is the pickup instead, so a release over an occupied chip still reaches the tray.
func _on_well_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if click.pressed:
		drop_pressed.emit()
	else:
		drop_released.emit()


func _on_chip_input(event: InputEvent, instance_id: int) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if click.pressed:
		instance_pressed.emit(instance_id)
	else:
		drop_released.emit()


func _on_chip_entered(instance_id: int) -> void:
	instance_hovered.emit(instance_id)
#endregion
