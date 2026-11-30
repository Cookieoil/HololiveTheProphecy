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
## A change that can leave the player unable to see or reach the window - fullscreen,
## the monitor, the resolution, the aspect ratio - is confirmed before it is kept
## (Scenes/HUD/DisplayRevertDialog.gd): the new mode is applied so it can be judged, and
## fifteen seconds without an answer puts the previous one back. The safety net lives here
## rather than in the page because it is a rule about the record, and the record is the only
## thing that survives the picture going black.
##
## A record written on another machine can name a monitor this one does not have, or a window
## bigger than the screen it would open on, so the monitor, the size and the position are all
## clamped against the displays actually attached (Core/Graphics/DisplayModePlan.gd) before
## any call is made.
##
## Window and VSync calls are skipped on a headless DisplayServer, and the window calls are
## also skipped when both records came from a scratch folder: the tooling runners pin a
## 1280x720 window, park it off-screen and hold a fixed frame delta, so a record they own must
## never move the window out from under the capture that is running.

#region Constants
const GRAPHICS_FILE_NAME: String = "graphics_settings.json"
const ACCESSIBILITY_FILE_NAME: String = "accessibility_settings.json"
## The brighter battle-log colour the high-contrast option asks for. The default is
## removed rather than restored, so the log keeps whatever the theme says unless the
## player opts in.
const HIGH_CONTRAST_COLOR: Color = Color(1.0, 0.98, 0.86)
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
## The confirmation a display-mode change waits behind. Built in setup(), on the options
## layer so it always covers the window it is asking about.
var revert_dialog: DisplayRevertDialog
## How long the confirmation waits for an answer. A real run gets the shipped fifteen
## seconds; tooling and a test shorten it rather than sit through it.
var revert_duration: float = DisplayRevertDialog.DEFAULT_DURATION
## The engine calls a display change makes. Injectable so a test can record the sequence a
## two-monitor machine would receive: a headless runner has one screen and never leaves
## windowed mode, so that sequence cannot be exercised any other way.
var window_backend: DisplayWindowBackend = DisplayWindowBackend.new()
#endregion

#region Private Variables
var _scene: BattleScene
var _popup: SettingsPopup
var _graphics_snapshot: Dictionary = {}
var _accessibility_snapshot: Dictionary = {}
# The display record as it was before the mode change being confirmed, so the answer can put
# it back without also undoing the VSync or MSAA the player changed earlier in the same visit.
# Empty when no confirmation is open.
var _pending_revert: Dictionary = {}
# True when both records came from a scratch folder (BattleScene.display_settings_dir_override),
# which means a tooling runner owns them. A runner pins its own window - the snapshot capture
# asserts 1280x720 and the playtest parks the window off-screen - so a fake record must not be
# made real on the desktop of whoever ran it.
var _scratch_records: bool = false
#endregion

#region Lifecycle Methods
## Wires the binding to its scene and popup, loads both records from `scratch_dir`
## (or their real `user://` paths) and connects the two pages' requests.
func setup(scene: BattleScene, popup: SettingsPopup, scratch_dir: String) -> void:
	_scene = scene
	_popup = popup
	_scratch_records = not scratch_dir.is_empty()
	settings = GraphicsSettings.new(_path_in(scratch_dir, GraphicsSettings.DEFAULT_PATH, GRAPHICS_FILE_NAME))
	accessibility = AccessibilitySettings.new(
		_path_in(scratch_dir, AccessibilitySettings.DEFAULT_PATH, ACCESSIBILITY_FILE_NAME)
	)
	settings.load_from_path()
	accessibility.load_from_path()
	overlay = ColorblindOverlay.new()
	scene.add_child(overlay)
	_build_revert_dialog(scene)
	popup.graphics_changed.connect(_on_graphics_changed)
	popup.accessibility_changed.connect(_on_accessibility_changed)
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
	_drop_pending()
	_graphics_snapshot = settings.to_dict()
	_accessibility_snapshot = accessibility.to_dict()
	refresh()


## Repaints both pages without emitting a change signal.
func refresh() -> void:
	if _popup == null:
		return
	_popup.set_display_pages_visible(_feature_active())
	_popup.refresh_graphics(settings, _screen_count())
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
	_drop_pending()
	settings.save_to_path()
	accessibility.save_to_path()


