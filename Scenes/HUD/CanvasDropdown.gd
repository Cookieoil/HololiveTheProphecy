class_name CanvasDropdown
extends Button
## A drop-down that draws its list on the board's own canvas instead of inside an embedded popup.
##
## `OptionButton` opens a `PopupMenu`: a `Window` with a render target of its own, laid out at the
## canvas scale and then composited onto the board. That is the same resampling that softened the
## hover tooltips - measured on the shipped battle at canvas scale 0.9375 and 1.5 the tooltip's
## target was 238x65 and 380x104 against a 253x69 slab - and no `oversampling_override` can be
## written to it, because an explicit density caps an embedded window's render target at one atlas
## pixel per canvas pixel. So on a monitor whose size is not the 1280x720 design frame the list is
## drawn at the wrong density and every glyph in it goes soft, while the page around it is crisp.
##
## The list here is a `PanelContainer` on a `CanvasLayer` above the options window, where the
## `oversampling_override` the display binding already writes to the host window applies. It has to
## live outside the pages: those sit in a `ScrollContainer`, which clips, so a list opened near the
## bottom of the Graphics page would otherwise be cut in half. A `CanvasLayer` is not a `Control`,
## so the panel's own container layout ignores it.
##
## The API is the slice of `OptionButton` the Graphics page uses - `add_item`, `clear`, `select`,
## item metadata, `selected`, `item_count` and `item_selected` - so a page swaps one for the other
## without a second code path. The list is driven by the pointer, by `ui_up`/`ui_down`/`ui_accept`
## and by `ui_cancel`, and it closes before `item_selected` is emitted: a page's handler can open a
## confirmation that owns the screen, and a list still drawn on a higher layer would sit on top of
## the very dialog asking the player to judge the change.

#region Signals
## A list entry was chosen. `index` is its position in the list, as `OptionButton` reports it.
signal item_selected(index: int)
#endregion

#region Constants
## Space between the trigger and the list, in canvas pixels.
const ANCHOR_GAP: float = 2.0
## Space the list keeps clear of the window's edge, so it is never half off the screen.
const SCREEN_MARGIN: float = 8.0
## One entry's height: the same 22 px the steppers and switches use for their arrows.
const ITEM_HEIGHT: float = 22.0
const ITEM_SEPARATION: int = 1
const LIST_PADDING: int = 4
const CORNER_RADIUS: int = 0
const BORDER_WIDTH: int = 1
## The arrow drawn on the trigger, so the control still reads as a list without the theme's icon.
const CHEVRON_WIDTH: float = 18.0
const CHEVRON_HALF: float = 3.5
const CHEVRON_COLOR: Color = Color(0.58, 0.66, 0.78)
const LIST_BG: Color = DebugMenuPopup.PANEL_BG
const LIST_BORDER: Color = DebugMenuPopup.PANEL_BORDER
const ROW_BG: Color = SettingsRowChrome.CONTROL_BG
const ROW_HOVER_BG: Color = SettingsRowChrome.CONTROL_HOVER_BG
const ROW_BORDER: Color = SettingsRowChrome.CONTROL_BORDER
const ROW_ACTIVE_BORDER: Color = SettingsRowChrome.CONTROL_ACTIVE_BORDER
const ROW_TEXT: Color = DebugMenuPopup.READOUT_COLOR
const ROW_STATES: Array[String] = ["normal", "hover", "pressed"]
#endregion

#region Public Variables
## How many entries the list holds, read the way `OptionButton.item_count` is.
var item_count: int = 0
## The entry the trigger reads out, or -1 while the list is empty.
var selected: int = -1
#endregion

#region Private Variables
var _texts: PackedStringArray = PackedStringArray()
var _metadata: Array = []
# The surface the list is drawn on: a full-rect Control on the options window's own layer.
var _host: Control
var _catcher: Control
var _panel: PanelContainer
var _column: VBoxContainer
var _rows: Array[Button] = []
# The entry the keyboard is on while the list is open, painted apart from `selected`.
var _highlight: int = -1
var _open: bool = false
#endregion


