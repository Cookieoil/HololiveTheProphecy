class_name DisplayOptionBinding
extends RefCounted
## Owns the display and accessibility halves of the options window: the
## GraphicsSettings and AccessibilitySettings records, the colour-blind overlay and
## the engine calls that make a record real.
##
## The two pages are view-only (Scenes/HUD/GraphicsTabView.gd and
## Scenes/HUD/AccessibilityTabView.gd), so every edit arrives as a typed signal and
## this binding is the only writer. It connects its own popup signals in setup(),
## which is why BattleScene gains one field and one call instead of a handler per
## option, and why Cancel and Restore Defaults land in one place for both records.
##
## Window and VSync calls are skipped on a headless DisplayServer: the tooling
## runners pin a 1280x720 window and a fixed frame delta, and a record that resized
## it would make two runs of the same seed render differently.

#region Constants
const GRAPHICS_FILE_NAME: String = "graphics_settings.json"
const ACCESSIBILITY_FILE_NAME: String = "accessibility_settings.json"
## The brighter battle-log colour the high-contrast option asks for. The default is
## removed rather than restored, so the log keeps whatever the theme says unless the
## player opts in.
const HIGH_CONTRAST_COLOR: Color = Color(1.0, 0.98, 0.86)
const HEADLESS_DRIVER: String = "headless"
## Staged flag that bounds both pages (Data/json/features.json). Off hides the two
## pages and stops the stored records from being applied, so rollback is one JSON edit.
const FLAG_NAME: String = "display_accessibility_settings"
#endregion

#region Public Variables
## The display record. The Graphics page renders it.
var settings: GraphicsSettings
## The accessibility record. The Accessibility page renders it.
var accessibility: AccessibilitySettings
## The full-screen correction layer. Built in setup(), above every other layer.
var overlay: ColorblindOverlay
#endregion

#region Private Variables
var _scene: BattleScene
var _popup: SettingsPopup
var _graphics_snapshot: Dictionary = {}
var _accessibility_snapshot: Dictionary = {}
#endregion

#region Lifecycle Methods
## Wires the binding to its scene and popup, loads both records from `scratch_dir`
## (or their real `user://` paths) and connects the two pages' requests.
func setup(scene: BattleScene, popup: SettingsPopup, scratch_dir: String) -> void:
	_scene = scene
	_popup = popup
	settings = GraphicsSettings.new(_path_in(scratch_dir, GraphicsSettings.DEFAULT_PATH, GRAPHICS_FILE_NAME))
	accessibility = AccessibilitySettings.new(
		_path_in(scratch_dir, AccessibilitySettings.DEFAULT_PATH, ACCESSIBILITY_FILE_NAME)
	)
	settings.load_from_path()
	accessibility.load_from_path()
	overlay = ColorblindOverlay.new()
	scene.add_child(overlay)
	popup.graphics_changed.connect(_on_graphics_changed)
	popup.graphics_reset_requested.connect(_on_graphics_reset)
	popup.accessibility_changed.connect(_on_accessibility_changed)
	popup.accessibility_reset_requested.connect(_on_accessibility_reset)
	popup.opened.connect(_on_opened)
	popup.accepted.connect(_on_accepted)
	popup.cancelled.connect(_on_cancelled)
	popup.restore_defaults_requested.connect(_on_restore_defaults)
	apply_all()
#endregion

#region Public Methods
## The options window just opened: remember both records so Cancel can put them back,
## and paint the two pages from what the engine is actually running.
func open() -> void:
	_graphics_snapshot = settings.to_dict()
	_accessibility_snapshot = accessibility.to_dict()
	refresh()


## Repaints both pages without emitting a change signal.
func refresh() -> void:
	if _popup == null:
		return
	_popup.set_display_pages_visible(_feature_active())
	_popup.refresh_graphics(settings, DisplayServer.get_screen_count())
	_popup.refresh_accessibility(accessibility)


## Turns both records into engine calls. Called after every preview, so the board
## changes while the player is still looking at the options window.
func apply_all() -> void:
	if not _feature_active():
		return
	_apply_graphics()
	_apply_accessibility()


## Keeps both records and writes them to disk. Called by the window's Apply.
func save() -> void:
	settings.save_to_path()
	accessibility.save_to_path()


## Puts both records back to the state the window opened with. Called by Cancel.
func restore() -> void:
	if not _graphics_snapshot.is_empty():
		settings.apply_dict(_graphics_snapshot)
	if not _accessibility_snapshot.is_empty():
		accessibility.apply_dict(_accessibility_snapshot)
	_graphics_snapshot = {}
	_accessibility_snapshot = {}
	apply_all()
	refresh()


