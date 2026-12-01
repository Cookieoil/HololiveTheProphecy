class_name SoundTabView
extends VBoxContainer
## The Sound page of the options window: one row per audio bus, with the readout the
## reference options screen shows, a mute button beside each slider, and the two global
## switches underneath.
##
## View-only, like every other page here: it renders the mixer snapshot it is handed and asks
## for a change with a typed signal. BattleScene owns the AudioSettings and the AudioManager,
## so a slider drag previews the mix live while Cancel can still put the previous one back.
##
## The readout is what makes a slider's position legible at a glance, and a muted channel dims
## its number and swaps the speaker glyph - so a silence is visible without hovering the
## button that caused it.

#region Signals
## A slider moved. `linear` is the normalised volume, 0.0 to 1.0.
signal volume_changed(bus: String, linear: float)
## A channel's mute button was toggled.
signal bus_mute_toggled(bus: String, muted: bool)
## "Disable All Sound" was toggled.
signal mute_all_toggled(muted: bool)
## "Mute When Unfocused" was toggled.
signal mute_unfocused_toggled(muted: bool)
#endregion

#region Constants
## The tab title, and the node name the TabContainer shows as the tab label.
const TAB_TITLE: String = "Sound"
const SLIDER_MIN_WIDTH: float = 260.0
const READOUT_WIDTH: float = 34.0
const MUTE_BUTTON_SIZE: Vector2 = Vector2(28.0, 28.0)
const ROW_SEPARATION: int = 8
const CAPTION_SIZE: int = 12
const VALUE_SIZE: int = 12
const BUTTON_STATES: Array[String] = ["normal", "hover", "pressed", "disabled"]
const SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR
const READOUT_COLOR: Color = DebugMenuPopup.READOUT_COLOR
## A muted channel's number, so silence reads as a state rather than as a volume of zero.
const MUTED_COLOR: Color = Color(1.0, 0.72, 0.35)
## Icon buttons draw no chrome, so hovering brightens the glyph instead - the same cue the
## top-bar icons give.
const ICON_HOVER_TINT: Color = Color(1.25, 1.25, 1.25)

const MUTE_ALL_TEXT: String = "Disable All Sound"
const MUTE_UNFOCUSED_TEXT: String = "Mute When Unfocused"
## Placeholder art: the two Godot logos stand in for the speaker glyphs until the real mute /
## unmute icons are drawn. Swapping them is a one-line change here.
const MUTE_ICON: Texture2D = preload("res://Scenes/BattleScene/Assets/icon.svg")
const UNMUTE_ICON: Texture2D = preload("res://Scenes/BattleScene/Assets/icon2.png")
#endregion

#region Public Variables
## Per-bus widgets, keyed by bus name. Exposed so a test can drive a real slider instead of
## reaching into private state.
var sliders: Dictionary = {}
var mute_buttons: Dictionary = {}
var readouts: Dictionary = {}
## The two global switches.
var mute_all_box: CheckBox
var mute_unfocused_box: CheckBox
#endregion

#region Private Variables
# True while `refresh()` is writing into the widgets: a programmatic slider move must not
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
## Pushes a snapshot (AudioSettings.to_dict()) into the widgets without emitting any change
## signal, so a refresh from the scene is never mistaken for a player edit.
func refresh(snapshot: Dictionary) -> void:
	_syncing = true
	_apply_volumes(snapshot)
	_apply_mutes(snapshot)
	_syncing = false
#endregion



#region Private Methods
func _build_layout() -> void:
	for bus: String in AudioSettings.ALL_BUSES:
		_build_channel_row(bus)

	var switches := HBoxContainer.new()
	switches.add_theme_constant_override("separation", 18)
	add_child(switches)

	mute_all_box = _make_check(
		MUTE_ALL_TEXT,
		"Disable All Sound\nSilence every channel without losing the slider positions."
	)
	mute_all_box.toggled.connect(_on_mute_all_toggled)
	switches.add_child(mute_all_box)

	mute_unfocused_box = _make_check(
		MUTE_UNFOCUSED_TEXT,
		"Mute When Unfocused\nSilence the game while another window has focus."
	)
	mute_unfocused_box.toggled.connect(_on_mute_unfocused_toggled)
	switches.add_child(mute_unfocused_box)


func _build_channel_row(bus: String) -> void:
	var block := VBoxContainer.new()
	block.add_theme_constant_override("separation", 2)
	add_child(block)

	var caption := HBoxContainer.new()
	block.add_child(caption)

	var title := _make_label(_bus_title(bus), CAPTION_SIZE, SECTION_COLOR)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.add_child(title)

	var readout := _make_label("0", VALUE_SIZE, READOUT_COLOR)
	readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	readout.custom_minimum_size = Vector2(READOUT_WIDTH, 0.0)
	caption.add_child(readout)
	readouts[bus] = readout

	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", ROW_SEPARATION)
	block.add_child(controls)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = float(AudioSettings.PERCENT_MAX)
	slider.step = 1.0
	slider.value = 0.0
	SettingsRowChrome.attach_focus_ring(slider)
	HudOptionsChrome.style_slider(slider)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(SLIDER_MIN_WIDTH, 0.0)
	slider.tooltip_text = "%s\nDrag to set the %s channel." % [_bus_title(bus), bus]
	slider.value_changed.connect(_on_slider_changed.bind(bus))
	controls.add_child(slider)
	sliders[bus] = slider

	var mute := Button.new()
	mute.toggle_mode = true
	mute.icon = UNMUTE_ICON
	mute.expand_icon = true
	mute.custom_minimum_size = MUTE_BUTTON_SIZE
	mute.tooltip_text = "Mute %s" % bus
	SettingsRowChrome.attach_focus_ring(mute)
	var flat := StyleBoxEmpty.new()
	for state: String in BUTTON_STATES:
		mute.add_theme_stylebox_override(state, flat)
	mute.mouse_entered.connect(func() -> void: mute.self_modulate = ICON_HOVER_TINT)
	mute.mouse_exited.connect(func() -> void: mute.self_modulate = Color.WHITE)
	mute.toggled.connect(_on_mute_toggled.bind(bus))
	controls.add_child(mute)
	mute_buttons[bus] = mute


