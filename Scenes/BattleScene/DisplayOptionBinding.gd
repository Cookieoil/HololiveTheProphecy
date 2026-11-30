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
## any call is made. The shipped record names the monitor the OS calls primary rather than a
## number, because a desktop enumerates its panels in no useful order: the panel at index 0 is
## often the vertical one the game then shrinks its 1280x720 window onto, and every glyph in a
## fractionally scaled window is resampled.
##
## The canvas contract is the other half of that translation, and it is not a stored preference
## alone: how the design frame letterboxes (Keep for a fixed ratio, Expand for "Unconstrained")
## and how much the accessibility scale multiplies it are written to the window, and re-written
## whenever the window lands somewhere new (Scenes/BattleScene/DisplayScaleKeeper.gd). Glyph
## rasterisation follows the window's own measured scale, so re-applying the pair after a
## monitor hop is what makes the text rasterise for the surface it is on instead of keeping the
## atlas the previous monitor produced. The two halves are written separately because the aspect
## belongs to the display record and the UI scale to the accessibility record.
##
## The third half is the atlas density. A canvas drawn below 1:1 - which is every resolution a
## 1200 px wide panel accepts, because the design frame is 1280 wide - makes the engine
## rasterise a 12 px caption at 11.25 px, and text that small has no room for a stem. So the
## density is not left to the engine's automatic value: every write of the canvas contract is
## followed by one that asks for `FontOversampling.for_scale()`, which supersamples the atlas
## instead of undersampling it (Core/Graphics/FontOversampling.gd carries the measurements).
##
## The window's density stops at the window, and a tooltip is not drawn on the window. Godot puts
## a hover tooltip in an embedded `PopupPanel`, a Window with a render target of its own that is
## then composited onto the board at the canvas scale; no density can be written to it, because an
## explicit `oversampling_override` caps an embedded window's render target at one atlas pixel per
## canvas pixel (measured: 253x69 at both 0.9375 and 1.5, against 238x65 and 380x104 for the
## engine's own value). So the top bar's tooltips are drawn on the board instead, by
## `Scenes/HUD/HudTooltipOverlay.gd`, where this density already applies.
##
## Window and VSync calls are skipped on a headless DisplayServer, and the window calls are
## also skipped when both records came from a scratch folder: the tooling runners pin a
## 1280x720 window, park it off-screen and hold a fixed frame delta, so a record they own must
## never move the window out from under the capture that is running.
##
## The same skip covers the editor's embedded game window, which refuses every window call -
## `Embedded window can't be resized.` on repeat. Nothing is written there, no confirmation is
## raised for a picture that cannot have changed, and the Graphics page states the lock instead
## of rendering four controls that appear to do nothing.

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
## The node that notices the player moving the window to another monitor. Built in setup(),
## so a change nobody asked for through the options window still re-applies the record.
var scale_keeper: DisplayScaleKeeper
## A window a test can point the binding at instead of the scene's real one. Null in a run,
## which uses the viewport the battle scene is drawn on.
var window_override: Window
#endregion

#region Private Variables
var _scene: BattleScene
var _popup: SettingsPopup
var _graphics_snapshot: Dictionary = {}
var _accessibility_snapshot: Dictionary = {}
# Re-entry guard: this class's own resize raises the same notification a player's drag does.
var _applying: bool = false
# The display record as it was before the mode change being confirmed, so the answer can put
# it back without also undoing the VSync or MSAA the player changed earlier in the same visit.
var _pending_revert: Dictionary = {}
# True when both records came from a scratch folder (BattleScene.display_settings_dir_override):
# a tooling runner pins its own window, so the fake record it owns must not be made real.
var _scratch_records: bool = false
var _settle: bool = false
# The tester's own atlas density, or FontOversampling.AUTOMATIC to let the policy decide.
var _oversampling_choice: float = FontOversampling.AUTOMATIC
#endregion

