class_name GraphicsTabView
extends VBoxContainer
## The Graphics page of the options window: fullscreen, monitor, resolution, aspect
## ratio, window resizing, VSync, frame cap and MSAA.
##
## View-only, like the Sound and Hotkeys pages: it renders the GraphicsSettings it
## is handed and asks for a change with a typed signal. BattleScene owns the record
## through DisplayOptionBinding, so a dropdown previews the change live while Cancel
## can still put the previous window back.

#region Signals
## A control changed. The payload is a fresh GraphicsSettings.to_dict().
signal settings_changed(snapshot: Dictionary)
## The page's own "Reset to Default" was pressed.
signal reset_requested()
#endregion

#region Constants
const TAB_TITLE: String = "Graphics"
const ROW_SEPARATION: int = 6
const DIVIDER_HEIGHT: int = 1
const DIVIDER_COLOR: Color = Color(0.45, 0.78, 0.95, 0.22)
const CAPTION_SIZE: int = 12
const STEP_SIZE: int = 12
const CAPTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR
const VALUE_COLOR: Color = DebugMenuPopup.TITLE_COLOR
const STEP_BUTTON_SIZE: Vector2 = Vector2(26.0, 22.0)
const STEP_LEFT_TEXT: String = "<"
const STEP_RIGHT_TEXT: String = ">"
const VALUE_MIN_WIDTH: float = 120.0
const DROPDOWN_MIN_WIDTH: float = 190.0
const NONE_TEXT: String = "N/A"
const RESET_TEXT: String = "Reset to Default"
#endregion

#region Public Variables
## The Fullscreen switch, exposed so tooling can click the real control.
var fullscreen_check: CheckBox
## The monitor dropdown.
var display_option: OptionButton
## The windowed-resolution dropdown.
var resolution_option: OptionButton
## The aspect-ratio dropdown.
var aspect_option: OptionButton
## The window-resizing switch.
var resizing_check: CheckBox
## The VSync stepper's arrows and its value label.
var vsync_prev: Button
var vsync_next: Button
var vsync_label: Label
## The frame-cap stepper's arrows and its value label.
var fps_prev: Button
var fps_next: Button
var fps_label: Label
## The MSAA stepper's arrows and its value label.
var msaa_prev: Button
var msaa_next: Button
var msaa_label: Label
## The page's own reset button.
var reset_button: Button
#endregion

#region Private Variables
var _source: GraphicsSettings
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
## Pushes a GraphicsSettings into the controls without emitting a change signal, so
## a refresh from the scene is never mistaken for a player edit.
func refresh(settings: GraphicsSettings, monitor_count: int) -> void:
	_source = settings
	_syncing = true
	_apply_monitors(monitor_count)
	_apply_fullscreen(settings)
	_apply_aspect(settings)
	_apply_resolution(settings)
	_apply_steppers(settings)
	_apply_resizing(settings)
	_syncing = false
#endregion


#region Private Methods
func _build_layout() -> void:
	_build_fullscreen_row()
	_build_display_row()
	_build_resolution_row()
	_build_aspect_row()
	_build_resizing_row()
	_build_vsync_row()
	_build_fps_row()
	_build_msaa_row()
	_build_reset_row()


func _build_fullscreen_row() -> void:
	var tip: String = "Fullscreen\nFill the whole monitor instead of a window."
	var row: HBoxContainer = _build_row("Fullscreen", tip)
	fullscreen_check = CheckBox.new()
	fullscreen_check.focus_mode = Control.FOCUS_NONE
	fullscreen_check.tooltip_text = tip
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	row.add_child(fullscreen_check)


func _build_display_row() -> void:
	var tip: String = "Display Selection\nWhich monitor the game opens on."
	var row: HBoxContainer = _build_row("Display Selection", tip)
	display_option = _make_dropdown(tip)
	display_option.item_selected.connect(_on_display_selected)
	row.add_child(display_option)


func _build_resolution_row() -> void:
	var tip: String = "Windowed Resolution\nThe window size while the game is not fullscreen."
	var row: HBoxContainer = _build_row("Windowed Resolution", tip)
	resolution_option = _make_dropdown(tip)
	resolution_option.item_selected.connect(_on_resolution_selected)
	row.add_child(resolution_option)


func _build_aspect_row() -> void:
	var tip: String = "Aspect Ratio\nWhich window shapes the resolution list offers."
	var row: HBoxContainer = _build_row("Aspect Ratio", tip)
	aspect_option = _make_dropdown(tip)
	aspect_option.item_selected.connect(_on_aspect_selected)
	row.add_child(aspect_option)


func _build_resizing_row() -> void:
	var tip: String = "Window Resizing\nAllow the window to be dragged to a new size."
	var row: HBoxContainer = _build_row("Window Resizing", tip)
	resizing_check = CheckBox.new()
	resizing_check.focus_mode = Control.FOCUS_NONE
	resizing_check.tooltip_text = tip
	resizing_check.toggled.connect(_on_resizing_toggled)
	row.add_child(resizing_check)


func _build_vsync_row() -> void:
	var tip: String = "VSync\nSynchronise the frame rate with the monitor."
	var row: HBoxContainer = _build_row("VSync", tip)
	var group: HBoxContainer = _build_stepper_group(row, tip, _on_vsync_prev, _on_vsync_next)
	vsync_prev = group.get_child(0) as Button
	vsync_label = group.get_child(1) as Label
	vsync_next = group.get_child(2) as Button


func _build_fps_row() -> void:
	var tip: String = "FPS Limit\nThe highest frame rate the game will draw."
	var row: HBoxContainer = _build_row("FPS Limit", tip)
	var group: HBoxContainer = _build_stepper_group(row, tip, _on_fps_prev, _on_fps_next)
	fps_prev = group.get_child(0) as Button
	fps_label = group.get_child(1) as Label
	fps_next = group.get_child(2) as Button