## Puts both records back where they shipped. Called by Restore Defaults.
func restore_defaults() -> void:
	settings.restore_defaults()
	accessibility.restore_defaults()
	apply_all()
	refresh()
#endregion


#region Private Methods
func _state() -> GameState:
	if _scene == null or _scene.game_manager == null:
		return null
	return _scene.game_manager.state


# Before the battle starts there is no flag set to consult, so the pages stay
# available: hiding an accessibility option because the flag set is not ready yet
# would deny the player the correction they came for.
func _feature_active() -> bool:
	var state: GameState = _state()
	if state == null:
		return true
	return FeatureFlags.is_active(state.flags, FLAG_NAME)


func _path_in(scratch_dir: String, default_path: String, file_name: String) -> String:
	if scratch_dir.is_empty():
		return default_path
	return scratch_dir.path_join(file_name)


func _apply_graphics() -> void:
	_apply_window()
	_apply_vsync()
	Engine.max_fps = settings.fps_limit
	_apply_msaa()


func _apply_window() -> void:
	if DisplayServer.get_name() == HEADLESS_DRIVER:
		return
	var screens: int = maxi(DisplayServer.get_screen_count(), 1)
	DisplayServer.window_set_current_screen(clampi(settings.display_index, 0, screens - 1))
	if settings.fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(settings.resolution)
	DisplayServer.window_set_flag(
		DisplayServer.WINDOW_FLAG_RESIZE_DISABLED, not settings.window_resizing
	)


func _apply_vsync() -> void:
	if DisplayServer.get_name() == HEADLESS_DRIVER:
		return
	DisplayServer.window_set_vsync_mode(_vsync_mode())


func _vsync_mode() -> DisplayServer.VSyncMode:
	match settings.vsync_mode:
		GraphicsSettings.VSYNC_OFF:
			return DisplayServer.VSYNC_DISABLED
		GraphicsSettings.VSYNC_ADAPTIVE:
			return DisplayServer.VSYNC_ADAPTIVE
		GraphicsSettings.VSYNC_MAILBOX:
			return DisplayServer.VSYNC_MAILBOX
		_:
			return DisplayServer.VSYNC_ENABLED


func _apply_msaa() -> void:
	if _scene == null:
		return
	var viewport: Viewport = _scene.get_viewport()
	if viewport == null:
		return
	viewport.msaa_2d = _msaa_level()


func _msaa_level() -> Viewport.MSAA:
	match settings.msaa:
		GraphicsSettings.MSAA_2X:
			return Viewport.MSAA_2X
		GraphicsSettings.MSAA_4X:
			return Viewport.MSAA_4X
		GraphicsSettings.MSAA_8X:
			return Viewport.MSAA_8X
		_:
			return Viewport.MSAA_DISABLED


func _apply_accessibility() -> void:
	if overlay != null:
		overlay.apply(accessibility.shader_mode(), accessibility.colorblind_intensity)
	AccessibilityProfile.apply(accessibility)
	_apply_log_contrast()
	_apply_ui_scale()


func _apply_log_contrast() -> void:
	if _scene == null or _scene.log_label == null:
		return
	if accessibility.high_contrast_text:
		_scene.log_label.add_theme_color_override("default_color", HIGH_CONTRAST_COLOR)
		return
	_scene.log_label.remove_theme_color_override("default_color")


func _apply_ui_scale() -> void:
	if DisplayServer.get_name() == HEADLESS_DRIVER:
		return
	if _scene == null or not _scene.is_inside_tree():
		return
	var window: Window = _scene.get_window()
	if window == null:
		return
	window.content_scale_factor = accessibility.scale_factor()
#endregion


#region Signal Handlers
func _on_opened() -> void:
	open()


func _on_graphics_changed(snapshot: Dictionary) -> void:
	settings.apply_dict(snapshot)
	_apply_graphics()
	refresh()


func _on_graphics_reset() -> void:
	settings.restore_defaults()
	_apply_graphics()
	refresh()


func _on_accessibility_changed(snapshot: Dictionary) -> void:
	accessibility.apply_dict(snapshot)
	_apply_accessibility()
	refresh()


func _on_accessibility_reset() -> void:
	accessibility.restore_defaults()
	_apply_accessibility()
	refresh()


func _on_accepted() -> void:
	save()


func _on_cancelled() -> void:
	restore()


func _on_restore_defaults() -> void:
	restore_defaults()
#endregion