#region Lifecycle Methods
## Wires the binding to its scene and popup, loads both records from `scratch_dir`
## (or their real `user://` paths) and connects the two pages' requests.
##
## The tester palette is built after this window in the battle scene's `_ready`, so the display
## readout on its Screen tab is bound on a deferred call: at this point the panel does not exist
## yet, and a binding made here would find nothing.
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
	_build_scale_keeper(scene)
	popup.graphics_changed.connect(_on_graphics_changed)
	popup.accessibility_changed.connect(_on_accessibility_changed)
	popup.opened.connect(_on_opened)
	popup.accepted.connect(_on_accepted)
	popup.cancelled.connect(_on_cancelled)
	popup.restore_defaults_requested.connect(_on_restore_defaults)
	apply_all()
	_bind_debug_menu.call_deferred()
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
	_refresh_debug_menu()
	if _popup == null:
		return
	_popup.set_display_pages_visible(_feature_active())
	_popup.refresh_graphics(
		settings, _monitor_sizes(), _primary_screen(), _embedded(), supports_msaa()
	)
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
## Deliberately unconfirmed: the default display mode is windowed 1280x720 on the monitor the
## OS calls primary, which is the one thing that cannot lock a player out - the primary monitor
## is the one their own desktop starts on, and moving the window there is where every other
## window on the machine already opens.
func restore_defaults() -> void:
	_drop_pending()
	settings.restore_defaults()
	accessibility.restore_defaults()
	apply_all()
	refresh()


## Re-applies the display contract to the window as it is now, rather than to the record as
## it was written.
##
## Called by the keeper when the player drags the window onto another monitor, and by the
## debug tools after they move it. Only what is actually wrong is corrected: the monitor the
## window is really on is adopted into the record, a window that no longer fits its monitor is
## cut down to fit, and the canvas contract is written again so the text rasterises for the
## surface it has landed on - the letterbox mode, the UI scale and the atlas density, all
## re-derived for the scale the window came out at. A window that still fits where the player
## put it is left there.
##
## Cheap and idempotent - writing a value the window already has raises no notification - so
## the keeper can call it on every burst without starting another one. The first resync after
## this binding wrote the window itself is spent rather than applied: the notification that
## arrives a frame later is the echo of our own call, not the player moving the window, and
## re-applying it would size the window a second time while the OS is still finishing the first.
##
## A fullscreen window keeps the monitor's size: only the canvas contract is re-applied while it
## covers the screen, because cutting it down to the usable rect would fight the mode it is
## meant to be in.
##
## The frame the OS finishes the write on is also the first one the new surface's scale can be
## read from, so the echo re-derives the canvas contract even though it leaves the placement
## alone: otherwise the atlas and the letterbox keep the scale of the monitor the window came
## from until something else asks for a resync.
func resync() -> void:
	if _applying or _scratch_records or window_backend == null:
		return
	if _settle:
		_settle = false
		_reapply_canvas_contract()
		return
	if not _feature_active() or not window_backend.can_move_window():
		return
	_applying = true
	_reconcile_window()
	_apply_content_aspect()
	_apply_ui_scale()
	_apply_oversampling()
	_refresh_debug_menu()
	_applying = false


## The window's live display state, as the debug palette shows it: which monitor it is on,
## what shape that monitor and the window are, the scale the canvas is drawn at, the font
## oversampling factor the engine is really rasterising with, and whether that factor is the
## tester's own choice or the one FontOversampling picked for this scale.
func display_snapshot() -> Dictionary:
	var window: Window = _window()
	var monitor_index: int = 0
	var monitors: int = 1
	var monitor_size: Vector2i = Vector2i.ZERO
	var monitor_scale: float = 1.0
	if window_backend != null:
		monitors = window_backend.screen_count()
		monitor_index = clampi(window_backend.current_screen(), 0, monitors - 1)
		monitor_size = window_backend.screen_size(monitor_index)
		monitor_scale = window_backend.screen_scale(monitor_index)
	var canvas_scale: float = 1.0
	var oversampling: float = 0.0
	if window != null and is_instance_valid(window):
		canvas_scale = window.get_final_transform().get_scale().x
		oversampling = window.get_oversampling()
	var shape: String = "landscape"
	if monitor_size.y > monitor_size.x:
		shape = "portrait"
	return {
		"monitor_index": monitor_index,
		"monitors": monitors,
		"monitor_size": monitor_size,
		"monitor_shape": shape,
		"monitor_scale": monitor_scale,
		"window_size": window.size if window != null else Vector2i.ZERO,
		"canvas_scale": canvas_scale,
		"ui_scale": accessibility.scale_factor(),
		"oversampling": oversampling,
		"oversampling_override": window.oversampling_override if window != null else 0.0,
		"oversampling_choice": _oversampling_choice,
		"content_aspect": DisplayModePlan.aspect_for(settings.aspect_ratio),
		"fullscreen": settings.fullscreen,
		"embedded": _embedded(),
	}


