<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/DisplayOptionBinding.gd` — `class_name DisplayOptionBinding` extends `RefCounted`

`639` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the display and accessibility halves of the options window: the GraphicsSettings and AccessibilitySettings records, the colour-blind overlay and the engine…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L48 `GRAPHICS_FILE_NAME: String = "graphics_settings.json"`
- L49 `ACCESSIBILITY_FILE_NAME: String = "accessibility_settings.json"`
- L53 `HIGH_CONTRAST_COLOR: Color = Color(1.0, 0.98, 0.86)` — The brighter battle-log colour the high-contrast option asks for. The default is removed rather than restored, so the log keeps whatever the theme says unless t…
- L56 `FLAG_NAME: String = "display_accessibility_settings"` — Staged flag that bounds both pages (Data/json/features.json). Off hides the two pages and stops the stored records from being applied, so rollback is one JSON e…

State:
- L61 `settings: GraphicsSettings` — The display record. The Graphics page renders it.
- L63 `accessibility: AccessibilitySettings` — The accessibility record. The Accessibility page renders it.
- L65 `overlay: ColorblindOverlay` — The full-screen correction layer. Built in setup(), above every other layer.
- L68 `revert_dialog: DisplayRevertDialog` — The confirmation a display-mode change waits behind. Built in setup(), on the options layer so it always covers the window it is asking about.
- L71 `revert_duration: float = DisplayRevertDialog.DEFAULT_DURATION` — How long the confirmation waits for an answer. A real run gets the shipped fifteen seconds; tooling and a test shorten it rather than sit through it.
- L75 `window_backend: DisplayWindowBackend = DisplayWindowBackend.new()` — The engine calls a display change makes. Injectable so a test can record the sequence a two-monitor machine would receive: a headless runner has one screen and…
- L78 `scale_keeper: DisplayScaleKeeper` — The node that notices the player moving the window to another monitor. Built in setup(), so a change nobody asked for through the options window still re-applie…
- L81 `window_override: Window` — A window a test can point the binding at instead of the scene's real one. Null in a run, which uses the viewport the battle scene is drawn on.
- L85 `_scene: BattleScene`
- L86 `_popup: SettingsPopup`
- L87 `_graphics_snapshot: Dictionary = {}`
- L88 `_accessibility_snapshot: Dictionary = {}`
- L90 `_applying: bool = false`
- L93 `_pending_revert: Dictionary = {}`
- L98 `_scratch_records: bool = false`
- L99 `_settle: bool = false`

Public API:
- L109-130 `setup(scene: BattleScene, popup: SettingsPopup, scratch_dir: String) -> void` — Wires the binding to its scene and popup, loads both records from `scratch_dir` (or their real `user://` paths) and connects the two pages' requests. The tester…
- L136-140 `open() -> void` — The options window just opened: remember both records so Cancel can put them back, and paint the two pages from what the engine is actually running.
- L144-152 `refresh() -> void` — Repaints both pages without emitting a change signal.
- L157-161 `apply_all() -> void` — Turns both records into engine calls. Called after every preview, so the board changes while the player is still looking at the options window.
- L164-167 `save() -> void` — Keeps both records and writes them to disk. Called by the window's Apply.
- L171-180 `restore() -> void` — Puts both records back to the state the window opened with. Called by Cancel.
- L189-194 `restore_defaults() -> void` — Puts both records back where they shipped. Called by Restore Defaults. Deliberately unconfirmed: the default display mode is windowed 1280x720 on the monitor th…
- L215-228 `resync() -> void` — Re-applies the display contract to the window as it is now, rather than to the record as it was written. Called by the keeper when the player drags the window o…
- L234-267 `display_snapshot() -> Dictionary` — The window's live display state, as the debug palette shows it: which monitor it is on, what shape that monitor and the window are, the scale the canvas is draw…
- L273-291 `handle_display_tool(command: String, args: Dictionary) -> void` — Applies one window or display tool from the tester palette. These are the tester's own hand on the window, not a stored preference: they are honoured even on a…
- L420-421 `supports_msaa() -> bool` — Whether the renderer can anti-alias 2D at all. The GL Compatibility renderer cannot - `2D MSAA is not yet supported for GLES3.` is the only thing the call produ…

Private:
- L297-300 `_state`
- L306-310 `_feature_active`
- L313-316 `_path_in`
- L319-329 `_build_revert_dialog`
- L334-338 `_open_revert`
- L344-347 `_drop_pending`
- L352-355 `_restore_keyboard`
- L358-365 `_apply_graphics`
- L368-374 `_apply_window`
- L377-380 `_screen_count`
- L383-390 `_monitor_sizes`
- L393-396 `_primary_screen`
- L399-402 `_apply_vsync`
- L405-414 `_vsync_mode`
- L424-430 `_apply_msaa`
- L433-442 `_msaa_level`
- L445-451 `_apply_accessibility`
- L454-457 `_refresh_unit_accessibility`
- L460-466 `_apply_log_contrast`
- L469-475 `_apply_content_aspect`
- L478-484 `_apply_ui_scale`
- L487-490 `_canvas_writable`
- L493-496 `_embedded`
- L499-504 `_window`
- L507-511 `_build_scale_keeper`
- L514-529 `_reconcile_window`
- L532-540 `_hop_monitor`
- L543-550 `_open_portrait_window`
- L553-559 `_debug_popup`
- L562-568 `_bind_debug_menu`
- L571-575 `_refresh_debug_menu`
- L578-585 `_to_float`
- L589-590 `_on_opened`
- L593-603 `_on_graphics_changed`
- L606-609 `_on_accessibility_changed`
- L612-613 `_on_accepted`
- L616-617 `_on_cancelled`
- L620-621 `_on_restore_defaults`
- L624-626 `_on_revert_kept`
- L629-637 `_on_revert_reverted`

Uses: AccessibilityProfile, AccessibilitySettings, BattleScene, ColorblindOverlay, DebugMenuPopup, DisplayModePlan, DisplayRevertDialog, DisplayScaleKeeper, DisplayWindowBackend, FeatureFlags, GameState, GraphicsSettings, SettingsPopup
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/DisplayDebugPlaytestTest.gd, GDTest/DisplayOptionBindingTest.gd, GDTest/DisplayRevertPlaytestTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

