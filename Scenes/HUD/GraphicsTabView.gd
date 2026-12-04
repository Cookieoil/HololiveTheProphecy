class_name GraphicsTabView
extends VBoxContainer
## The Graphics page of the options window: fullscreen, monitor, resolution, aspect
## ratio, window resizing, VSync, frame cap and MSAA.
##
## View-only, like the Sound and Hotkeys pages: it renders the GraphicsSettings it
## is handed and asks for a change with a typed signal. BattleScene owns the record
## through DisplayOptionBinding, so a dropdown previews the change live while Cancel
## can still put the previous window back. Every row and its chrome comes from
## Scenes/HUD/SettingsRowChrome.gd, so this page and the Accessibility page cannot
## drift into two different looking lists.
##
## The monitor row names each screen's own size and says which one the OS calls primary,
## because "Monitor (1)" was no help to a player whose desktop enumerates the vertical panel
## first - that is the screen the game used to open on, shrinking its 1280x720 window to fit.
##
## The window's own "Restore Defaults" puts both records back, so the page does not
## repeat it: a second reset button on two of the five pages was the loudest way the
## new pages announced they were bolted on.

#region Signals
## A control changed. The payload is a fresh GraphicsSettings.to_dict().
signal settings_changed(snapshot: Dictionary)
#endregion

#region Constants
const TAB_TITLE: String = "Graphics"
const DISPLAY_SECTION: String = "Display"
const RENDERING_SECTION: String = "Rendering"
const NONE_TEXT: String = "N/A"
## What the MSAA stepper reads when the renderer cannot anti-alias 2D - the GL Compatibility
## renderer this project ships on cannot.
const MSAA_UNAVAILABLE_TEXT: String = "N/A (renderer)"
## Shown while the game runs inside the editor's embedded game window, where the engine
## refuses every window call. Says what is locked and how to unlock it, because the alternative
## is a page whose switches all appear to do nothing.
const EDITOR_NOTICE_TEXT: String = (
	"Window options are locked: the game is running inside the Godot editor. "
	+ "Play it as a floating window (Game > Embed Game on Next Play off) to change the "
	+ "monitor, the resolution or fullscreen."
)
#endregion

#region Public Variables
## The Fullscreen switch, exposed so tooling can click the real control.
var fullscreen_check: CheckBox
## The monitor dropdown.
var display_option: CanvasDropdown
## The windowed-resolution dropdown.
var resolution_option: CanvasDropdown
## The aspect-ratio dropdown.
var aspect_option: CanvasDropdown
## The window-resizing switch.
var resizing_check: CheckBox
## The notice that explains why the window options are locked, shown only while the game runs
## inside the editor's embedded game window. Exposed so a test can read it back.
var editor_notice: Label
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
#endregion

#region Private Variables
var _source: GraphicsSettings
# True while `refresh()` is writing into the widgets: a programmatic move must not
# echo back out as a player edit.
var _syncing: bool = false
# True while the game runs inside the editor's embedded window. The engine refuses every
# window call there, so the four controls that move the window are shown locked rather than
# silently doing nothing.
var _embedded: bool = false
# True when the renderer can anti-alias 2D. GL Compatibility cannot, so the MSAA stepper says
# so and stays inert instead of stepping a value the renderer ignores.
var _msaa_supported: bool = true
# The monitor the OS calls primary, so the row that names it and the row the player picks
# agree on what "primary" means.
var _primary: int = 0
#endregion

#region Lifecycle Methods
func _init() -> void:
	name = TAB_TITLE
	add_theme_constant_override("separation", HudOptionsChrome.PAGE_SEPARATION)
	_build_layout()
#endregion