## Applies one window or display tool from the tester palette. These are the tester's own
## hand on the window, not a stored preference: they are honoured even on a run whose records
## come from a scratch folder, because that is the run a tooling capture is made in.
func handle_display_tool(command: String, args: Dictionary) -> void:
	if window_backend == null:
		return
	if not window_backend.can_move_window():
		_refresh_debug_menu()
		return
	match command:
		DebugMenuPopup.CMD_DISPLAY_NEXT_MONITOR:
			_hop_monitor()
		DebugMenuPopup.CMD_DISPLAY_PORTRAIT:
			_open_portrait_window()
		DebugMenuPopup.CMD_DISPLAY_RESET:
			window_backend.apply_for(settings)
		DebugMenuPopup.CMD_DISPLAY_OVERSAMPLING:
			_oversampling_choice = _to_float(args.get("value"), FontOversampling.AUTOMATIC)
	if _feature_active():
		_apply_content_aspect()
		_apply_ui_scale()
	_apply_oversampling()
	_refresh_debug_menu()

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
	_applying = true
	_apply_window()
	_apply_content_aspect()
	_apply_vsync()
	Engine.max_fps = settings.fps_limit
	_apply_msaa()
	_apply_oversampling()
	_applying = false


func _apply_window() -> void:
	if window_backend == null or _scratch_records:
		return
	if not window_backend.can_move_window():
		return
	window_backend.apply_for(settings)
	_settle = true


func _screen_count() -> int:
	if window_backend == null:
		return 1
	return window_backend.screen_count()


func _monitor_sizes() -> Array[Vector2i]:
	var sizes: Array[Vector2i] = []
	if window_backend == null:
		sizes.append(Vector2i.ZERO)
		return sizes
	for index: int in range(window_backend.screen_count()):
		sizes.append(window_backend.screen_size(index))
	return sizes


func _primary_screen() -> int:
	if window_backend == null:
		return 0
	return window_backend.primary_screen()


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


## Whether the renderer can anti-alias 2D at all. The GL Compatibility renderer cannot -
## `2D MSAA is not yet supported for GLES3.` is the only thing the call produces there - so the
## option is reported as unavailable instead of being one more switch that does nothing.
func supports_msaa() -> bool:
	return RenderingServer.get_rendering_device() != null


func _apply_msaa() -> void:
	if _scene == null or not supports_msaa():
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
	_apply_oversampling()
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


func _apply_content_aspect() -> void:
	if not _canvas_writable():
		return
	var window: Window = _window()
	if window == null:
		return
	window_backend.set_content_aspect(window, DisplayModePlan.aspect_for(settings.aspect_ratio))


func _apply_ui_scale() -> void:
	if not _canvas_writable():
		return
	var window: Window = _window()
	if window == null:
		return
	window_backend.set_ui_scale(window, accessibility.scale_factor())


# Not gated on `_canvas_writable()`: it moves no window, and a capture must show the real text.
func _apply_oversampling() -> void:
	if window_backend == null:
		return
	var window: Window = _window()
	if window == null or not is_instance_valid(window):
		return
	var factor: float = FontOversampling.resolved(
		_oversampling_choice, window.get_final_transform().get_scale().x
	)
	if window_backend.is_headless():
		return
	if is_equal_approx(window.oversampling_override, factor):
		return
	window_backend.set_oversampling(window, factor)


