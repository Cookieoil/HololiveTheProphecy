class_name SettingsRowChrome
extends RefCounted
## Shared row chrome for the record-backed options pages.
##
## Graphics and Accessibility are two pages of one window, so a setting on either page
## has to be the same widget: a caption on the left, the control in a right-aligned
## column, and a section heading above each group. Building that twice is how the two
## pages drifted apart - their headings ended up smaller than their own row captions,
## their steppers and dropdowns kept the theme's rounded corners against the panel's
## square ones, and an unchecked switch was the same near-black as the panel, so an
## option the player had not turned on looked like no option at all.
##
## The palette and the control chrome are borrowed rather than invented: the section
## tones are the debug palette's, and the control fill is the Hotkeys page's keycap, so
## a switch here reads as the same pressable thing as a keycap there.

#region Constants
## Every row's control column. One width for dropdowns, steppers and switches is what
## makes the right edge a single line instead of a ragged one.
const CONTROL_WIDTH: float = 190.0
const CAPTION_SIZE: int = 12
const VALUE_SIZE: int = 12
## A switch tall enough to be a real pointer target beside a 12 px caption.
const CHECK_SIZE: Vector2 = Vector2(22.0, 22.0)
const STEP_BUTTON_SIZE: Vector2 = Vector2(26.0, 22.0)
const STEP_SEPARATION: int = 4
const READOUT_SEPARATION: int = 8
const ROW_SEPARATION: int = 6
const CORNER_RADIUS: int = 0
const BORDER_WIDTH: int = 1
const CONTROL_STATES: Array[String] = ["normal", "hover", "pressed", "hover_pressed", "disabled"]

const CONTROL_BG: Color = HotkeysTabView.KEYCAP_BG
const CONTROL_HOVER_BG: Color = HotkeysTabView.KEYCAP_HOVER_BG
const CONTROL_PRESSED_BG: Color = HotkeysTabView.KEYCAP_PRESSED_BG
const CONTROL_BORDER: Color = HotkeysTabView.KEYCAP_BORDER
const CONTROL_ACTIVE_BORDER: Color = HotkeysTabView.KEYCAP_ACTIVE_BORDER
## An option the current choice has taken out of play reads as inert, not as broken.
const CONTROL_DISABLED_BG: Color = Color(0.09, 0.10, 0.13, 1.0)
const CONTROL_DISABLED_BORDER: Color = Color(0.24, 0.27, 0.32, 0.9)
const SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR
const CAPTION_COLOR: Color = HotkeysTabView.CAPTION_COLOR
const VALUE_COLOR: Color = DebugMenuPopup.READOUT_COLOR
## How far a control that is waiting on another setting is dimmed.
const INACTIVE_ALPHA: float = 0.4
const STEP_PREV_TEXT: String = "<"
const STEP_NEXT_TEXT: String = ">"
## Room a dropdown keeps on its right for the arrow it draws, so a long entry elides before the
## arrow instead of running underneath it.
const ARROW_INSET: float = 16.0
## Height kept for the description strip under the tabs, so the footer never jumps as the
## strip fills and empties on hover.
const DESCRIPTION_HEIGHT: float = 18.0
## Read at the caption size, not smaller: the strip is the only place a row's help appears, so
## it has to be as legible as the row it explains rather than a footnote under it.
const DESCRIPTION_FONT_SIZE: int = 12
const DESCRIPTION_COLOR: Color = Color(0.80, 0.86, 0.94, 1.0)