#region Public Methods
## Pushes a GraphicsSettings into the controls without emitting a change signal, so
## a refresh from the scene is never mistaken for a player edit.
##
## `monitors` is one size per attached screen, in the order the display reports them, and
## `primary_screen` names the one the OS calls primary. The monitor row shows both, so a player
## can see which screen the game is about to open on before it moves there.
##
## `embedded` says the game is running inside the editor's embedded game window, where the
## engine refuses every window call. The record is still rendered in full - a player switching
## to a floating window keeps the mode they picked - but the four controls that move the window
## are locked, and the notice above them says why. Without it every click landed on the record
## and nothing happened on screen, which reads as the page being broken.
func refresh(
	settings: GraphicsSettings, monitors: Array[Vector2i], primary_screen: int = 0,
	embedded: bool = false, msaa_supported: bool = true
) -> void:
	_source = settings
	_primary = primary_screen
	_embedded = embedded
	_msaa_supported = msaa_supported
	_syncing = true
	_apply_monitors(monitors, primary_screen)
	_apply_fullscreen(settings)
	_apply_aspect(settings)
	_apply_resolution(settings)
	_apply_steppers(settings)
	_apply_resizing(settings)
	_apply_editor_notice()
	_syncing = false
#endregion


#region Private Methods
func _build_layout() -> void:
	SettingsRowChrome.add_section(self, DISPLAY_SECTION)
	_build_editor_notice()
	_build_fullscreen_row()
	_build_display_row()
	_build_resolution_row()
	_build_aspect_row()
	_build_resizing_row()
	SettingsRowChrome.add_section(self, RENDERING_SECTION)
	_build_vsync_row()
	_build_fps_row()
	_build_msaa_row()


func _build_editor_notice() -> void:
	editor_notice = Label.new()
	editor_notice.text = EDITOR_NOTICE_TEXT
	editor_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	editor_notice.add_theme_font_size_override("font_size", SettingsRowChrome.CAPTION_SIZE)
	editor_notice.add_theme_color_override("font_color", SettingsRowChrome.SECTION_COLOR)
	editor_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	editor_notice.visible = false
	add_child(editor_notice)


func _build_fullscreen_row() -> void:
	var tip: String = "Fullscreen\nFill the whole monitor instead of a window."
	var row: HBoxContainer = SettingsRowChrome.add_row(self, "Fullscreen", tip)
	fullscreen_check = SettingsRowChrome.make_check(tip)
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	row.add_child(fullscreen_check)


func _build_display_row() -> void:
	var tip: String = "Display Selection\nWhich monitor the game opens on."
	var row: HBoxContainer = SettingsRowChrome.add_row(self, "Display Selection", tip)
	display_option = SettingsRowChrome.make_dropdown(tip)
	display_option.item_selected.connect(_on_display_selected)
	row.add_child(display_option)


func _build_resolution_row() -> void:
	var tip: String = "Windowed Resolution\nThe window size while the game is not fullscreen."
	var row: HBoxContainer = SettingsRowChrome.add_row(self, "Windowed Resolution", tip)
	resolution_option = SettingsRowChrome.make_dropdown(tip)
	resolution_option.item_selected.connect(_on_resolution_selected)
	row.add_child(resolution_option)


func _build_aspect_row() -> void:
	var tip: String = "Aspect Ratio\nWhich window shapes the resolution list offers. A fixed\nratio letterboxes the game frame; Unconstrained fills\nthe window instead."
	var row: HBoxContainer = SettingsRowChrome.add_row(self, "Aspect Ratio", tip)
	aspect_option = SettingsRowChrome.make_dropdown(tip)
	aspect_option.item_selected.connect(_on_aspect_selected)
	row.add_child(aspect_option)


func _build_resizing_row() -> void:
	var tip: String = "Window Resizing\nAllow the window to be dragged to a new size."
	var row: HBoxContainer = SettingsRowChrome.add_row(self, "Window Resizing", tip)
	resizing_check = SettingsRowChrome.make_check(tip)
	resizing_check.toggled.connect(_on_resizing_toggled)
	row.add_child(resizing_check)