func _make_check(text: String, tooltip: String) -> CheckBox:
	var box := CheckBox.new()
	box.text = text
	box.tooltip_text = tooltip
	SettingsRowChrome.attach_focus_ring(box)
	return box


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _bus_title(bus: String) -> String:
	var raw: Variant = AudioSettings.BUS_TITLES.get(bus)
	if raw is String:
		var title: String = raw
		return title
	return bus


func _slider_for(bus: String) -> HSlider:
	var raw: Variant = sliders.get(bus)
	if raw is HSlider:
		var slider: HSlider = raw
		return slider
	return null


func _mute_button_for(bus: String) -> Button:
	var raw: Variant = mute_buttons.get(bus)
	if raw is Button:
		var button: Button = raw
		return button
	return null


func _apply_volumes(snapshot: Dictionary) -> void:
	var raw: Variant = snapshot.get("volumes")
	if not raw is Dictionary:
		return
	var volumes: Dictionary = raw
	for bus: String in AudioSettings.ALL_BUSES:
		if not volumes.has(bus):
			continue
		var percent: int = _percent_of(volumes.get(bus))
		var slider: HSlider = _slider_for(bus)
		if slider != null:
			slider.value = float(percent)
		_apply_readout(bus, percent)


func _apply_mutes(snapshot: Dictionary) -> void:
	var raw: Variant = snapshot.get("mutes")
	if raw is Dictionary:
		var mutes: Dictionary = raw
		for bus: String in AudioSettings.ALL_BUSES:
			if not mutes.has(bus):
				continue
			var muted: bool = _truthy(mutes.get(bus))
			var button: Button = _mute_button_for(bus)
			if button != null:
				button.button_pressed = muted
			_style_mute_button(bus, muted)
	if mute_all_box != null:
		mute_all_box.button_pressed = _truthy(snapshot.get("mute_all"))
	if mute_unfocused_box != null:
		mute_unfocused_box.button_pressed = _truthy(snapshot.get("mute_when_unfocused"))


func _apply_readout(bus: String, percent: int) -> void:
	var raw: Variant = readouts.get(bus)
	if not raw is Label:
		return
	var label: Label = raw
	label.text = str(percent)


func _style_mute_button(bus: String, muted: bool) -> void:
	var button: Button = _mute_button_for(bus)
	if button == null:
		return
	button.icon = MUTE_ICON if muted else UNMUTE_ICON
	button.tooltip_text = "Unmute %s" % bus if muted else "Mute %s" % bus
	var raw: Variant = readouts.get(bus)
	if raw is Label:
		var readout: Label = raw
		readout.add_theme_color_override("font_color", MUTED_COLOR if muted else READOUT_COLOR)


func _percent_of(raw: Variant) -> int:
	var linear: float = 0.0
	if raw is float:
		var float_value: float = raw
		linear = float_value
	elif raw is int:
		var int_value: int = raw
		linear = float(int_value)
	var scaled: float = clampf(linear, 0.0, 1.0) * float(AudioSettings.PERCENT_MAX)
	return clampi(int(roundf(scaled)), 0, AudioSettings.PERCENT_MAX)


func _truthy(raw: Variant) -> bool:
	if raw is bool:
		var bool_value: bool = raw
		return bool_value
	if raw is int:
		var int_value: int = raw
		return int_value != 0
	if raw is float:
		var float_value: float = raw
		return not is_zero_approx(float_value)
	return false
#endregion


#region Signal Handlers
func _on_slider_changed(value: float, bus: String) -> void:
	if _syncing:
		return
	var percent: int = clampi(int(roundf(value)), 0, AudioSettings.PERCENT_MAX)
	_apply_readout(bus, percent)
	volume_changed.emit(bus, float(percent) / float(AudioSettings.PERCENT_MAX))


func _on_mute_toggled(pressed: bool, bus: String) -> void:
	if _syncing:
		return
	_style_mute_button(bus, pressed)
	bus_mute_toggled.emit(bus, pressed)


func _on_mute_all_toggled(pressed: bool) -> void:
	if _syncing:
		return
	mute_all_toggled.emit(pressed)


func _on_mute_unfocused_toggled(pressed: bool) -> void:
	if _syncing:
		return
	mute_unfocused_toggled.emit(pressed)
#endregion
