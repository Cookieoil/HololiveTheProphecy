<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/DisplayOptionBinding.gd` — `class_name DisplayOptionBinding` extends `RefCounted`

`694` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the display and accessibility halves of the options window: the GraphicsSettings and AccessibilitySettings records, the colour-blind overlay and the engine…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L63 `GRAPHICS_FILE_NAME: String = "graphics_settings.json"`
- L64 `ACCESSIBILITY_FILE_NAME: String = "accessibility_settings.json"`
- L68 `HIGH_CONTRAST_COLOR: Color = Color(1.0, 0.98, 0.86)` — The brighter battle-log colour the high-contrast option asks for. The default is removed rather than restored, so the log keeps whatever the theme says unless t…
- L71 `FLAG_NAME: String = "display_accessibility_settings"` — Staged flag that bounds both pages (Data/json/features.json). Off hides the two pages and stops the stored records from being applied, so rollback is one JSON e…

State:
- L76 `settings: GraphicsSettings` — The display record. The Graphics page renders it.
- L78 `accessibility: AccessibilitySettings` — The accessibility record. The Accessibility page renders it.
- L80 `overlay: ColorblindOverlay` — The full-screen correction layer. Built in setup(), above every other layer.
- L83 `revert_dialog: DisplayRevertDialog` — The confirmation a display-mode change waits behind. Built in setup(), on the options layer so it always covers the window it is asking about.
- L86 `revert_duration: float = DisplayRevertDialog.DEFAULT_DURATION` — How long the confirmation waits for an answer. A real run gets the shipped fifteen seconds; tooling and a test shorten it rather than sit through it.
- L90 `window_backend: DisplayWindowBackend = DisplayWindowBackend.new()` — The engine calls a display change makes. Injectable so a test can record the sequence a two-monitor machine would receive: a headless runner has one screen and…
- L93 `scale_keeper: DisplayScaleKeeper` — The node that notices the player moving the window to another monitor. Built in setup(), so a change nobody asked for through the options window still re-applie…
- L96 `window_override: Window` — A window a test can point the binding at instead of the scene's real one. Null in a run, which uses the viewport the battle scene is drawn on.
- L100 `_scene: BattleScene`
- L101 `_popup: SettingsPopup`
- L102 `_graphics_snapshot: Dictionary = {}`
- L103 `_accessibility_snapshot: Dictionary = {}`
- L105 `_applying: bool = false`
- L108 `_pending_revert: Dictionary = {}`
- L111 `_scratch_records: bool = false`
- L112 `_settle: bool = false`
- L114 `_oversampling_choice: float = FontOversampling.AUTOMATIC`

Public API:
- L124-145 `setup(scene: BattleScene, popup: SettingsPopup, scratch_dir: String) -> void` — Wires the binding to its scene and popup, loads both records from `scratch_dir` (or their real `user://` paths) and connects the two pages' requests. The tester…
- L151-155 `open() -> void` — The options window just opened: remember both records so Cancel can put them back, and paint the two pages from what the engine is actually running.
- L159-167 `refresh() -> void` — Repaints both pages without emitting a change signal.
- L172-176 `apply_all() -> void` — Turns both records into engine calls. Called after every preview, so the board changes while the player is still looking at the options window.
- L179-182 `save() -> void` — Keeps both records and writes them to disk. Called by the window's Apply.
- L186-195 `restore() -> void` — Puts both records back to the state the window opened with. Called by Cancel.
- L204-209 `restore_defaults() -> void` — Puts both records back where they shipped. Called by Restore Defaults. Deliberately unconfirmed: the default display mode is windowed 1280x720 on the monitor th…
- L237-252 `resync() -> void` — Re-applies the display contract to the window as it is now, rather than to the record as it was written. Called by the keeper when the player drags the window o…
- L259-293 `display_snapshot() -> Dictionary` — The window's live display state, as the debug palette shows it: which monitor it is on, what shape that monitor and the window are, the scale the canvas is draw…
- L299-318 `handle_display_tool(command: String, args: Dictionary) -> void` — Applies one window or display tool from the tester palette. These are the tester's own hand on the window, not a stored preference: they are honoured even on a…
- L448-449 `supports_msaa() -> bool` — Whether the renderer can anti-alias 2D at all. The GL Compatibility renderer cannot - `2D MSAA is not yet supported for GLES3.` is the only thing the call produ…

Private:
- L324-327 `_state`
- L333-337 `_feature_active`
- L340-343 `_path_in`
- L346-356 `_build_revert_dialog`
- L361-365 `_open_revert`
- L371-374 `_drop_pending`
- L379-382 `_restore_keyboard`
- L385-393 `_apply_graphics`
- L396-402 `_apply_window`
- L405-408 `_screen_count`
- L411-418 `_monitor_sizes`
- L421-424 `_primary_screen`
- L427-430 `_apply_vsync`
- L433-442 `_vsync_mode`
- L452-458 `_apply_msaa`
- L461-470 `_msaa_level`
- L473-480 `_apply_accessibility`
- L483-486 `_refresh_unit_accessibility`
- L489-495 `_apply_log_contrast`
- L498-504 `_apply_content_aspect`
- L507-513 `_apply_ui_scale`
- L517-530 `_apply_oversampling`
- L533-536 `_canvas_writable`
- L539-542 `_embedded`
- L545-550 `_window`
- L553-557 `_build_scale_keeper`
- L560-566 `_reapply_canvas_contract`
- L569-584 `_reconcile_window`
- L587-595 `_hop_monitor`
- L598-605 `_open_portrait_window`
- L608-614 `_debug_popup`
- L617-623 `_bind_debug_menu`
- L626-630 `_refresh_debug_menu`
- L633-640 `_to_float`
- L644-645 `_on_opened`
- L648-658 `_on_graphics_changed`
- L661-664 `_on_accessibility_changed`
- L667-668 `_on_accepted`
- L671-672 `_on_cancelled`
- L675-676 `_on_restore_defaults`
- L679-681 `_on_revert_kept`
- L684-692 `_on_revert_reverted`

Uses: AccessibilityProfile, AccessibilitySettings, BattleScene, ColorblindOverlay, DebugMenuPopup, DisplayModePlan, DisplayRevertDialog, DisplayScaleKeeper, DisplayWindowBackend, FeatureFlags, FontOversampling, GameState, GraphicsSettings, SettingsPopup
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/DisplayDebugPlaytestTest.gd, GDTest/DisplayOptionBindingTest.gd, GDTest/DisplayRevertPlaytestTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

