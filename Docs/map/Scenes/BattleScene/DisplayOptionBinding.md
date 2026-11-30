<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/DisplayOptionBinding.gd` — `class_name DisplayOptionBinding` extends `RefCounted`

`669` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the display and accessibility halves of the options window: the GraphicsSettings and AccessibilitySettings records, the colour-blind overlay and the engine…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L55 `GRAPHICS_FILE_NAME: String = "graphics_settings.json"`
- L56 `ACCESSIBILITY_FILE_NAME: String = "accessibility_settings.json"`
- L60 `HIGH_CONTRAST_COLOR: Color = Color(1.0, 0.98, 0.86)` — The brighter battle-log colour the high-contrast option asks for. The default is removed rather than restored, so the log keeps whatever the theme says unless t…
- L63 `FLAG_NAME: String = "display_accessibility_settings"` — Staged flag that bounds both pages (Data/json/features.json). Off hides the two pages and stops the stored records from being applied, so rollback is one JSON e…

State:
- L68 `settings: GraphicsSettings` — The display record. The Graphics page renders it.
- L70 `accessibility: AccessibilitySettings` — The accessibility record. The Accessibility page renders it.
- L72 `overlay: ColorblindOverlay` — The full-screen correction layer. Built in setup(), above every other layer.
- L75 `revert_dialog: DisplayRevertDialog` — The confirmation a display-mode change waits behind. Built in setup(), on the options layer so it always covers the window it is asking about.
- L78 `revert_duration: float = DisplayRevertDialog.DEFAULT_DURATION` — How long the confirmation waits for an answer. A real run gets the shipped fifteen seconds; tooling and a test shorten it rather than sit through it.
- L82 `window_backend: DisplayWindowBackend = DisplayWindowBackend.new()` — The engine calls a display change makes. Injectable so a test can record the sequence a two-monitor machine would receive: a headless runner has one screen and…
- L85 `scale_keeper: DisplayScaleKeeper` — The node that notices the player moving the window to another monitor. Built in setup(), so a change nobody asked for through the options window still re-applie…
- L88 `window_override: Window` — A window a test can point the binding at instead of the scene's real one. Null in a run, which uses the viewport the battle scene is drawn on.
- L92 `_scene: BattleScene`
- L93 `_popup: SettingsPopup`
- L94 `_graphics_snapshot: Dictionary = {}`
- L95 `_accessibility_snapshot: Dictionary = {}`
- L97 `_applying: bool = false`
- L100 `_pending_revert: Dictionary = {}`
- L103 `_scratch_records: bool = false`
- L104 `_settle: bool = false`
- L106 `_oversampling_choice: float = FontOversampling.AUTOMATIC`

Public API:
- L116-137 `setup(scene: BattleScene, popup: SettingsPopup, scratch_dir: String) -> void` — Wires the binding to its scene and popup, loads both records from `scratch_dir` (or their real `user://` paths) and connects the two pages' requests. The tester…
- L143-147 `open() -> void` — The options window just opened: remember both records so Cancel can put them back, and paint the two pages from what the engine is actually running.
- L151-159 `refresh() -> void` — Repaints both pages without emitting a change signal.
- L164-168 `apply_all() -> void` — Turns both records into engine calls. Called after every preview, so the board changes while the player is still looking at the options window.
- L171-174 `save() -> void` — Keeps both records and writes them to disk. Called by the window's Apply.
- L178-187 `restore() -> void` — Puts both records back to the state the window opened with. Called by Cancel.
- L196-201 `restore_defaults() -> void` — Puts both records back where they shipped. Called by Restore Defaults. Deliberately unconfirmed: the default display mode is windowed 1280x720 on the monitor th…
- L224-238 `resync() -> void` — Re-applies the display contract to the window as it is now, rather than to the record as it was written. Called by the keeper when the player drags the window o…
- L245-279 `display_snapshot() -> Dictionary` — The window's live display state, as the debug palette shows it: which monitor it is on, what shape that monitor and the window are, the scale the canvas is draw…
- L285-304 `handle_display_tool(command: String, args: Dictionary) -> void` — Applies one window or display tool from the tester palette. These are the tester's own hand on the window, not a stored preference: they are honoured even on a…
- L434-435 `supports_msaa() -> bool` — Whether the renderer can anti-alias 2D at all. The GL Compatibility renderer cannot - `2D MSAA is not yet supported for GLES3.` is the only thing the call produ…

Private:
- L310-313 `_state`
- L319-323 `_feature_active`
- L326-329 `_path_in`
- L332-342 `_build_revert_dialog`
- L347-351 `_open_revert`
- L357-360 `_drop_pending`
- L365-368 `_restore_keyboard`
- L371-379 `_apply_graphics`
- L382-388 `_apply_window`
- L391-394 `_screen_count`
- L397-404 `_monitor_sizes`
- L407-410 `_primary_screen`
- L413-416 `_apply_vsync`
- L419-428 `_vsync_mode`
- L438-444 `_apply_msaa`
- L447-456 `_msaa_level`
- L459-466 `_apply_accessibility`
- L469-472 `_refresh_unit_accessibility`
- L475-481 `_apply_log_contrast`
- L484-490 `_apply_content_aspect`
- L493-499 `_apply_ui_scale`
- L503-514 `_apply_oversampling`
- L517-520 `_canvas_writable`
- L523-526 `_embedded`
- L529-534 `_window`
- L537-541 `_build_scale_keeper`
- L544-559 `_reconcile_window`
- L562-570 `_hop_monitor`
- L573-580 `_open_portrait_window`
- L583-589 `_debug_popup`
- L592-598 `_bind_debug_menu`
- L601-605 `_refresh_debug_menu`
- L608-615 `_to_float`
- L619-620 `_on_opened`
- L623-633 `_on_graphics_changed`
- L636-639 `_on_accessibility_changed`
- L642-643 `_on_accepted`
- L646-647 `_on_cancelled`
- L650-651 `_on_restore_defaults`
- L654-656 `_on_revert_kept`
- L659-667 `_on_revert_reverted`

Uses: AccessibilityProfile, AccessibilitySettings, BattleScene, ColorblindOverlay, DebugMenuPopup, DisplayModePlan, DisplayRevertDialog, DisplayScaleKeeper, DisplayWindowBackend, FeatureFlags, FontOversampling, GameState, GraphicsSettings, SettingsPopup
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/DisplayDebugPlaytestTest.gd, GDTest/DisplayOptionBindingTest.gd, GDTest/DisplayRevertPlaytestTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

