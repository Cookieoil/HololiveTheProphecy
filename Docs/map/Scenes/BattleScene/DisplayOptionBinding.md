<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/DisplayOptionBinding.gd` — `class_name DisplayOptionBinding` extends `RefCounted`

`675` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L218-233 `resync() -> void` — Re-applies the display contract to the window as it is now (not as the record was written): adopts the monitor it is really on, cuts a window that no longer fit…
- L240-274 `display_snapshot() -> Dictionary` — The window's live display state, as the debug palette shows it: which monitor it is on, what shape that monitor and the window are, the scale the canvas is draw…
- L280-299 `handle_display_tool(command: String, args: Dictionary) -> void` — Applies one window or display tool from the tester palette. These are the tester's own hand on the window, not a stored preference: they are honoured even on a…
- L429-430 `supports_msaa() -> bool` — Whether the renderer can anti-alias 2D at all. The GL Compatibility renderer cannot - `2D MSAA is not yet supported for GLES3.` is the only thing the call produ…

Private:
- L305-308 `_state`
- L314-318 `_feature_active`
- L321-324 `_path_in`
- L327-337 `_build_revert_dialog`
- L342-346 `_open_revert`
- L352-355 `_drop_pending`
- L360-363 `_restore_keyboard`
- L366-374 `_apply_graphics`
- L377-383 `_apply_window`
- L386-389 `_screen_count`
- L392-399 `_monitor_sizes`
- L402-405 `_primary_screen`
- L408-411 `_apply_vsync`
- L414-423 `_vsync_mode`
- L433-439 `_apply_msaa`
- L442-451 `_msaa_level`
- L454-461 `_apply_accessibility`
- L464-467 `_refresh_unit_accessibility`
- L470-476 `_apply_log_contrast`
- L479-485 `_apply_content_aspect`
- L488-494 `_apply_ui_scale`
- L498-511 `_apply_oversampling`
- L514-517 `_canvas_writable`
- L520-523 `_embedded`
- L526-531 `_window`
- L534-538 `_build_scale_keeper`
- L541-547 `_reapply_canvas_contract`
- L550-565 `_reconcile_window`
- L568-576 `_hop_monitor`
- L579-586 `_open_portrait_window`
- L589-595 `_debug_popup`
- L598-604 `_bind_debug_menu`
- L607-611 `_refresh_debug_menu`
- L614-621 `_to_float`
- L625-626 `_on_opened`
- L629-639 `_on_graphics_changed`
- L642-645 `_on_accessibility_changed`
- L648-649 `_on_accepted`
- L652-653 `_on_cancelled`
- L656-657 `_on_restore_defaults`
- L660-662 `_on_revert_kept`
- L665-673 `_on_revert_reverted`

Uses: AccessibilityProfile, AccessibilitySettings, BattleScene, ColorblindOverlay, DebugMenuPopup, DisplayModePlan, DisplayRevertDialog, DisplayScaleKeeper, DisplayWindowBackend, FeatureFlags, FontOversampling, GameState, GraphicsSettings, SettingsPopup
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/DisplayDebugPlaytestTest.gd, GDTest/DisplayOptionBindingTest.gd, GDTest/DisplayRevertPlaytestTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