## Puts both records back to the state the window opened with. Called by Cancel.
func restore() -> void:
	_drop_pending()
	if not _graphics_snapshot.is_empty():
		settings.apply_dict(_graphics_snapshot)
	if not _accessibility_snapshot.is_empty():
		accessibility.apply_dict(_accessibility_snapshot)
	_graphics_snapshot = {}
	_accessibility_snapshot = {}
	apply_all()
	refresh()


## Puts both records back where they shipped. Called by Restore Defaults.
##
## Deliberately unconfirmed: the default display mode is windowed 1280x720 on the first
## monitor, which is the one thing that cannot lock a player out.
func restore_defaults() -> void:
	_drop_pending()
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


func _build_revert_dialog(scene: BattleScene) -> void:
	revert_dialog = DisplayRevertDialog.new()
	revert_dialog.kept.connect(_on_revert_kept)
	revert_dialog.reverted.connect(_on_revert_reverted)
	# On the options layer, added after the window, so it covers every page and the board
	# behind it without a layer of its own - and stays under the result cutscene and the
	# consent gate, which own the screen when they are up.
	if scene.settings_layer != null:
		scene.settings_layer.add_child(revert_dialog)
		return
	scene.add_child(revert_dialog)


# The new mode is already on screen when this runs: it can only be judged by looking at it,
# so the confirmation is what makes the change safe rather than a step before it.
func _open_revert(before: Dictionary) -> void:
	_pending_revert = before
	if revert_dialog == null:
		return
	revert_dialog.open(revert_duration)


# The window finished with the change one way or another - applied, cancelled, restored to
# defaults or reopened - so the confirmation is dismissed and its record forgotten. The mode
# stays whatever it is: the caller is about to set it anyway.
func _drop_pending() -> void:
	_pending_revert = {}
	if revert_dialog != null:
		revert_dialog.dismiss()


# The dialog held the key focus while it was up, so closing it would otherwise leave the
# keyboard on a hidden button and nothing in the window would answer a press.
func _restore_keyboard() -> void:
	if _popup == null or not _popup.is_open():
		return
	_popup.focus_first_control()


func _apply_graphics() -> void:
	_apply_window()
	_apply_vsync()
	Engine.max_fps = settings.fps_limit
	_apply_msaa()


func _apply_window() -> void:
	if window_backend == null or _scratch_records:
		return
	window_backend.apply_for(settings)


func _screen_count() -> int:
	if window_backend == null:
		return 1
	return window_backend.screen_count()


func _apply_vsync() -> void:
	if window_backend == null or window_backend.is_headless():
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
	_refresh_unit_accessibility()


func _refresh_unit_accessibility() -> void:
	if _scene == null or _scene.battle_overlay == null:
		return
	_scene.battle_overlay.refresh_accessibility()


func _apply_log_contrast() -> void:
	if _scene == null or _scene.log_label == null:
		return
	if accessibility.high_contrast_text:
		_scene.log_label.add_theme_color_override("default_color", HIGH_CONTRAST_COLOR)
		return
	_scene.log_label.remove_theme_color_override("default_color")


func _apply_ui_scale() -> void:
	if window_backend == null or window_backend.is_headless():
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
	var before: Dictionary = settings.to_dict()
	settings.apply_dict(snapshot)
	_apply_graphics()
	refresh()
	if GraphicsSettings.is_display_mode_change(before, settings.to_dict(), _screen_count()):
		_open_revert(before)


func _on_accessibility_changed(snapshot: Dictionary) -> void:
	accessibility.apply_dict(snapshot)
	_apply_accessibility()
	refresh()


func _on_accepted() -> void:
	save()


func _on_cancelled() -> void:
	restore()


func _on_restore_defaults() -> void:
	restore_defaults()


func _on_revert_kept() -> void:
	_pending_revert = {}
	_restore_keyboard()


func _on_revert_reverted() -> void:
	var before: Dictionary = _pending_revert
	_pending_revert = {}
	_restore_keyboard()
	if before.is_empty():
		return
	settings.apply_dict(before)
	_apply_graphics()
	refresh()
#endregion