func _build_msaa_row() -> void:
	var tip: String = "MSAA\nSmooth the edges of 2D shapes with multisampling."
	var row: HBoxContainer = _build_row("MSAA", tip)
	var group: HBoxContainer = _build_stepper_group(row, tip, _on_msaa_prev, _on_msaa_next)
	msaa_prev = group.get_child(0) as Button
	msaa_label = group.get_child(1) as Label
	msaa_next = group.get_child(2) as Button


func _build_reset_row() -> void:
	var tip: String = "Reset to Default\nPut every graphics option back where it shipped."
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


func _make_dropdown(tooltip: String) -> OptionButton:
	var dropdown := OptionButton.new()
	dropdown.tooltip_text = tooltip
	dropdown.focus_mode = Control.FOCUS_NONE
	dropdown.custom_minimum_size = Vector2(DROPDOWN_MIN_WIDTH, 0.0)
	return dropdown


func _apply_monitors(monitor_count: int) -> void:
	if display_option == null:
		return
	display_option.clear()
	var count: int = maxi(monitor_count, 1)
	for index: int in range(count):
		display_option.add_item("Monitor (%d)" % (index + 1))
	var wanted: int = 0
	if _source != null:
		wanted = clampi(_source.display_index, 0, count - 1)
	display_option.select(wanted)
	display_option.disabled = count < 2


func _apply_fullscreen(settings: GraphicsSettings) -> void:
	if fullscreen_check == null:
		return
	fullscreen_check.set_pressed_no_signal(settings.fullscreen)


func _apply_aspect(settings: GraphicsSettings) -> void:
	if aspect_option == null:
		return
	aspect_option.clear()
	var selected: int = 0
	for index: int in range(GraphicsSettings.ALL_ASPECTS.size()):
		var aspect: String = GraphicsSettings.ALL_ASPECTS[index]
		aspect_option.add_item(aspect)
		if aspect == settings.aspect_ratio:
			selected = index
	aspect_option.select(selected)


func _apply_resolution(settings: GraphicsSettings) -> void:
	if resolution_option == null:
		return
	resolution_option.clear()
	if settings.fullscreen:
		resolution_option.add_item(NONE_TEXT)
		resolution_option.select(0)
		resolution_option.disabled = true
		return
	resolution_option.disabled = false
	var presets: Array[Vector2i] = GraphicsSettings.resolutions_for(settings.aspect_ratio)
	var selected: int = 0
	for index: int in range(presets.size()):
		var preset: Vector2i = presets[index]
		resolution_option.add_item("%d x %d" % [preset.x, preset.y])
		resolution_option.set_item_metadata(index, preset)
		if preset == settings.resolution:
			selected = index
	resolution_option.select(selected)


func _apply_steppers(settings: GraphicsSettings) -> void:
	if vsync_label != null:
		vsync_label.text = settings.vsync_title()
	if fps_label != null:
		fps_label.text = settings.fps_title()
	if msaa_label != null:
		msaa_label.text = settings.msaa_title()


func _apply_resizing(settings: GraphicsSettings) -> void:
	if resizing_check == null:
		return
	resizing_check.disabled = settings.fullscreen
	resizing_check.set_pressed_no_signal(settings.window_resizing)


func _step_vsync(direction: int) -> void:
	if _syncing or _source == null:
		return
	var next: GraphicsSettings = _source.copy()
	next.cycle_vsync(direction)
	settings_changed.emit(next.to_dict())


func _step_fps(direction: int) -> void:
	if _syncing or _source == null:
		return
	var next: GraphicsSettings = _source.copy()
	next.cycle_fps(direction)
	settings_changed.emit(next.to_dict())


func _step_msaa(direction: int) -> void:
	if _syncing or _source == null:
		return
	var next: GraphicsSettings = _source.copy()
	next.cycle_msaa(direction)
	settings_changed.emit(next.to_dict())
#endregion


#region Signal Handlers
func _on_fullscreen_toggled(pressed: bool) -> void:
	if _syncing or _source == null:
		return
	var next: GraphicsSettings = _source.copy()
	next.fullscreen = pressed
	settings_changed.emit(next.to_dict())


func _on_display_selected(index: int) -> void:
	if _syncing or _source == null:
		return
	var next: GraphicsSettings = _source.copy()
	next.display_index = index
	settings_changed.emit(next.to_dict())


func _on_resolution_selected(index: int) -> void:
	if _syncing or _source == null:
		return
	var raw: Variant = resolution_option.get_item_metadata(index)
	if not raw is Vector2i:
		return
	var preset: Vector2i = raw
	var next: GraphicsSettings = _source.copy()
	next.resolution = preset
	settings_changed.emit(next.to_dict())


func _on_aspect_selected(index: int) -> void:
	if _syncing or _source == null:
		return
	var next: GraphicsSettings = _source.copy()
	next.set_aspect(aspect_option.get_item_text(index))
	settings_changed.emit(next.to_dict())


func _on_resizing_toggled(pressed: bool) -> void:
	if _syncing or _source == null:
		return
	var next: GraphicsSettings = _source.copy()
	next.window_resizing = pressed
	settings_changed.emit(next.to_dict())


func _on_vsync_prev() -> void:
	_step_vsync(-1)


func _on_vsync_next() -> void:
	_step_vsync(1)


func _on_fps_prev() -> void:
	_step_fps(-1)


func _on_fps_next() -> void:
	_step_fps(1)


func _on_msaa_prev() -> void:
	_step_msaa(-1)


func _on_msaa_next() -> void:
	_step_msaa(1)


func _on_reset_pressed() -> void:
	reset_requested.emit()
#endregion
