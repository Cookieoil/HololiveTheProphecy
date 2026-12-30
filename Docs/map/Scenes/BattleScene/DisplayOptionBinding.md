<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/DisplayOptionBinding.gd` — `class_name DisplayOptionBinding` extends `RefCounted`

`627` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the display and accessibility halves of the options window: the GraphicsSettings and AccessibilitySettings records, the colour-blind overlay and the engine…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L20 `GRAPHICS_FILE_NAME: String = "graphics_settings.json"`
- L21 `ACCESSIBILITY_FILE_NAME: String = "accessibility_settings.json"`
- L25 `HIGH_CONTRAST_COLOR: Color = Color(1.0, 0.98, 0.86)` — The brighter battle-log colour the high-contrast option asks for. The default is removed rather than restored, so the log keeps whatever the theme says unless t…
- L28 `FLAG_NAME: String = "display_accessibility_settings"` — Staged flag that bounds both pages (Data/json/features.json). Off hides the two pages and stops the stored records from being applied, so rollback is one JSON e…
- L30 `RENDERING_DEVICE_METHOD: StringName = &"get_rendering_device"` — The renderer probe a RenderingDevice answers, absent from the Web engine build.

State:
- L35 `settings: GraphicsSettings` — The display record. The Graphics page renders it.
- L37 `accessibility: AccessibilitySettings` — The accessibility record. The Accessibility page renders it.
- L39 `overlay: ColorblindOverlay` — The full-screen correction layer. Built in setup(), above every other layer.
- L42 `revert_dialog: DisplayRevertDialog` — The confirmation a display-mode change waits behind. Built in setup(), on the options layer so it always covers the window it is asking about.
- L45 `revert_duration: float = DisplayRevertDialog.DEFAULT_DURATION` — How long the confirmation waits for an answer. A real run gets the shipped fifteen seconds; tooling and a test shorten it rather than sit through it.
- L49 `window_backend: DisplayWindowBackend = DisplayWindowBackend.new()` — The engine calls a display change makes. Injectable so a test can record the sequence a two-monitor machine would receive: a headless runner has one screen and…
- L52 `scale_keeper: DisplayScaleKeeper` — The node that notices the player moving the window to another monitor. Built in setup(), so a change nobody asked for through the options window still re-applie…
- L55 `window_override: Window` — A window a test can point the binding at instead of the scene's real one. Null in a run, which uses the viewport the battle scene is drawn on.
- L59 `_scene: BattleScene`
- L60 `_popup: SettingsPopup`
- L61 `_graphics_snapshot: Dictionary = {}`
- L62 `_accessibility_snapshot: Dictionary = {}`
- L63 `_applying: bool = false`
- L64 `_pending_revert: Dictionary = {}`
- L66 `_scratch_records: bool = false`
- L67 `_settle: bool = false`
- L68 `_oversampling_choice: float = FontOversampling.AUTOMATIC`

Public API:
- L78-99 `setup(scene: BattleScene, popup: SettingsPopup, scratch_dir: String) -> void` — Wires the binding to its scene and popup, loads both records from `scratch_dir` (or their real `user://` paths) and connects the two pages' requests. The tester…
- L105-109 `open() -> void` — The options window just opened: remember both records so Cancel can put them back, and paint the two pages from what the engine is actually running.
- L113-121 `refresh() -> void` — Repaints both pages without emitting a change signal.
- L126-130 `apply_all() -> void` — Turns both records into engine calls. Called after every preview, so the board changes while the player is still looking at the options window.
- L133-136 `save() -> void` — Keeps both records and writes them to disk. Called by the window's Apply.
- L140-149 `restore() -> void` — Puts both records back to the state the window opened with. Called by Cancel.
- L158-163 `restore_defaults() -> void` — Puts both records back where they shipped. Called by Restore Defaults. Deliberately unconfirmed: the default display mode is windowed 1280x720 on the monitor th…
- L172-187 `resync() -> void` — Re-applies the display contract to the window as it is now (not as the record was written): adopts the monitor it is really on, cuts a window that no longer fit…
- L194-228 `display_snapshot() -> Dictionary` — The window's live display state, as the debug palette shows it: which monitor it is on, what shape that monitor and the window are, the scale the canvas is draw…
- L234-253 `handle_display_tool(command: String, args: Dictionary) -> void` — Applies one window or display tool from the tester palette. These are the tester's own hand on the window, not a stored preference: they are honoured even on a…
- L372-373 `supports_msaa() -> bool` — Whether the renderer can anti-alias 2D at all. The GL Compatibility renderer cannot - `2D MSAA is not yet supported for GLES3.` is the only thing the call produ…

Private:
- L259-262 `_state`
- L265-269 `_feature_active`
- L272-275 `_path_in`
- L278-285 `_build_revert_dialog`
- L288-292 `_open_revert`
- L295-298 `_drop_pending`
- L301-304 `_restore_keyboard`
- L307-315 `_apply_graphics`
- L318-324 `_apply_window`
- L327-330 `_screen_count`
- L333-340 `_monitor_sizes`
- L343-346 `_primary_screen`
- L349-352 `_apply_vsync`
- L355-364 `_vsync_mode`
- L377-380 `_rendering_device`
- L383-389 `_apply_msaa`
- L392-401 `_msaa_level`
- L404-411 `_apply_accessibility`
- L414-420 `_refresh_unit_accessibility`
- L423-429 `_apply_log_contrast`
- L432-438 `_apply_content_aspect`
- L441-447 `_apply_ui_scale`
- L450-463 `_apply_oversampling`
- L466-469 `_canvas_writable`
- L472-475 `_embedded`
- L478-483 `_window`
- L486-490 `_build_scale_keeper`
- L493-499 `_reapply_canvas_contract`
- L502-517 `_reconcile_window`
- L520-528 `_hop_monitor`
- L531-538 `_open_portrait_window`
- L541-547 `_debug_popup`
- L550-556 `_bind_debug_menu`
- L559-563 `_refresh_debug_menu`
- L566-573 `_to_float`
- L577-578 `_on_opened`
- L581-591 `_on_graphics_changed`
- L594-597 `_on_accessibility_changed`
- L600-601 `_on_accepted`
- L604-605 `_on_cancelled`
- L608-609 `_on_restore_defaults`
- L612-614 `_on_revert_kept`
- L617-625 `_on_revert_reverted`

Uses: AccessibilityProfile, AccessibilitySettings, BattleScene, ColorblindOverlay, DebugMenuPopup, DisplayModePlan, DisplayRevertDialog, DisplayScaleKeeper, DisplayWindowBackend, FeatureFlags, FontOversampling, GameState, GraphicsSettings, SettingsPopup
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/DisplayDebugPlaytestTest.gd, GDTest/DisplayOptionBindingTest.gd, GDTest/DisplayRevertPlaytestTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