func _build_vsync_row() -> void:
	var tip: String = "VSync\nSynchronise the frame rate with the monitor."
	var row: HBoxContainer = SettingsRowChrome.add_row(self, "VSync", tip)
	var group: HBoxContainer = SettingsRowChrome.make_stepper(row, tip, _on_vsync_prev, _on_vsync_next)
	vsync_prev = group.get_child(0) as Button
	vsync_label = group.get_child(1) as Label
	vsync_next = group.get_child(2) as Button


func _build_fps_row() -> void:
	var tip: String = "FPS Limit\nThe highest frame rate the game will draw."
	var row: HBoxContainer = SettingsRowChrome.add_row(self, "FPS Limit", tip)
	var group: HBoxContainer = SettingsRowChrome.make_stepper(row, tip, _on_fps_prev, _on_fps_next)
	fps_prev = group.get_child(0) as Button
	fps_label = group.get_child(1) as Label
	fps_next = group.get_child(2) as Button


func _build_msaa_row() -> void:
	var tip: String = "MSAA\nSmooth the edges of 2D shapes with multisampling."
	var row: HBoxContainer = SettingsRowChrome.add_row(self, "MSAA", tip)
	var group: HBoxContainer = SettingsRowChrome.make_stepper(row, tip, _on_msaa_prev, _on_msaa_next)
	msaa_prev = group.get_child(0) as Button
	msaa_label = group.get_child(1) as Label
	msaa_next = group.get_child(2) as Button


func _apply_monitors(monitors: Array[Vector2i], primary_screen: int) -> void:
	if display_option == null:
		return
	display_option.clear()
	var count: int = maxi(monitors.size(), 1)
	for index: int in range(count):
		display_option.add_item(_monitor_title(index, monitors, primary_screen))
	var wanted: int = 0
	if _source != null:
		wanted = clampi(_source.resolved_display_index(primary_screen), 0, count - 1)
	display_option.select(wanted)
	display_option.disabled = count < 2 or _embedded


# "Monitor 2 (1920x1080, Primary)" - the size is what tells a player which panel is which, and
# the marker is what stops the row that opens the game on the right screen from being a guess.
func _monitor_title(index: int, monitors: Array[Vector2i], primary_screen: int) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if index >= 0 and index < monitors.size():
		var monitor_size: Vector2i = monitors[index]
		if monitor_size.x > 0 and monitor_size.y > 0:
			parts.append("%d x %d" % [monitor_size.x, monitor_size.y])
	if index == primary_screen:
		parts.append("Primary")
	if parts.is_empty():
		return "Monitor %d" % (index + 1)
	return "Monitor %d (%s)" % [index + 1, ", ".join(parts)]


func _apply_fullscreen(settings: GraphicsSettings) -> void:
	if fullscreen_check == null:
		return
	fullscreen_check.set_pressed_no_signal(settings.fullscreen)
	fullscreen_check.disabled = _embedded


func _apply_editor_notice() -> void:
	if editor_notice == null:
		return
	editor_notice.visible = _embedded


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
	if settings.fullscreen or _embedded:
		resolution_option.add_item(NONE_TEXT if settings.fullscreen else settings.resolution_title())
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
	_apply_msaa_stepper(settings)


func _apply_msaa_stepper(settings: GraphicsSettings) -> void:
	if msaa_label == null:
		return
	msaa_label.text = settings.msaa_title() if _msaa_supported else MSAA_UNAVAILABLE_TEXT
	msaa_label.tooltip_text = MSAA_UNAVAILABLE_TEXT if not _msaa_supported else ""
	if msaa_prev != null:
		msaa_prev.disabled = not _msaa_supported
	if msaa_next != null:
		msaa_next.disabled = not _msaa_supported


func _apply_resizing(settings: GraphicsSettings) -> void:
	if resizing_check == null:
		return
	resizing_check.disabled = settings.fullscreen or _embedded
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
	next.display_index = GraphicsSettings.stored_index(index, _primary)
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
#endregion
