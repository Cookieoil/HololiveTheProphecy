class_name InventoryStashView
extends PanelContainer
## The stash tray: the items the bag has no room for yet, where they grant nothing until they fit.
##
## Split out of the bag window because the tray is the one surface the window both *draws* and
## *drops onto*: a piece dragged off the grid has to be able to land here, and a landing needs a
## preview of what is about to appear. That is a target with a state, which is a control's job.
##
## Read-only towards the run, like every other view in this UI: a press on a chip is
## `instance_pressed`, a press on the tray is `drop_pressed`, and the window is what calls down into
## `GameState` - the release that lands a dragged piece is read by the window, before this view.

#region Signals
## The player pressed the chip of a stashed item, so the window can pick it up.
signal instance_pressed(instance_id: int)
## The pointer entered a chip, so the window can describe it.
signal instance_hovered(instance_id: int)
## The player pressed the tray itself while holding an item, the click that parks it.
signal drop_pressed()
#endregion

#region Enums
## The two piles the tray can show. A stone's home is another item's slot, so the switch is the one
## control a socketing player needs; both piles share the one tray.
enum Tab { ITEMS, STONES }
#endregion

#region Constants
const CHIP_GAP: int = 6
const ROW_FONT_SIZE: int = 12
const BORDER_WIDTH: int = 1
const CORNER_RADIUS: int = 0
const PAD: int = 8
## Two rows of chips under the switch, so a tray with a few pieces in it still shows them without a
## scroll.
const MIN_HEIGHT: float = 132.0
## The shorter tray the window asks for when the detail column's full floors do not fit the body:
## one chip row, with the rest of the pile behind the tray's own scroll.
const COMPACT_HEIGHT: float = 96.0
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
const KEY_EMPTY_STONES: String = "ui.inventory.stash.empty.stones"
const SOURCE_EMPTY_STONES: String = "Empty - every stone is placed or socketed."
const KEY_TITLE: String = "ui.inventory.stash"
const SOURCE_TITLE: String = "STASH (%d)"
const KEY_TAB_ITEMS: String = "ui.inventory.stash.tab.items"
const SOURCE_TAB_ITEMS: String = "Items (%d)"
const KEY_TAB_STONES: String = "ui.inventory.stash.tab.stones"
const SOURCE_TAB_STONES: String = "Stones (%d)"
const TAB_GAP: int = 6
const TAB_FONT_SIZE: int = 11
#endregion

#region Public Variables
## The run whose stash is drawn. Set by `setup`.
var state: GameState
## Answers `(item_id, instance_id)` true when the window already describes the item, so the
## floating hover card stays shut instead of repeating the item viewer.
var tooltip_guard: Callable = Callable()
#endregion

#region Private Variables
var _header: Control
var _scroll: ScrollContainer
var _row: HFlowContainer
var _preview: Control = null
var _empty: Label = null
var _drop_item_id: String = ""
var _lifted_id: int = 0
var _fill_tween: Tween = null
var _tab: int = Tab.ITEMS
var _title: Label = null
var _tab_buttons: Dictionary = {}
#endregion

#region Lifecycle Methods
func _init() -> void:
	name = "StashWell"
	custom_minimum_size = Vector2(0.0, MIN_HEIGHT)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", _well_box(false))
	gui_input.connect(_on_well_input)

	var column: VBoxContainer = VBoxContainer.new()
	column.name = "StashColumn"
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", TAB_GAP)
	add_child(column)
	column.add_child(_build_header())

	_scroll = ScrollContainer.new()
	_scroll.name = "StashScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.gui_input.connect(_on_well_input)
	column.add_child(_scroll)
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
	var definitions: Dictionary = state.item_definitions()
	var shown: Array[PlacedItem] = []
	for instance: PlacedItem in state.inventory.stash:
		if tab_for(ItemDefinition.find(definitions, instance.item_id)) == _tab:
			shown.append(instance)
	if shown.is_empty():
		_empty = InventoryItemVisuals.wrapped_label(
			InventoryItemVisuals.copy(_empty_key(), _empty_source()), ROW_FONT_SIZE,
			InventoryItemVisuals.MUTED_COLOR, "StashEmpty"
		)
		_row.add_child(_empty)
	else:
		for instance: PlacedItem in shown:
			_row.add_child(_chip(instance.item_id, instance.instance_id))
	_refresh_tabs()
	_refresh_preview()


## The button for `tab`, so tooling can switch the pile the way a player does.
func tab_button(tab: int) -> Button:
	var found: Variant = _tab_buttons.get(tab)
	if found is Button:
		var button: Button = found
		return button
	return null


## Shows `tab`'s pile. A tab already on screen is left alone, so a drag crossing the tray never
## rebuilds the chips under the pointer; an unknown value falls back to the items pile.
func set_tab(tab: int) -> void:
	var next: int = tab if tab == Tab.ITEMS or tab == Tab.STONES else Tab.ITEMS
	if _tab == next:
		return
	_tab = next
	refresh()


## The pile the tray is showing.
func active_tab() -> int:
	return _tab


## The pile `item_id` belongs in, so the window can meet a dragged piece with the pile it lands in.
static func tab_for(definition: ItemDefinition) -> int:
	return Tab.STONES if definition != null and definition.is_stone() else Tab.ITEMS


