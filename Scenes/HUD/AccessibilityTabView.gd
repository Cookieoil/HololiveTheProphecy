class_name AccessibilityTabView
extends VBoxContainer
## The Accessibility page of the options window: colour-blind correction and its
## strength, UI scale, reduced motion, reduced flashes and high-contrast text.
##
## View-only, like every other page here: it renders the AccessibilitySettings it is
## handed and asks for a change with a typed signal. DisplayOptionBinding owns the
## record and applies it, so Cancel can put the previous preferences back.

#region Signals
## A control changed. The payload is a fresh AccessibilitySettings.to_dict().
signal settings_changed(snapshot: Dictionary)
## The page's own "Reset to Default" was pressed.
signal reset_requested()
#endregion

#region Constants
const TAB_TITLE: String = "Accessibility"
const ROW_SEPARATION: int = 6
const DIVIDER_HEIGHT: int = 1
const DIVIDER_COLOR: Color = Color(0.45, 0.78, 0.95, 0.22)
const CAPTION_SIZE: int = 12
const STEP_SIZE: int = 12
const SECTION_SIZE: int = 11
const CAPTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR
const VALUE_COLOR: Color = DebugMenuPopup.TITLE_COLOR
const SECTION_COLOR: Color = Color(0.55, 0.86, 0.95)
const STEP_BUTTON_SIZE: Vector2 = Vector2(26.0, 22.0)
const STEP_LEFT_TEXT: String = "<"
const STEP_RIGHT_TEXT: String = ">"
const VALUE_MIN_WIDTH: float = 120.0
const SLIDER_MIN_WIDTH: float = 220.0
const READOUT_WIDTH: float = 40.0
const RESET_TEXT: String = "Reset to Default"
#endregion

#region Public Variables
## The colour-blind mode stepper's arrows and its value label.
var colorblind_prev: Button
var colorblind_next: Button
var colorblind_label: Label
## The correction strength slider and its readout.
var intensity_slider: HSlider
var intensity_readout: Label
## The UI-scale stepper's arrows and its value label.
var scale_prev: Button
var scale_next: Button
var scale_label: Label
## The three switches.
var reduced_motion_check: CheckBox
var reduce_flashes_check: CheckBox
var high_contrast_check: CheckBox
## The page's own reset button.
var reset_button: Button
#endregion

#region Private Variables
var _source: AccessibilitySettings
# True while `refresh()` is writing into the widgets: a programmatic move must not
# echo back out as a player edit.
var _syncing: bool = false
#endregion

#region Lifecycle Methods
func _init() -> void:
	name = TAB_TITLE
	add_theme_constant_override("separation", ROW_SEPARATION)
	_build_layout()
#endregion

#region Public Methods
## Pushes a record into the controls without emitting any change signal.
func refresh(settings: AccessibilitySettings) -> void:
	_source = settings
	_syncing = true
	_apply_values(settings)
	_syncing = false
#endregion


#region Private Methods
func _build_layout() -> void:
	_add_section("Vision")
	_build_colorblind_row()
	_build_intensity_row()
	_build_high_contrast_row()
	_add_section("Reading")
	_build_scale_row()
	_add_section("Motion")
	_build_reduced_motion_row()
	_build_reduce_flashes_row()
	_build_reset_row()


func _add_section(title: String) -> void:
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", SECTION_SIZE)
	label.add_theme_color_override("font_color", SECTION_COLOR)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)


func _build_colorblind_row() -> void:
	var tip: String = "Colour-Blind Mode\nCorrect the palette for the type of colour vision you have."
	var row: HBoxContainer = _build_row("Colour-Blind Mode", tip)
	var group: HBoxContainer = _build_stepper_group(row, tip, _on_colorblind_prev, _on_colorblind_next)
	colorblind_prev = group.get_child(0) as Button
	colorblind_label = group.get_child(1) as Label
	colorblind_next = group.get_child(2) as Button


