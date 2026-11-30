<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/DisplayOptionBinding.gd` — `class_name DisplayOptionBinding` extends `RefCounted`

`608` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the display and accessibility halves of the options window: the GraphicsSettings and AccessibilitySettings records, the colour-blind overlay and the engine…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L45 `GRAPHICS_FILE_NAME: String = "graphics_settings.json"`
- L46 `ACCESSIBILITY_FILE_NAME: String = "accessibility_settings.json"`
- L50 `HIGH_CONTRAST_COLOR: Color = Color(1.0, 0.98, 0.86)` — The brighter battle-log colour the high-contrast option asks for. The default is removed rather than restored, so the log keeps whatever the theme says unless t…
- L53 `FLAG_NAME: String = "display_accessibility_settings"` — Staged flag that bounds both pages (Data/json/features.json). Off hides the two pages and stops the stored records from being applied, so rollback is one JSON e…

State:
- L58 `settings: GraphicsSettings` — The display record. The Graphics page renders it.
- L60 `accessibility: AccessibilitySettings` — The accessibility record. The Accessibility page renders it.
- L62 `overlay: ColorblindOverlay` — The full-screen correction layer. Built in setup(), above every other layer.
- L65 `revert_dialog: DisplayRevertDialog` — The confirmation a display-mode change waits behind. Built in setup(), on the options layer so it always covers the window it is asking about.
- L68 `revert_duration: float = DisplayRevertDialog.DEFAULT_DURATION` — How long the confirmation waits for an answer. A real run gets the shipped fifteen seconds; tooling and a test shorten it rather than sit through it.
- L72 `window_backend: DisplayWindowBackend = DisplayWindowBackend.new()` — The engine calls a display change makes. Injectable so a test can record the sequence a two-monitor machine would receive: a headless runner has one screen and…
- L75 `scale_keeper: DisplayScaleKeeper` — The node that notices the player moving the window to another monitor. Built in setup(), so a change nobody asked for through the options window still re-applie…
- L78 `window_override: Window` — A window a test can point the binding at instead of the scene's real one. Null in a run, which uses the viewport the battle scene is drawn on.
- L82 `_scene: BattleScene`
- L83 `_popup: SettingsPopup`
- L84 `_graphics_snapshot: Dictionary = {}`
- L85 `_accessibility_snapshot: Dictionary = {}`
- L87 `_applying: bool = false`
- L90 `_pending_revert: Dictionary = {}`
- L95 `_scratch_records: bool = false`
- L96 `_settle: bool = false`

Public API:
- L106-127 `setup(scene: BattleScene, popup: SettingsPopup, scratch_dir: String) -> void` — Wires the binding to its scene and popup, loads both records from `scratch_dir` (or their real `user://` paths) and connects the two pages' requests. The tester…
- L133-137 `open() -> void` — The options window just opened: remember both records so Cancel can put them back, and paint the two pages from what the engine is actually running.
- L141-147 `refresh() -> void` — Repaints both pages without emitting a change signal.
- L152-156 `apply_all() -> void` — Turns both records into engine calls. Called after every preview, so the board changes while the player is still looking at the options window.
- L159-162 `save() -> void` — Keeps both records and writes them to disk. Called by the window's Apply.
- L166-175 `restore() -> void` — Puts both records back to the state the window opened with. Called by Cancel.
- L182-187 `restore_defaults() -> void` — Puts both records back where they shipped. Called by Restore Defaults. Deliberately unconfirmed: the default display mode is windowed 1280x720 on the first moni…
- L208-221 `resync() -> void` — Re-applies the display contract to the window as it is now, rather than to the record as it was written. Called by the keeper when the player drags the window o…
- L227-260 `display_snapshot() -> Dictionary` — The window's live display state, as the debug palette shows it: which monitor it is on, what shape that monitor and the window are, the scale the canvas is draw…
- L266-284 `handle_display_tool(command: String, args: Dictionary) -> void` — Applies one window or display tool from the tester palette. These are the tester's own hand on the window, not a stored preference: they are honoured even on a…

Private:
- L290-293 `_state`
- L299-303 `_feature_active`
- L306-309 `_path_in`
- L312-322 `_build_revert_dialog`
- L327-331 `_open_revert`
- L337-340 `_drop_pending`
- L345-348 `_restore_keyboard`
- L351-358 `_apply_graphics`
- L361-367 `_apply_window`
- L370-373 `_screen_count`
- L376-379 `_apply_vsync`
- L382-391 `_vsync_mode`
- L394-400 `_apply_msaa`
- L403-412 `_msaa_level`
- L415-421 `_apply_accessibility`
- L424-427 `_refresh_unit_accessibility`
- L430-436 `_apply_log_contrast`
- L439-445 `_apply_content_aspect`
- L448-454 `_apply_ui_scale`
- L457-460 `_canvas_writable`
- L463-466 `_embedded`
- L469-474 `_window`
- L477-481 `_build_scale_keeper`
- L484-500 `_reconcile_window`
- L503-511 `_hop_monitor`
- L514-521 `_open_portrait_window`
- L524-530 `_debug_popup`
- L533-539 `_bind_debug_menu`
- L542-546 `_refresh_debug_menu`
- L549-556 `_to_float`
- L560-561 `_on_opened`
- L564-572 `_on_graphics_changed`
- L575-578 `_on_accessibility_changed`
- L581-582 `_on_accepted`
- L585-586 `_on_cancelled`
- L589-590 `_on_restore_defaults`
- L593-595 `_on_revert_kept`
- L598-606 `_on_revert_reverted`

Uses: AccessibilityProfile, AccessibilitySettings, BattleScene, ColorblindOverlay, DebugMenuPopup, DisplayModePlan, DisplayRevertDialog, DisplayScaleKeeper, DisplayWindowBackend, FeatureFlags, GameState, GraphicsSettings, SettingsPopup
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/DisplayDebugPlaytestTest.gd, GDTest/DisplayOptionBindingTest.gd, GDTest/DisplayRevertPlaytestTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

