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
##
## The heading band, its gap and the slider handle live here too: each is chrome several pages
## have to agree on, and the engine's own slider grabber is a semi-transparent smudge.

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

## Vertical space above a heading that does not open the page. A VBoxContainer has one
## separation for every child, so the wider gap between groups is its own node - and
## `PAGE_SEPARATION` is that child's own separation, which is why the gap is measured on top
## of it rather than instead of it.
const SECTION_GAP: int = 4
## The gap between the bands, rows and switches on one options page.
const PAGE_SEPARATION: int = 4

## The slider handle. A disc drawn at full alpha, since the engine's own grabber art is
## semi-transparent and the panel showed through the one control the player is meant to grab.
const GRABBER_RADIUS: float = 6.5
const GRABBER_COLOR: Color = UiPalette.READOUT_COLOR
const GRABBER_HIGHLIGHT: Color = Color(1.0, 1.0, 1.0)
const GRABBER_DISABLED: Color = Color(0.42, 0.47, 0.54)
const GRABBER_RIM: Color = Color(0.05, 0.07, 0.10)
#endregion

#region Private Variables
static var _grabber_textures: Dictionary = {}
#endregion


#region Public Methods
## Opens a group under a highlighted heading band, the way the Hotkeys page opens one above
## its tiles. The band and its gap live here, so every page of the window draws the same
## heading.
static func add_section(page: VBoxContainer, title: String) -> Label:
	if page.get_child_count() > 0:
		page.add_child(make_gap())
	var band := PanelContainer.new()
	band.name = "Section" + node_suffix(title)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.theme_type_variation = &"HudSectionBand"
	page.add_child(band)

	var label := Label.new()
	label.text = title
	label.theme_type_variation = &"HudSectionLabel"
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.add_child(label)
	return label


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


## The gap that separates one group from the group above it.
static func make_gap() -> Control:
	var gap := Control.new()
	gap.name = "SectionGap"
	gap.custom_minimum_size = Vector2(0.0, float(SECTION_GAP))
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return gap


## A stable node suffix for a heading, so tooling can name the group a row sits in.
static func node_suffix(title: String) -> String:
	return title.replace(" ", "").replace("&", "")


## Swaps a slider's grabber for a fully opaque disc, and pairs it with a hover and a disabled
## disc drawn by the same routine so the handle keeps one size as the pointer finds it.
static func style_slider(slider: HSlider) -> void:
	slider.add_theme_icon_override("grabber", grabber_texture(GRABBER_COLOR))
	slider.add_theme_icon_override("grabber_highlight", grabber_texture(GRABBER_HIGHLIGHT))
	slider.add_theme_icon_override("grabber_disabled", grabber_texture(GRABBER_DISABLED))


## A filled disc for a slider handle, cached so every slider in the window shares one upload
## per tone. The edge is anti-aliased and the interior is fully opaque.
static func grabber_texture(color: Color) -> ImageTexture:
	var cached: Variant = _grabber_textures.get(color)
	if cached is ImageTexture:
		var texture: ImageTexture = cached
		return texture
	var radius: float = GRABBER_RADIUS
	var side: int = int(radius * 2.0) + 1
	var image: Image = Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	var centre := Vector2(radius, radius)
	for y: int in range(side):
		for x: int in range(side):
			var distance: float = (Vector2(float(x), float(y)) - centre).length()
			var coverage: float = clampf(radius + 0.5 - distance, 0.0, 1.0)
			if coverage <= 0.0:
				continue
			var pixel: Color = GRABBER_RIM if distance > radius - 1.5 else color
			pixel.a = coverage
			image.set_pixel(x, y, pixel)
	var made: ImageTexture = ImageTexture.create_from_image(image)
	_grabber_textures[color] = made
	return made


## Puts the window's focus ring on a control built outside this file - a slider, the window's
## own footer - so every focusable thing in the window is reachable and says where the
## keyboard or pad is.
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
## so the pointer never opens a box over the row it is describing. A valid `on_show` receives
## the payload instead of writing `strip`, so the window keeps its own gate in one place.
static func adopt_help(root: Node, strip: Label, on_show: Callable = Callable()) -> void:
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
		control.mouse_entered.connect(func() -> void: _help_for(control, strip, on_show))
		control.focus_entered.connect(func() -> void: _help_for(control, strip, on_show))
#endregion


#region Private Methods
static func _help_for(control: Control, strip: Label, on_show: Callable) -> void:
	var anchor: Control = control
	while anchor != null and anchor.tooltip_text.strip_edges().is_empty():
		anchor = anchor.get_parent_control()
	if anchor == null:
		return
	if on_show.is_valid():
		on_show.call(anchor.tooltip_text)
		return
	show_description(strip, anchor.tooltip_text)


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
