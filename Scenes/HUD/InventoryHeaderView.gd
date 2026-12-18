class_name InventoryHeaderView
extends RefCounted
## The bag window's header: the title with the cells counter beside it, the state line under the two,
## and the close button at the window's right edge.
##
## Built here for the reason the body is (`InventoryBodyView`): the window keeps the state and the
## handlers, this keeps the furniture, and the window reads the controls back to write into them.
## Every word the band draws is passed in, because the window is what knows which copy the run speaks.

#region Constants
const TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR
const SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR
const TITLE_FONT_SIZE: int = 14
const HINT_FONT_SIZE: int = 12
const SMALL_FONT_SIZE: int = 10
const CLOSE_BUTTON_SIZE: Vector2 = Vector2(28.0, 24.0)
#endregion

#region Public Variables
## The band the window adds above its body.
var header: HBoxContainer
## The labels the window writes to: the bag's name, the cells counter and the line under both.
var title_label: Label
var cells_label: Label
var hint_label: Label
## The X, left unconnected so the window owns the one handler that closes it.
var close_button: Button
#endregion

#region Public Methods
## Builds the band and leaves the close press to the caller, which is the one place that knows how
## the window shuts.
## @param title_text     the window's own name for the bag
## @param hint_text      the line under it, before a piece is picked up
## @param close_tooltip  what the X says when it is hovered
func build(title_text: String, hint_text: String, close_tooltip: String) -> Control:
	header = HBoxContainer.new()
	header.name = "Header"
	header.add_theme_constant_override("separation", InventoryScreenFit.ROW_SEPARATION)

	var titles: VBoxContainer = VBoxContainer.new()
	titles.name = "Titles"
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 2)
	titles.add_child(_build_title_row(title_text))
	hint_label = InventoryItemVisuals.wrapped_label(hint_text, HINT_FONT_SIZE, SECTION_COLOR, "Hint")
	# LAYOUT: the fit reserves one hint line; a translated hint wraps into the grid instead.
	hint_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	hint_label.clip_text = true
	hint_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hint_label.tooltip_text = hint_text
	titles.add_child(hint_label)
	header.add_child(titles)

	close_button = Button.new()
	close_button.name = "CloseButton"
	close_button.text = "X"
	close_button.tooltip_text = close_tooltip
	close_button.custom_minimum_size = CLOSE_BUTTON_SIZE
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	header.add_child(close_button)
	return header
#endregion


#region Private Methods
func _build_title_row(title_text: String) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "TitleRow"
	row.add_theme_constant_override("separation", InventoryScreenFit.ROW_SEPARATION)
	title_label = InventoryItemVisuals.label(title_text, TITLE_FONT_SIZE, TITLE_COLOR)
	row.add_child(title_label)
	cells_label = InventoryItemVisuals.label("", SMALL_FONT_SIZE, SECTION_COLOR)
	cells_label.name = "Cells"
	cells_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(cells_label)
	return row
#endregion