func _canvas_writable() -> bool:
	if window_backend == null or _scratch_records:
		return false
	return not window_backend.is_headless()


func _embedded() -> bool:
	if window_backend == null:
		return false
	return window_backend.is_embedded()


func _window() -> Window:
	if window_override != null and is_instance_valid(window_override):
		return window_override
	if _scene == null or not is_instance_valid(_scene) or not _scene.is_inside_tree():
		return null
	return _scene.get_window()


func _build_scale_keeper(scene: BattleScene) -> void:
	scale_keeper = DisplayScaleKeeper.new()
	scale_keeper.name = "DisplayScaleKeeper"
	scale_keeper.resync_requested.connect(resync)
	scene.add_child(scale_keeper)


func _reapply_canvas_contract() -> void:
	_applying = true
	_apply_content_aspect()
	_apply_ui_scale()
	_apply_oversampling()
	_refresh_debug_menu()
	_applying = false


func _reconcile_window() -> void:
	if window_backend.is_fullscreen():
		return
	var screen: int = window_backend.effective_screen(window_backend.current_screen())
	settings.display_index = GraphicsSettings.stored_index(screen, window_backend.primary_screen())
	var usable: Rect2i = window_backend.usable_rect(screen)
	if usable.size.x <= 0 or usable.size.y <= 0:
		return
	var size: Vector2i = window_backend.window_size()
	var fitted: Vector2i = DisplayModePlan.fit_in_monitor(size, usable)
	if fitted != size:
		window_backend.set_size(fitted)
	var origin: Vector2i = window_backend.window_position()
	var clamped: Vector2i = DisplayModePlan.clamp_origin(origin, fitted, usable)
	if clamped != origin:
		window_backend.set_position(clamped)


func _hop_monitor() -> void:
	var monitors: int = window_backend.screen_count()
	if monitors < 2:
		return
	settings.display_index = posmod(window_backend.current_screen() + 1, monitors)
	window_backend.apply(DisplayModePlan.of(
		settings, window_backend.usable_rects(), window_backend.is_fullscreen(),
		window_backend.current_screen(), window_backend.primary_screen()
	))


func _open_portrait_window() -> void:
	var screen: int = window_backend.current_screen()
	var usable: Rect2i = window_backend.usable_rect(screen)
	var size: Vector2i = DisplayModePlan.portrait_window(usable)
	window_backend.set_mode(false)
	window_backend.set_screen(screen)
	window_backend.set_size(size)
	window_backend.set_position(DisplayModePlan.centre(size, usable))


func _debug_popup() -> DebugMenuPopup:
	if _scene == null or not is_instance_valid(_scene):
		return null
	var popup: DebugMenuPopup = _scene.debug_menu
	if popup == null or not is_instance_valid(popup):
		return null
	return popup


func _bind_debug_menu() -> void:
	var popup: DebugMenuPopup = _debug_popup()
	if popup == null:
		return
	if not popup.display_tool_requested.is_connected(handle_display_tool):
		popup.display_tool_requested.connect(handle_display_tool)
	popup.refresh_display(display_snapshot())


func _refresh_debug_menu() -> void:
	var popup: DebugMenuPopup = _debug_popup()
	if popup == null:
		return
	popup.refresh_display(display_snapshot())


func _to_float(raw: Variant, fallback: float) -> float:
	if raw is float:
		var value: float = raw
		return value
	if raw is int:
		var whole: int = raw
		return float(whole)
	return fallback
#endregion

#region Signal Handlers
func _on_opened() -> void:
	open()


func _on_graphics_changed(snapshot: Dictionary) -> void:
	var before: Dictionary = settings.to_dict()
	settings.apply_dict(snapshot)
	_apply_graphics()
	refresh()
	if _embedded():
		return
	if GraphicsSettings.is_display_mode_change(
		before, settings.to_dict(), _screen_count(), _primary_screen()
	):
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
