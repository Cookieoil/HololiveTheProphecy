class_name AccessibilityTabView
extends VBoxContainer
## The Accessibility page of the options window: colour-blind correction and its
## strength, UI scale, reduced motion, reduced flashes and high-contrast text.
##
## View-only, like every other page here: it renders the AccessibilitySettings it is
## handed and asks for a change with a typed signal. DisplayOptionBinding owns the
## record and applies it, so Cancel can put the previous preferences back. Every row
## and its chrome comes from Scenes/HUD/SettingsRowChrome.gd, so a switch or a stepper
## here is the same widget as the one on the Graphics page.
##
## The window's own "Restore Defaults" puts both records back, so the page does not
## repeat it, and the strength row dims itself while the correction is off: a slider
## that still looks live but changes nothing is worse than one that reads as waiting.

#region Signals
## A control changed. The payload is a fresh AccessibilitySettings.to_dict().
signal settings_changed(snapshot: Dictionary)
#endregion

#region Constants
const TAB_TITLE: String = "Accessibility"
const VISION_SECTION: String = "Vision"
const READING_SECTION: String = "Reading"
const MOTION_SECTION: String = "Motion"
const SLIDER_MIN_WIDTH: float = 220.0
const READOUT_WIDTH: float = 40.0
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
	add_theme_constant_override("separation", HudOptionsChrome.PAGE_SEPARATION)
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
	SettingsRowChrome.add_section(self, VISION_SECTION)
	_build_colorblind_row()
	_build_intensity_row()
	_build_high_contrast_row()
	SettingsRowChrome.add_section(self, READING_SECTION)
	_build_scale_row()
	SettingsRowChrome.add_section(self, MOTION_SECTION)
	_build_reduced_motion_row()
	_build_reduce_flashes_row()


func _build_colorblind_row() -> void:
	var tip: String = "Colour-Blind Mode\nCorrect the palette for the type of colour vision you have."
	var row: HBoxContainer = SettingsRowChrome.add_row(self, "Colour-Blind Mode", tip)
	var group: HBoxContainer = SettingsRowChrome.make_stepper(
		row, tip, _on_colorblind_prev, _on_colorblind_next
	)
	colorblind_prev = group.get_child(0) as Button
	colorblind_label = group.get_child(1) as Label
	colorblind_next = group.get_child(2) as Button


func _build_intensity_row() -> void:
	var tip: String = "Correction Strength\nHow strongly the correction is mixed in."
	var row: HBoxContainer = SettingsRowChrome.add_row(self, "Correction Strength", tip)
	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", SettingsRowChrome.READOUT_SEPARATION)
	controls.size_flags_horizontal = Control.SIZE_SHRINK_END
	row.add_child(controls)

	intensity_slider = HSlider.new()
	intensity_slider.min_value = 0.0
	intensity_slider.max_value = 100.0
	intensity_slider.step = 1.0
	SettingsRowChrome.attach_focus_ring(intensity_slider)
	HudOptionsChrome.style_slider(intensity_slider)
	intensity_slider.custom_minimum_size = Vector2(SLIDER_MIN_WIDTH, 0.0)
	intensity_slider.tooltip_text = tip
	intensity_slider.value_changed.connect(_on_intensity_changed)
	controls.add_child(intensity_slider)

	intensity_readout = SettingsRowChrome.make_readout(READOUT_WIDTH)
	controls.add_child(intensity_readout)


func _build_high_contrast_row() -> void:
	var tip: String = "High-Contrast Text\nBrighten the battle log, tooltips and enemy intents."
	var row: HBoxContainer = SettingsRowChrome.add_row(self, "High-Contrast Text", tip)
	high_contrast_check = SettingsRowChrome.make_check(tip)
	high_contrast_check.toggled.connect(_on_high_contrast_toggled)
	row.add_child(high_contrast_check)


func _build_scale_row() -> void:
	var tip: String = "UI Scale\nEnlarge the interface for easier reading."
	var row: HBoxContainer = SettingsRowChrome.add_row(self, "UI Scale", tip)
	var group: HBoxContainer = SettingsRowChrome.make_stepper(
		row, tip, _on_scale_prev, _on_scale_next
	)
	scale_prev = group.get_child(0) as Button
	scale_label = group.get_child(1) as Label
	scale_next = group.get_child(2) as Button


func _build_reduced_motion_row() -> void:
	var tip: String = "Reduced Motion\nSkip the deal, merge, hover, slide and cutscene motion."
	var row: HBoxContainer = SettingsRowChrome.add_row(self, "Reduced Motion", tip)
	reduced_motion_check = SettingsRowChrome.make_check(tip)
	reduced_motion_check.toggled.connect(_on_reduced_motion_toggled)
	row.add_child(reduced_motion_check)


func _build_reduce_flashes_row() -> void:
	var tip: String = "Reduce Screen Flashes\nSuppress the hit, shield, cast-burst and death flashes."
	var row: HBoxContainer = SettingsRowChrome.add_row(self, "Reduce Screen Flashes", tip)
	reduce_flashes_check = SettingsRowChrome.make_check(tip)
	reduce_flashes_check.toggled.connect(_on_reduce_flashes_toggled)
	row.add_child(reduce_flashes_check)


func _apply_values(settings: AccessibilitySettings) -> void:
	if colorblind_label != null:
		colorblind_label.text = settings.colorblind_title()
	var correcting: bool = settings.colorblind_mode != AccessibilitySettings.COLORBLIND_OFF
	if intensity_slider != null:
		intensity_slider.set_value_no_signal(settings.colorblind_intensity * 100.0)
		intensity_slider.editable = correcting
		_apply_inactive(intensity_slider, not correcting)
	if intensity_readout != null:
		intensity_readout.text = "%d%%" % int(roundf(settings.colorblind_intensity * 100.0))
		_apply_inactive(intensity_readout, not correcting)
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


# A control waiting on another setting has to look like it is waiting: an editable-looking
# strength slider beside the mode "Off" invited a drag that changed nothing.
func _apply_inactive(control: Control, inactive: bool) -> void:
	control.modulate.a = SettingsRowChrome.INACTIVE_ALPHA if inactive else 1.0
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
#endregion