## The gauge: a strip of mutually exclusive stops, one width each. Wider than a row's control
## column on purpose, because it is one control rather than five - five stops of the column's
## 190 px would leave "1.25×" four pixels of air on each side and read as a squeezed label
## rather than a stop. The strip still ends on the column's own right edge, which is what keeps
## the page's controls one line down the side.
const SEGMENT_BAR_WIDTH: float = 232.0
## Tall enough to match a switch beside a 12 px caption, so the gauge sits on the same line of
## the page as every other control rather than a few pixels taller than them.
const SEGMENT_HEIGHT: float = 22.0
## A hairline between two stops. Wider and the strip reads as five buttons; none and the stop
## beside the lit one looks like part of it.
const SEGMENT_SEPARATION: int = 2
const SEGMENT_FONT_SIZE: int = 12
## A lit stop borrows the quick-cast chip's own "this toggle is on" tone, so a speed the player
## picked reads as the same kind of lit chip they already met on the Hotkeys page.
const SEGMENT_ON_BG: Color = HotkeysTabView.BOLT_ON_BG
const SEGMENT_ON_BORDER: Color = HotkeysTabView.BOLT_ON_BORDER
const SEGMENT_ON_COLOR: Color = HotkeysTabView.QUICK_CAST_ON_COLOR
#endregion

#region Public Methods
## Opens a group under a highlighted heading band, the way the Hotkeys page opens one above
## its tiles. The band and its gap live in HudOptionsChrome, so every page of the window -
## and the tab strips above them - draw the same heading.
static func add_section(page: VBoxContainer, title: String) -> Label:
	return HudOptionsChrome.add_section(page, title)


