class_name SettingsRowChrome
extends RefCounted
## Shared row layout for the record-backed options pages.
##
## Graphics and Accessibility are two pages of one window, so a setting on either page has to
## be the same widget: a caption on the left, the control in a right-aligned column of one
## width, and a section heading above each group. The look is the shared HUD theme's -
## `HudSectionBand`, `HudSectionLabel`, `HudRowCaption`, `HudRowReadout`, `HudRowControl`,
## `HudRowStepButton`, `HudRowCheck`, `HudRowDropdown` and `HudSegmentButton` - so a switch
## here reads as the same pressable thing as a keycap on the Hotkeys page without a
## `StyleBoxFlat` in code.

#region Constants
## Every row's control column. One width for dropdowns, steppers and switches is what
## makes the right edge a single line instead of a ragged one.
const CONTROL_WIDTH: float = 190.0
## A switch tall enough to be a real pointer target beside a 12 px caption.
const CHECK_SIZE: Vector2 = Vector2(22.0, 22.0)
const STEP_BUTTON_SIZE: Vector2 = Vector2(26.0, 22.0)
const STEP_SEPARATION: int = 4
const READOUT_SEPARATION: int = 8
const ROW_SEPARATION: int = 6
## How far a control that is waiting on another setting is dimmed.
const INACTIVE_ALPHA: float = 0.4
const STEP_PREV_TEXT: String = "<"
const STEP_NEXT_TEXT: String = ">"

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
	label.theme_type_variation = &"HudRowCaption"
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
	box.theme_type_variation = &"HudRowCheck"
	box.focus_mode = Control.FOCUS_ALL
	box.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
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
	dropdown.theme_type_variation = &"HudRowDropdown"
	dropdown.focus_mode = Control.FOCUS_ALL
	dropdown.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return dropdown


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
	button.theme_type_variation = &"HudRowStepButton"
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(handler)
	return button


## A right-aligned value label, the same shape the Sound page gives its readouts.
static func make_readout(width: float) -> Label:
	var readout := Label.new()
	readout.theme_type_variation = &"HudRowReadout"
	readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	readout.custom_minimum_size = Vector2(width, 0.0)
	readout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return readout


## Puts the window's focus ring on a control built outside this file - a slider, the window's
## own footer - so every focusable thing in the window is reachable and says where the
## keyboard or pad is.
static func attach_focus_ring(control: Control) -> void:
	HotkeysTabView.attach_focus_ring(control)
#endregion


#region Private Methods
static func _make_segment_stop(
	tooltip: String, label: String, group: ButtonGroup, index: int, on_selected: Callable
) -> Button:
	var stop := Button.new()
	stop.name = "Stop" + str(index + 1)
	stop.text = label
	stop.tooltip_text = tooltip
	stop.theme_type_variation = &"HudSegmentButton"
	stop.toggle_mode = true
	stop.button_group = group
	stop.custom_minimum_size = Vector2(0.0, SEGMENT_HEIGHT)
	stop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stop.focus_mode = Control.FOCUS_ALL
	stop.pressed.connect(on_selected.bind(index))
	return stop


static func _make_value_label() -> Label:
	var value := Label.new()
	value.theme_type_variation = &"HudRowReadout"
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return value
#endregion