func _build_intensity_row() -> void:
	var tip: String = "Correction Strength\nHow strongly the correction is mixed in."
	var row: HBoxContainer = _build_row("Correction Strength", tip)
	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 8)
	row.add_child(controls)

	intensity_slider = HSlider.new()
	intensity_slider.min_value = 0.0
	intensity_slider.max_value = 100.0
	intensity_slider.step = 1.0
	intensity_slider.focus_mode = Control.FOCUS_NONE
	intensity_slider.custom_minimum_size = Vector2(SLIDER_MIN_WIDTH, 0.0)
	intensity_slider.tooltip_text = tip
	intensity_slider.value_changed.connect(_on_intensity_changed)
	controls.add_child(intensity_slider)

	intensity_readout = Label.new()
	intensity_readout.add_theme_font_size_override("font_size", STEP_SIZE)
	intensity_readout.add_theme_color_override("font_color", VALUE_COLOR)
	intensity_readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	intensity_readout.custom_minimum_size = Vector2(READOUT_WIDTH, 0.0)
	intensity_readout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls.add_child(intensity_readout)


func _build_high_contrast_row() -> void:
	var tip: String = "High-Contrast Text\nDraw the battle log in a brighter, easier-to-read colour."
	var row: HBoxContainer = _build_row("High-Contrast Text", tip)
	high_contrast_check = CheckBox.new()
	high_contrast_check.focus_mode = Control.FOCUS_NONE
	high_contrast_check.tooltip_text = tip
	high_contrast_check.toggled.connect(_on_high_contrast_toggled)
	row.add_child(high_contrast_check)


func _build_scale_row() -> void:
	var tip: String = "UI Scale\nEnlarge the interface for easier reading."
	var row: HBoxContainer = _build_row("UI Scale", tip)
	var group: HBoxContainer = _build_stepper_group(row, tip, _on_scale_prev, _on_scale_next)
	scale_prev = group.get_child(0) as Button
	scale_label = group.get_child(1) as Label
	scale_next = group.get_child(2) as Button


func _build_reduced_motion_row() -> void:
	var tip: String = "Reduced Motion\nSkip the card deal and merge glides."
	var row: HBoxContainer = _build_row("Reduced Motion", tip)
	reduced_motion_check = CheckBox.new()
	reduced_motion_check.focus_mode = Control.FOCUS_NONE
	reduced_motion_check.tooltip_text = tip
	reduced_motion_check.toggled.connect(_on_reduced_motion_toggled)
	row.add_child(reduced_motion_check)


func _build_reduce_flashes_row() -> void:
	var tip: String = "Reduce Screen Flashes\nSuppress the hit and auto-select flashes."
	var row: HBoxContainer = _build_row("Reduce Screen Flashes", tip)
	reduce_flashes_check = CheckBox.new()
	reduce_flashes_check.focus_mode = Control.FOCUS_NONE
	reduce_flashes_check.tooltip_text = tip
	reduce_flashes_check.toggled.connect(_on_reduce_flashes_toggled)
	row.add_child(reduce_flashes_check)


func _build_reset_row() -> void:
	var tip: String = "Reset to Default\nPut every accessibility option back where it shipped."
	var row: HBoxContainer = _build_row("Reset to Default", tip)
	reset_button = Button.new()
	reset_button.text = RESET_TEXT
	reset_button.focus_mode = Control.FOCUS_NONE
	reset_button.tooltip_text = tip
	reset_button.pressed.connect(_on_reset_pressed)
	row.add_child(reset_button)


func _build_row(caption: String, tooltip: String) -> HBoxContainer:
	var divider := ColorRect.new()
	divider.color = DIVIDER_COLOR
	divider.custom_minimum_size = Vector2(0.0, float(DIVIDER_HEIGHT))
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(divider)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", ROW_SEPARATION)
	add_child(row)

	var label := Label.new()
	label.text = caption
	label.tooltip_text = tooltip
	label.add_theme_font_size_override("font_size", CAPTION_SIZE)
	label.add_theme_color_override("font_color", CAPTION_COLOR)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	return row


