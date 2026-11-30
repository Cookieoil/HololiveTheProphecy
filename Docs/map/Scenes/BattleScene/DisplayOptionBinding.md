<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/DisplayOptionBinding.gd` — `class_name DisplayOptionBinding` extends `RefCounted`

`690` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the display and accessibility halves of the options window: the GraphicsSettings and AccessibilitySettings records, the colour-blind overlay and the engine…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L61 `GRAPHICS_FILE_NAME: String = "graphics_settings.json"`
- L62 `ACCESSIBILITY_FILE_NAME: String = "accessibility_settings.json"`
- L66 `HIGH_CONTRAST_COLOR: Color = Color(1.0, 0.98, 0.86)` — The brighter battle-log colour the high-contrast option asks for. The default is removed rather than restored, so the log keeps whatever the theme says unless t…
- L69 `FLAG_NAME: String = "display_accessibility_settings"` — Staged flag that bounds both pages (Data/json/features.json). Off hides the two pages and stops the stored records from being applied, so rollback is one JSON e…

State:
- L74 `settings: GraphicsSettings` — The display record. The Graphics page renders it.
- L76 `accessibility: AccessibilitySettings` — The accessibility record. The Accessibility page renders it.
- L78 `overlay: ColorblindOverlay` — The full-screen correction layer. Built in setup(), above every other layer.
- L81 `revert_dialog: DisplayRevertDialog` — The confirmation a display-mode change waits behind. Built in setup(), on the options layer so it always covers the window it is asking about.
- L84 `revert_duration: float = DisplayRevertDialog.DEFAULT_DURATION` — How long the confirmation waits for an answer. A real run gets the shipped fifteen seconds; tooling and a test shorten it rather than sit through it.
- L88 `window_backend: DisplayWindowBackend = DisplayWindowBackend.new()` — The engine calls a display change makes. Injectable so a test can record the sequence a two-monitor machine would receive: a headless runner has one screen and…
- L91 `scale_keeper: DisplayScaleKeeper` — The node that notices the player moving the window to another monitor. Built in setup(), so a change nobody asked for through the options window still re-applie…
- L95 `subwindow_keeper: SubwindowOversamplingKeeper` — The node that holds the engine's own subwindows - hover tooltips, dropdown menus - at the window's atlas density. Built in setup(), so no tooltip is ever drawn…
- L98 `window_override: Window` — A window a test can point the binding at instead of the scene's real one. Null in a run, which uses the viewport the battle scene is drawn on.
- L102 `_scene: BattleScene`
- L103 `_popup: SettingsPopup`
- L104 `_graphics_snapshot: Dictionary = {}`
- L105 `_accessibility_snapshot: Dictionary = {}`
- L107 `_applying: bool = false`
- L110 `_pending_revert: Dictionary = {}`
- L113 `_scratch_records: bool = false`
- L114 `_settle: bool = false`
- L116 `_oversampling_choice: float = FontOversampling.AUTOMATIC`

Public API:
- L126-148 `setup(scene: BattleScene, popup: SettingsPopup, scratch_dir: String) -> void` — Wires the binding to its scene and popup, loads both records from `scratch_dir` (or their real `user://` paths) and connects the two pages' requests. The tester…
- L154-158 `open() -> void` — The options window just opened: remember both records so Cancel can put them back, and paint the two pages from what the engine is actually running.
- L162-170 `refresh() -> void` — Repaints both pages without emitting a change signal.
- L175-179 `apply_all() -> void` — Turns both records into engine calls. Called after every preview, so the board changes while the player is still looking at the options window.
- L182-185 `save() -> void` — Keeps both records and writes them to disk. Called by the window's Apply.
- L189-198 `restore() -> void` — Puts both records back to the state the window opened with. Called by Cancel.
- L207-212 `restore_defaults() -> void` — Puts both records back where they shipped. Called by Restore Defaults. Deliberately unconfirmed: the default display mode is windowed 1280x720 on the monitor th…
- L235-249 `resync() -> void` — Re-applies the display contract to the window as it is now, rather than to the record as it was written. Called by the keeper when the player drags the window o…
- L256-290 `display_snapshot() -> Dictionary` — The window's live display state, as the debug palette shows it: which monitor it is on, what shape that monitor and the window are, the scale the canvas is draw…
- L296-315 `handle_display_tool(command: String, args: Dictionary) -> void` — Applies one window or display tool from the tester palette. These are the tester's own hand on the window, not a stored preference: they are honoured even on a…
- L445-446 `supports_msaa() -> bool` — Whether the renderer can anti-alias 2D at all. The GL Compatibility renderer cannot - `2D MSAA is not yet supported for GLES3.` is the only thing the call produ…

Private:
- L321-324 `_state`
- L330-334 `_feature_active`
- L337-340 `_path_in`
- L343-353 `_build_revert_dialog`
- L358-362 `_open_revert`
- L368-371 `_drop_pending`
- L376-379 `_restore_keyboard`
- L382-390 `_apply_graphics`
- L393-399 `_apply_window`
- L402-405 `_screen_count`
- L408-415 `_monitor_sizes`
- L418-421 `_primary_screen`
- L424-427 `_apply_vsync`
- L430-439 `_vsync_mode`
- L449-455 `_apply_msaa`
- L458-467 `_msaa_level`
- L470-477 `_apply_accessibility`
- L480-483 `_refresh_unit_accessibility`
- L486-492 `_apply_log_contrast`
- L495-501 `_apply_content_aspect`
- L504-510 `_apply_ui_scale`
- L514-529 `_apply_oversampling`
- L532-535 `_canvas_writable`
- L538-541 `_embedded`
- L544-549 `_window`
- L552-556 `_build_scale_keeper`
- L559-562 `_build_subwindow_keeper`
- L565-580 `_reconcile_window`
- L583-591 `_hop_monitor`
- L594-601 `_open_portrait_window`
- L604-610 `_debug_popup`
- L613-619 `_bind_debug_menu`
- L622-626 `_refresh_debug_menu`
- L629-636 `_to_float`
- L640-641 `_on_opened`
- L644-654 `_on_graphics_changed`
- L657-660 `_on_accessibility_changed`
- L663-664 `_on_accepted`
- L667-668 `_on_cancelled`
- L671-672 `_on_restore_defaults`
- L675-677 `_on_revert_kept`
- L680-688 `_on_revert_reverted`

Uses: AccessibilityProfile, AccessibilitySettings, BattleScene, ColorblindOverlay, DebugMenuPopup, DisplayModePlan, DisplayRevertDialog, DisplayScaleKeeper, DisplayWindowBackend, FeatureFlags, FontOversampling, GameState, GraphicsSettings, SettingsPopup, SubwindowOversamplingKeeper
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/DisplayDebugPlaytestTest.gd, GDTest/DisplayOptionBindingTest.gd, GDTest/DisplayRevertPlaytestTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