## Adds one setting row and returns it, so the caller puts its control in the column.
##
## The caption keeps the pointer (MOUSE_FILTER_PASS) instead of ignoring it: the name of
## the setting is where a player looks for what it does, so that is where its hover text
## has to be reachable.
static func add_row(page: VBoxContainer, caption: String, tooltip: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", ROW_SEPARATION)
	page.add_child(row)

	var label := Label.new()
	label.text = caption
	label.tooltip_text = tooltip
	label.add_theme_font_size_override("font_size", CAPTION_SIZE)
	label.add_theme_color_override("font_color", CAPTION_COLOR)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(label)
	return row


## An on/off switch for a row's control column.
##
## The project theme has no checkbox icons of its own, and the built-in unchecked box is
## drawn in the panel's own near-black, so an off switch disappeared. The control border
## and a fill one step lighter than the panel are what make the state legible; the icon
## still carries whether it is on.
static func make_check(tooltip: String) -> CheckBox:
	var box := CheckBox.new()
	box.tooltip_text = tooltip
	box.custom_minimum_size = CHECK_SIZE
	box.expand_icon = true
	style_control(box)
	return box


## A row of mutually exclusive stops of one width each - the Battle Speed gauge. Every stop is
## on screen at once (a stepper would hide the in-between stops behind presses) and they share
## one `ButtonGroup`, so the engine draws the lit one and a press on the lit stop leaves it lit.
## The caller must refresh each stop's own pressed state rather than trusting the group: a
## programmatic `set_pressed_no_signal()` bypasses the group, and two lit stops would render an
## unexplainable state.
static func make_segment_bar(
	row: HBoxContainer, tooltip: String, labels: Array[String], on_selected: Callable
) -> Array[Button]:
	var bar := HBoxContainer.new()
	bar.name = "SegmentBar"
	bar.add_theme_constant_override("separation", SEGMENT_SEPARATION)
	bar.custom_minimum_size = Vector2(SEGMENT_BAR_WIDTH, 0.0)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_END
	bar.tooltip_text = tooltip
	row.add_child(bar)
	var group := ButtonGroup.new()
	var stops: Array[Button] = []
	for index: int in range(labels.size()):
		var stop: Button = _make_segment_stop(tooltip, labels[index], group, index, on_selected)
		bar.add_child(stop)
		stops.append(stop)
	return stops


## A dropdown sized to the control column and wearing the same chrome as the switches.
##
## It is `CanvasDropdown` rather than an `OptionButton` because the engine's own list is an embedded
## popup window, resampled onto the board at whatever scale the canvas is drawn at - soft text on
## any monitor that is not exactly the 1280x720 design frame. `Scenes/HUD/CanvasDropdown.gd` draws
## the list on the board instead.
static func make_dropdown(tooltip: String) -> CanvasDropdown:
	var dropdown := CanvasDropdown.new()
	dropdown.tooltip_text = tooltip
	dropdown.custom_minimum_size = Vector2(CONTROL_WIDTH, 0.0)
	dropdown.size_flags_horizontal = Control.SIZE_SHRINK_END
	style_dropdown(dropdown)
	return dropdown


## The dropdown's chrome: the control box every other row uses, with the right margin widened so
## the arrow `CanvasDropdown` draws has room of its own and a long entry elides before it.
static func style_dropdown(dropdown: CanvasDropdown) -> void:
	style_control(dropdown)
	for state: String in CONTROL_STATES:
		var box: StyleBoxFlat = _control_box(state)
		box.content_margin_right = ARROW_INSET
		dropdown.add_theme_stylebox_override(state, box)


## The `<` value `>` control every cyclic option uses, added to `row` and returned with
## its arrows at child 0 and 2 and its value label at child 1.
static func make_stepper(
	row: HBoxContainer, tooltip: String, on_prev: Callable, on_next: Callable
) -> HBoxContainer:
	var group := HBoxContainer.new()
	group.add_theme_constant_override("separation", STEP_SEPARATION)
	group.custom_minimum_size = Vector2(CONTROL_WIDTH, 0.0)
	group.size_flags_horizontal = Control.SIZE_SHRINK_END
	row.add_child(group)
	group.add_child(make_step_button(STEP_PREV_TEXT, tooltip, on_prev))
	group.add_child(_make_value_label())
	group.add_child(make_step_button(STEP_NEXT_TEXT, tooltip, on_next))
	return group


## One arrow of a stepper.
static func make_step_button(text: String, tooltip: String, handler: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.tooltip_text = tooltip
	button.custom_minimum_size = STEP_BUTTON_SIZE
	button.add_theme_font_size_override("font_size", VALUE_SIZE)
	button.pressed.connect(handler)
	style_control(button)
	return button


## A right-aligned value label, the same shape the Sound page gives its readouts.
static func make_readout(width: float) -> Label:
	var readout := Label.new()
	readout.add_theme_font_size_override("font_size", VALUE_SIZE)
	readout.add_theme_color_override("font_color", VALUE_COLOR)
	readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	readout.custom_minimum_size = Vector2(width, 0.0)
	readout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return readout


## Wraps a page so its rows scroll instead of clipping when the window is short (150% UI scale
## on 720p leaves a viewport shorter than the options window, drawing rows over the footer).
## Sideways scrolling stays off and `follow_focus` is on, so a Tab/pad focus scrolls into view.
## The wrapper takes the tab title, because a TabContainer labels a page by its node's name.
static func wrap_scrollable(page: Control, title: String) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.name = title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.name = title
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(page)
	return scroll


## Gives a button-shaped control the panel's chrome, so it is the same surface as a
## keycap instead of a rounded widget from the built-in theme - and makes it a real Tab
## stop, because a page a keyboard can see but cannot reach is not an option at all.
static func style_control(control: Control) -> void:
	control.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state: String in CONTROL_STATES:
		control.add_theme_stylebox_override(state, _control_box(state))
	attach_focus_ring(control)


## Puts the window's focus ring on a control built outside this file - a slider, an icon
## button, the window's own footer - so every focusable thing in the window is reachable
## and says where the keyboard or pad is.
static func attach_focus_ring(control: Control) -> void:
	HotkeysTabView.attach_focus_ring(control)


## The one-line strip the options window shows the hovered or focused setting's help in.
## Drawn once by the window and filled by the page's own controls, so a hover explains a row
## without opening a slab over the row beside it.
static func make_description_strip() -> Label:
	var strip := Label.new()
	strip.name = "DescriptionStrip"
	strip.text = ""
	strip.add_theme_font_size_override("font_size", DESCRIPTION_FONT_SIZE)
	strip.add_theme_color_override("font_color", DESCRIPTION_COLOR)
	strip.custom_minimum_size = Vector2(0.0, DESCRIPTION_HEIGHT)
	strip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	strip.clip_text = true
	strip.autowrap_mode = TextServer.AUTOWRAP_OFF
	# LAYOUT: one line, so a long translation ends in an ellipsis instead of a chopped word.
	strip.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return strip


## Shows `payload`'s body - the line after its title - in the strip.
static func show_description(strip: Label, payload: String) -> void:
	if strip == null:
		return
	var body: String = payload.strip_edges()
	var line_break: int = body.find("\n")
	if line_break >= 0:
		body = body.substr(line_break + 1).strip_edges()
	strip.text = body


## Empties the strip.
static func clear_description(strip: Label) -> void:
	if strip == null:
		return
	strip.text = ""


## Routes every help-carrying control under `root` into the strip instead of a floating slab,
## so the pointer never opens a box over the row it is describing.
static func adopt_help(root: Node, strip: Label) -> void:
	if root == null or strip == null:
		return
	for node: Node in root.find_children("*", "Control", true, false):
		var control: Control = node as Control
		if control == null:
			continue
		if control.has_meta(HudTooltipOverlay.TOOLTIP_FOOTER_META):
			continue
		# ADOPT: every control, so a tooltip filled later (MSAA, Mute) still reads in the strip.
		control.set_meta(HudTooltipOverlay.TOOLTIP_FOOTER_META, true)
		control.mouse_entered.connect(
			func() -> void: show_description(strip, control.tooltip_text)
		)
		control.focus_entered.connect(
			func() -> void: show_description(strip, control.tooltip_text)
		)
#endregion


#region Private Methods
# REUSE: toggle draws its lit state from the engine pressed box; no re-styling.
static func _make_segment_stop(
	tooltip: String, label: String, group: ButtonGroup, index: int, on_selected: Callable
) -> Button:
	var stop := Button.new()
	stop.name = "Stop" + str(index + 1)
	stop.text = label
	stop.tooltip_text = tooltip
	stop.toggle_mode = true
	stop.button_group = group
	stop.custom_minimum_size = Vector2(0.0, SEGMENT_HEIGHT)
	stop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stop.add_theme_font_size_override("font_size", SEGMENT_FONT_SIZE)
	stop.pressed.connect(on_selected.bind(index))
	_style_segment(stop)
	return stop


static func _style_segment(stop: Button) -> void:
	for state: String in CONTROL_STATES:
		stop.add_theme_stylebox_override(state, _segment_box(state))
	stop.add_theme_color_override("font_color", CAPTION_COLOR)
	stop.add_theme_color_override("font_hover_color", VALUE_COLOR)
	stop.add_theme_color_override("font_focus_color", VALUE_COLOR)
	stop.add_theme_color_override("font_pressed_color", SEGMENT_ON_COLOR)
	stop.add_theme_color_override("font_hover_pressed_color", SEGMENT_ON_COLOR)
	stop.add_theme_color_override("font_disabled_color", CAPTION_COLOR)
	attach_focus_ring(stop)


static func _segment_box(state: String) -> StyleBoxFlat:
	var box: StyleBoxFlat = _control_box(state)
	if state == "pressed" or state == "hover_pressed":
		box.bg_color = SEGMENT_ON_BG
		box.border_color = SEGMENT_ON_BORDER
	return box


static func _make_value_label() -> Label:
	var value := Label.new()
	value.add_theme_font_size_override("font_size", VALUE_SIZE)
	value.add_theme_color_override("font_color", VALUE_COLOR)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return value


static func _control_box(state: String) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = _control_fill(state)
	box.border_color = _control_edge(state)
	box.set_border_width_all(BORDER_WIDTH)
	box.set_corner_radius_all(CORNER_RADIUS)
	box.content_margin_left = 4.0
	box.content_margin_right = 4.0
	box.content_margin_top = 2.0
	box.content_margin_bottom = 2.0
	return box


static func _control_fill(state: String) -> Color:
	if state == "disabled":
		return CONTROL_DISABLED_BG
	if state == "pressed" or state == "hover_pressed":
		return CONTROL_PRESSED_BG
	if state == "hover":
		return CONTROL_HOVER_BG
	return CONTROL_BG


static func _control_edge(state: String) -> Color:
	if state == "disabled":
		return CONTROL_DISABLED_BORDER
	if state == "hover" or state == "pressed" or state == "hover_pressed":
		return CONTROL_ACTIVE_BORDER
	return CONTROL_BORDER
#endregion
