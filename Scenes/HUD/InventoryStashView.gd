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
const CHIP_GAP: int = 6
const ROW_FONT_SIZE: int = 12
const BORDER_WIDTH: int = 1
const CORNER_RADIUS: int = 0
const PAD: int = 8
## Two rows of chips, so a tray with a few components in it still shows them without a scroll.
const MIN_HEIGHT: float = 104.0
## The tray lights up while a piece is over it: the one surface in the window that takes a *drag*
## has to say so before the player lets go, or the drop is a guess. White, because the tray itself
## refuses a piece rather than accepting one - the colour says *here*, not *yes*.
const DROP_BORDER: Color = Color.WHITE
const DROP_WIDTH: int = 2
## What the chip that is about to appear is drawn at: enough to read, plainly not there yet.
const PREVIEW_ALPHA: float = 0.45
## How long the chip of a slot that has just been filled takes to fade back in, in seconds. Only used
## for a let-go with no travel to bring the chip home; a piece that flew lands on a chip that is
## already whole, because the flight was the animation.
const FILL_TIME: float = 0.14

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
var _empty: Label = null
var _drop_item_id: String = ""
var _lifted_id: int = 0
var _fill_tween: Tween = null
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
		_empty = InventoryItemVisuals.wrapped_label(
			InventoryItemVisuals.copy(KEY_EMPTY, SOURCE_EMPTY), ROW_FONT_SIZE,
			InventoryItemVisuals.MUTED_COLOR, "StashEmpty"
		)
		_row.add_child(_empty)
	else:
		for instance: PlacedItem in state.inventory.stash:
			_row.add_child(_chip(instance.item_id, instance.instance_id))
	_refresh_preview()


## How many chips the tray holds, so the section title can state the count.
func count() -> int:
	return state.inventory.stash.size() if state != null else 0


## The chip of one stashed instance, so a test can click it where a player would.
func chip(instance_id: int) -> Control:
	return _row.get_node_or_null("StashItem_%d" % instance_id) as Control


## The instance id of the chip whose rect contains `point`, or 0. Read by the window when a carried
## stone is let go over the tray, so a drop on a finished item's chip fills that item's socket
## rather than parking the stone beside it.
func instance_at(point: Vector2) -> int:
	if state == null:
		return 0
	for instance: PlacedItem in state.inventory.stash:
		var slot: Control = chip(instance.instance_id)
		if slot != null and slot.is_visible_in_tree() and slot.get_global_rect().has_point(point):
			return instance.instance_id
	return 0


## Shows or hides the chip that is about to appear. `item_id` names the piece being carried; an
## empty id - or `active` false - takes the preview away again. A piece already in the tray is
## carried as its own blank slot (see `set_lifted`), so nothing is previewed for it: it is where the
## drop would put it.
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


## Empties the slot of `instance_id` while that item is the piece in hand, so the tray never shows
## the same item twice. 0 fills that slot again - in place, from the chip the lift only blanked, so a
## landing piece is never met by a rebuilt row. With `animate`, the chip fades back in rather than
## appearing whole, for the let-gos that have no travel to carry it home.
func set_lifted(instance_id: int, animate: bool = false) -> void:
	if _lifted_id == instance_id:
		return
	if instance_id == 0 and _lifted_id > 0:
		_fill_in(_lifted_id, animate)
		return
	_lifted_id = instance_id
	refresh()
#endregion

#region Private Methods
func _refresh_preview() -> void:
	if _preview != null and is_instance_valid(_preview):
		_row.remove_child(_preview)
		_preview.queue_free()
	_preview = null
	# The "nothing here yet" line is not one of the tray's slots: left up, it takes the first place in
	# the row and a previewed chip is pushed past it, to a spot the drop never lands on. It steps
	# aside for the preview and comes back when there is none.
	if _empty != null:
		_empty.visible = _drop_item_id.is_empty()
	if _drop_item_id.is_empty() or state == null:
		return
	_preview = _chip(_drop_item_id, 0)
	_preview.name = "StashDropPreview"
	_preview.modulate = Color(1.0, 1.0, 1.0, PREVIEW_ALPHA)
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_child(_preview)


# One chip: the item's own shape, then its name. `instance_id` 0 is the drop preview, which has no
# instance yet - nothing about a chip needs one beyond its node name. The chip itself is drawn by
# `InventoryItemVisuals`, because the piece lifted off the tray wears the same one.
func _chip(item_id: String, instance_id: int) -> Control:
	var chip: PanelContainer = InventoryItemVisuals.chip_panel(state.item_definitions(), item_id)
	chip.name = "StashItem_%d" % instance_id if instance_id > 0 else "StashChip"
	chip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	chip.tooltip_text = InventoryItemVisuals.item_name(state.item_definitions(), item_id)
	if instance_id > 0 and instance_id == _lifted_id:
		# The slot of the item in hand draws nothing: the player is already carrying it, and a ghost
		# of the same chip only doubles it. It keeps its size, so the chips beside it do not slide
		# mid-drag, and it takes no pointer, so the blank space cannot lift an item that is not there.
		chip.modulate = Color(1.0, 1.0, 1.0, 0.0)
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	else:
		chip.mouse_filter = Control.MOUSE_FILTER_STOP
	chip.gui_input.connect(_on_chip_input.bind(instance_id))
	chip.mouse_entered.connect(_on_chip_entered.bind(instance_id))
	return chip


# Puts a slot's own chip back. The lift left that chip in the row - blank, but sized and placed - and
# rebuilding the row to fill the hole is what a player sees as every chip jumping on the frame the
# piece lands: freshly added children sit at the container's origin until it re-sorts them.
func _fill_in(instance_id: int, animate: bool) -> void:
	var slot: Control = chip(instance_id)
	_lifted_id = 0
	if slot == null:
		refresh()
		return
	_kill_fill()
	slot.mouse_filter = Control.MOUSE_FILTER_STOP
	var seconds: float = AccessibilityProfile.motion_duration(FILL_TIME) if animate else 0.0
	if seconds <= 0.0:
		slot.modulate = Color.WHITE
		return
	slot.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_fill_tween = create_tween()
	_fill_tween.tween_property(slot, "modulate", Color.WHITE, seconds).set_trans(Tween.TRANS_CUBIC).set_ease(
		Tween.EASE_OUT
	)


func _kill_fill() -> void:
	if _fill_tween != null and _fill_tween.is_valid():
		_fill_tween.kill()
	_fill_tween = null


func _well_box(lit: bool) -> StyleBoxFlat:
	# The lit outline is the resting outline in white at twice the width, and the border is drawn
	# inside the content margin - so the chips stay exactly where they were and the tray never flinches
	# under the pointer that is about to drop on it.
	var box: StyleBoxFlat = InventoryChrome.well_box(PAD, CORNER_RADIUS, DROP_WIDTH if lit else BORDER_WIDTH)
	if lit:
		box.border_color = DROP_BORDER
	return box


func _clear_row() -> void:
	_kill_fill()
	_preview = null
	_empty = null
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