func _build_stepper_group(
	row: HBoxContainer, tooltip: String, on_prev: Callable, on_next: Callable
) -> HBoxContainer:
	var group := HBoxContainer.new()
	group.add_theme_constant_override("separation", 4)
	row.add_child(group)
	group.add_child(_make_step_button(STEP_LEFT_TEXT, tooltip, on_prev))
	var value := Label.new()
	value.add_theme_font_size_override("font_size", STEP_SIZE)
	value.add_theme_color_override("font_color", VALUE_COLOR)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.custom_minimum_size = Vector2(VALUE_MIN_WIDTH, 0.0)
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.add_child(value)
	group.add_child(_make_step_button(STEP_RIGHT_TEXT, tooltip, on_next))
	return group


func _make_step_button(text: String, tooltip: String, handler: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.tooltip_text = tooltip
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = STEP_BUTTON_SIZE
	button.add_theme_font_size_override("font_size", STEP_SIZE)
	button.pressed.connect(handler)
	return button


func _apply_values(settings: AccessibilitySettings) -> void:
	if colorblind_label != null:
		colorblind_label.text = settings.colorblind_title()
	if intensity_slider != null:
		intensity_slider.set_value_no_signal(settings.colorblind_intensity * 100.0)
		intensity_slider.editable = settings.colorblind_mode != AccessibilitySettings.COLORBLIND_OFF
	if intensity_readout != null:
		intensity_readout.text = "%d%%" % int(roundf(settings.colorblind_intensity * 100.0))
	if high_contrast_check != null:
		high_contrast_check.set_pressed_no_signal(settings.high_contrast_text)
	if scale_label != null:
		scale_label.text = settings.scale_title()
	if reduced_motion_check != null:
		reduced_motion_check.set_pressed_no_signal(settings.reduced_motion)
	if reduce_flashes_check != null:
		reduce_flashes_check.set_pressed_no_signal(settings.reduce_flashes)


func _step_colorblind(direction: int) -> void:
	if _syncing or _source == null:
		return
	var next: AccessibilitySettings = _source.copy()
	next.cycle_colorblind(direction)
	settings_changed.emit(next.to_dict())


func _step_scale(direction: int) -> void:
	if _syncing or _source == null:
		return
	var next: AccessibilitySettings = _source.copy()
	next.cycle_scale(direction)
	settings_changed.emit(next.to_dict())
#endregion


#region Signal Handlers
func _on_colorblind_prev() -> void:
	_step_colorblind(-1)


func _on_colorblind_next() -> void:
	_step_colorblind(1)


func _on_intensity_changed(value: float) -> void:
	if _syncing or _source == null:
		return
	var next: AccessibilitySettings = _source.copy()
	next.colorblind_intensity = clampf(value / 100.0, 0.0, 1.0)
	settings_changed.emit(next.to_dict())


func _on_high_contrast_toggled(pressed: bool) -> void:
	if _syncing or _source == null:
		return
	var next: AccessibilitySettings = _source.copy()
	next.high_contrast_text = pressed
	settings_changed.emit(next.to_dict())


func _on_scale_prev() -> void:
	_step_scale(-1)


func _on_scale_next() -> void:
	_step_scale(1)


func _on_reduced_motion_toggled(pressed: bool) -> void:
	if _syncing or _source == null:
		return
	var next: AccessibilitySettings = _source.copy()
	next.reduced_motion = pressed
	settings_changed.emit(next.to_dict())


func _on_reduce_flashes_toggled(pressed: bool) -> void:
	if _syncing or _source == null:
		return
	var next: AccessibilitySettings = _source.copy()
	next.reduce_flashes = pressed
	settings_changed.emit(next.to_dict())


func _on_reset_pressed() -> void:
	reset_requested.emit()
#endregion