#region Lifecycle Methods
func _init() -> void:
	clip_text = true
	text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pressed.connect(_on_pressed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()
	elif what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		close()
	elif what == NOTIFICATION_EXIT_TREE:
		_release_list()


func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event.is_action_pressed("ui_down"):
		_move_highlight(1)
	elif event.is_action_pressed("ui_up"):
		_move_highlight(-1)
	elif event.is_action_pressed("ui_accept"):
		_choose(_highlight)
	elif event.is_action_pressed("ui_cancel"):
		close()
	else:
		return
	get_viewport().set_input_as_handled()


# The arrow the built-in theme gave an OptionButton: without it the trigger reads as a button.
func _draw() -> void:
	var centre := Vector2(size.x - CHEVRON_WIDTH * 0.5 - float(ITEM_SEPARATION), size.y * 0.5)
	draw_colored_polygon(PackedVector2Array([
		centre + Vector2(-CHEVRON_HALF * 2.0, -CHEVRON_HALF),
		centre + Vector2(CHEVRON_HALF * 2.0, -CHEVRON_HALF),
		centre + Vector2(0.0, CHEVRON_HALF * 1.6),
	]), CHEVRON_COLOR)
#endregion


#region Public Methods
## Hands the dropdown the surface its list is drawn on, so it can be opened above the pages
## instead of inside the scrolling one it sits in. A dropdown with no host keeps its list to
## itself, which is what a bare unit test sees.
func attach_host(host: Control) -> void:
	if host == null or not is_instance_valid(host):
		return
	_host = host
	_build_list()


## Appends one entry, the way `OptionButton.add_item()` does.
func add_item(label: String) -> void:
	_texts.append(label)
	_metadata.append(null)
	item_count = _texts.size()
	if selected < 0:
		selected = 0
	_refresh_text()


## Empties the list. The trigger reads nothing until an entry is added again.
func clear() -> void:
	close()
	_texts = PackedStringArray()
	_metadata.clear()
	item_count = 0
	selected = -1
	_refresh_text()


## Points the trigger at `index`. An empty list reads as "nothing chosen".
func select(index: int) -> void:
	if item_count == 0:
		selected = -1
		_refresh_text()
		return
	selected = clampi(index, 0, item_count - 1)
	_refresh_text()


## One entry's text, or an empty string when `index` is not in the list.
func get_item_text(index: int) -> String:
	if index < 0 or index >= item_count:
		return ""
	return _texts[index]


## Attaches a payload to one entry, which is how the Graphics page keeps the resolution a row
## names beside the label it shows.
func set_item_metadata(index: int, value: Variant) -> void:
	if index < 0 or index >= item_count:
		return
	_metadata[index] = value


## The payload attached to one entry, or null when there is none.
func get_item_metadata(index: int) -> Variant:
	if index < 0 or index >= item_count:
		return null
	return _metadata[index]


## Opens the list under the trigger, or above it when there is no room below.
func open() -> void:
	if _open or disabled or item_count == 0:
		return
	if _panel == null:
		return
	_open = true
	_highlight = maxi(selected, 0)
	_rebuild_rows()
	_catcher.visible = true
	_panel.visible = true
	_place()
	_paint_rows()


## Closes the list without choosing anything.
func close() -> void:
	_open = false
	if _catcher != null and is_instance_valid(_catcher):
		_catcher.visible = false
	if _panel != null and is_instance_valid(_panel):
		_panel.visible = false


## True while the list is on screen.
func is_open() -> bool:
	return _open


## The entries drawn on screen while the list is open, so a test or the playtest runner can click
## the widget a player would click instead of guessing at a node path - the seam
## `HudTooltipOverlay.slab()` is for the same reason.
func list_rows() -> Node:
	return _column


## Opens the list, or closes it when it is already open - what pressing the trigger does.
func toggle() -> void:
	if _open:
		close()
		return
	open()
#endregion


#region Private Methods
func _build_list() -> void:
	if _catcher != null and is_instance_valid(_catcher):
		return
	_catcher = Control.new()
	_catcher.name = "DropdownCatcher"
	_catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	_catcher.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_catcher.visible = false
	_catcher.gui_input.connect(_on_catcher_gui_input)
	_host.add_child(_catcher)

	_panel = PanelContainer.new()
	_panel.name = "DropdownList"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_theme_stylebox_override("panel", _list_box())
	_panel.visible = false
	_host.add_child(_panel)

	_column = VBoxContainer.new()
	_column.name = "Rows"
	_column.add_theme_constant_override("separation", ITEM_SEPARATION)
	_panel.add_child(_column)


# The host outlives the window, so the list is taken off it when the dropdown leaves the tree
# rather than left behind to be drawn over whatever opens next.
func _release_list() -> void:
	_open = false
	for node: Node in [_panel, _catcher]:
		if node == null or not is_instance_valid(node):
			continue
		node.queue_free()
	_panel = null
	_catcher = null
	_column = null
	_rows.clear()


func _rebuild_rows() -> void:
	for row: Button in _rows:
		_column.remove_child(row)
		row.queue_free()
	_rows.clear()
	for index: int in range(item_count):
		var row := Button.new()
		row.name = "Row%d" % index
		row.text = _texts[index]
		row.clip_text = true
		row.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.focus_mode = Control.FOCUS_NONE
		row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		row.custom_minimum_size = Vector2(0.0, ITEM_HEIGHT)
		row.add_theme_color_override("font_color", ROW_TEXT)
		for state: String in ROW_STATES:
			row.add_theme_stylebox_override(state, _row_box(state))
		row.pressed.connect(_on_row_pressed.bind(index))
		_column.add_child(row)
		_rows.append(row)


func _paint_rows() -> void:
	for index: int in range(_rows.size()):
		var row: Button = _rows[index]
		var lit: bool = index == _highlight
		row.add_theme_stylebox_override("normal", _row_box("pressed" if lit else "normal"))
		row.add_theme_stylebox_override("hover", _row_box("pressed" if lit else "hover"))
		var tone: Color = SettingsRowChrome.CONTROL_ACTIVE_BORDER if lit else ROW_TEXT
		row.add_theme_color_override("font_color", tone)


func _move_highlight(delta: int) -> void:
	if _rows.is_empty():
		return
	_highlight = clampi(_highlight + delta, 0, _rows.size() - 1)
	_paint_rows()


# Below the trigger at its own left edge, flipped above when there is no room under it, and both
# axes kept inside the window - the walk the tooltip slab does, in the space the trigger reported.
func _place() -> void:
	_panel.size = Vector2.ZERO
	var area: Vector2 = get_viewport_rect().size
	var trigger: Rect2 = get_global_rect()
	var list: Vector2 = _panel.get_combined_minimum_size()
	list.x = maxf(list.x, trigger.size.x)
	list.x = minf(list.x, maxf(0.0, area.x - SCREEN_MARGIN * 2.0))
	_panel.size = list
	var origin := Vector2(trigger.position.x, trigger.end.y + ANCHOR_GAP)
	if origin.y + list.y + SCREEN_MARGIN > area.y:
		origin.y = trigger.position.y - list.y - ANCHOR_GAP
	origin.x = clampf(
		origin.x, SCREEN_MARGIN, maxf(SCREEN_MARGIN, area.x - list.x - SCREEN_MARGIN)
	)
	origin.y = clampf(
		origin.y, SCREEN_MARGIN, maxf(SCREEN_MARGIN, area.y - list.y - SCREEN_MARGIN)
	)
	_panel.position = origin


func _choose(index: int) -> void:
	if index < 0 or index >= item_count:
		close()
		return
	selected = index
	_refresh_text()
	# Closed before the signal, so a page's handler can own the screen with a confirmation
	# without a list drawn above it on a higher layer.
	close()
	item_selected.emit(index)


func _refresh_text() -> void:
	text = get_item_text(selected)


func _list_box() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = LIST_BG
	box.border_color = LIST_BORDER
	box.set_border_width_all(BORDER_WIDTH)
	box.set_corner_radius_all(CORNER_RADIUS)
	box.content_margin_left = float(LIST_PADDING)
	box.content_margin_right = float(LIST_PADDING)
	box.content_margin_top = float(LIST_PADDING)
	box.content_margin_bottom = float(LIST_PADDING)
	return box


func _row_box(state: String) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = ROW_BG if state == "normal" else ROW_HOVER_BG
	box.border_color = ROW_BORDER
	if state == "pressed":
		box.border_color = ROW_ACTIVE_BORDER
	box.set_border_width_all(BORDER_WIDTH)
	box.set_corner_radius_all(CORNER_RADIUS)
	box.content_margin_left = 4.0
	box.content_margin_right = 4.0
	box.content_margin_top = 2.0
	box.content_margin_bottom = 2.0
	return box
#endregion


#region Signal Handlers
func _on_pressed() -> void:
	toggle()


func _on_row_pressed(index: int) -> void:
	_choose(index)


# Anything outside the list is "not this one": the same answer as Escape.
func _on_catcher_gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT and click.pressed:
		close()
		get_viewport().set_input_as_handled()
#endregion