## Switches to the pile `item_id` belongs in. A no-op while the tray already shows it. Every path
## that puts a piece in the tray calls it, so no entry can leave the player on the other pile.
func show_tab_for(item_id: String) -> void:
	if state == null:
		return
	set_tab(tab_for(state.item_definition(item_id)))


## How many non-stone instances the stash holds, whatever pile the tray is showing.
func item_count() -> int:
	return _count_stones(false)


## How many stones the stash holds.
func stone_count() -> int:
	return _count_stones(true)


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


## The strip above the chips, which switches the pile rather than taking a dropped piece. The window
## reads it so a drag that ends on a tab is not read as a stash.
func header_rect() -> Rect2:
	return _header.get_global_rect() if _header != null else Rect2()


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
func _build_header() -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "StashHeader"
	_header = row
	row.add_theme_constant_override("separation", CHIP_GAP)
	# INPUT: the header reads as a strip, not the well; a near-miss on a tab must not park a piece.
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	_title = InventoryItemVisuals.label(
		InventoryItemVisuals.copy(KEY_TITLE, SOURCE_TITLE) % 0, TAB_FONT_SIZE,
		InventoryItemVisuals.TITLE_COLOR
	)
	_title.name = "StashTitle"
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_title)
	for tab: int in [Tab.ITEMS, Tab.STONES]:
		var button: Button = _tab_button(tab)
		_tab_buttons[tab] = button
		row.add_child(button)
	return row


func _tab_button(tab: int) -> Button:
	var button: Button = Button.new()
	button.name = "StashTabItems" if tab == Tab.ITEMS else "StashTabStones"
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", TAB_FONT_SIZE)
	button.pressed.connect(set_tab.bind(tab))
	return button


func _refresh_tabs() -> void:
	if _title == null:
		return
	_title.text = InventoryItemVisuals.copy(KEY_TITLE, SOURCE_TITLE) % count()
	for tab: int in [Tab.ITEMS, Tab.STONES]:
		var button: Button = tab_button(tab)
		if button == null:
			continue
		var stone: bool = tab == Tab.STONES
		button.text = InventoryItemVisuals.copy(
			KEY_TAB_STONES if stone else KEY_TAB_ITEMS,
			SOURCE_TAB_STONES if stone else SOURCE_TAB_ITEMS
		) % (stone_count() if stone else item_count())
		for state_name: String in ["normal", "hover", "pressed", "disabled"]:
			var lit: bool = state_name == "hover" or state_name == "pressed"
			button.add_theme_stylebox_override(
				state_name, InventoryChrome.segment_box(tab == _tab, lit)
			)


func _refresh_preview() -> void:
	if _preview != null and is_instance_valid(_preview):
		_row.remove_child(_preview)
		_preview.queue_free()
	_preview = null
	if _empty != null:
		_empty.visible = _drop_item_id.is_empty()
	if _drop_item_id.is_empty() or state == null:
		return
	_preview = _chip(_drop_item_id, 0)
	_preview.name = "StashDropPreview"
	_preview.modulate = Color(1.0, 1.0, 1.0, PREVIEW_ALPHA)
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_child(_preview)


func _chip(item_id: String, instance_id: int) -> Control:
	var panel: PanelContainer = InventoryItemVisuals.chip_panel(state.item_definitions(), item_id)
	panel.name = "StashItem_%d" % instance_id if instance_id > 0 else "StashChip"
	panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	panel.tooltip_text = InventoryItemVisuals.item_name(state.item_definitions(), item_id)
	if instance_id > 0:
		var instance: PlacedItem = state.inventory.find(instance_id)
		if instance != null:
			panel.set_meta(HudTooltipOverlay.TOOLTIP_BUILDER_META, _tooltip_for.bind(instance))
	if instance_id > 0 and instance_id == _lifted_id:
		panel.modulate = Color(1.0, 1.0, 1.0, 0.0)
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	else:
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.gui_input.connect(_on_chip_input.bind(instance_id))
	panel.mouse_entered.connect(_on_chip_entered.bind(instance_id))
	return panel


func _tooltip_for(instance: PlacedItem) -> Control:
	if state == null:
		return null
	if tooltip_guard.is_valid():
		var suppressed: Variant = tooltip_guard.call(instance.item_id, instance.instance_id)
		if suppressed == true:
			return null
	return InventoryTooltipBuilder.for_instance(state.item_definitions(), state.inventory, instance)


func _count_stones(stones: bool) -> int:
	if state == null:
		return 0
	var definitions: Dictionary = state.item_definitions()
	var total: int = 0
	for instance: PlacedItem in state.inventory.stash:
		var is_stone: bool = tab_for(ItemDefinition.find(definitions, instance.item_id)) == Tab.STONES
		if is_stone == stones:
			total += 1
	return total


func _empty_key() -> String:
	return KEY_EMPTY_STONES if _tab == Tab.STONES else KEY_EMPTY


func _empty_source() -> String:
	return SOURCE_EMPTY_STONES if _tab == Tab.STONES else SOURCE_EMPTY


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
func _on_well_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if click.pressed:
		drop_pressed.emit()


func _on_chip_input(event: InputEvent, instance_id: int) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if click.pressed:
		instance_pressed.emit(instance_id)


func _on_chip_entered(instance_id: int) -> void:
	instance_hovered.emit(instance_id)
#endregion
