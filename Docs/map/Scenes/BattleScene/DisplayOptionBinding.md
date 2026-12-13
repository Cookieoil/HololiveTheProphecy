<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/DisplayOptionBinding.gd` — `class_name DisplayOptionBinding` extends `RefCounted`

`616` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the display and accessibility halves of the options window: the GraphicsSettings and AccessibilitySettings records, the colour-blind overlay and the engine…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L20 `GRAPHICS_FILE_NAME: String = "graphics_settings.json"`
- L21 `ACCESSIBILITY_FILE_NAME: String = "accessibility_settings.json"`
- L25 `HIGH_CONTRAST_COLOR: Color = Color(1.0, 0.98, 0.86)` — The brighter battle-log colour the high-contrast option asks for. The default is removed rather than restored, so the log keeps whatever the theme says unless t…
- L28 `FLAG_NAME: String = "display_accessibility_settings"` — Staged flag that bounds both pages (Data/json/features.json). Off hides the two pages and stops the stored records from being applied, so rollback is one JSON e…

State:
- L33 `settings: GraphicsSettings` — The display record. The Graphics page renders it.
- L35 `accessibility: AccessibilitySettings` — The accessibility record. The Accessibility page renders it.
- L37 `overlay: ColorblindOverlay` — The full-screen correction layer. Built in setup(), above every other layer.
- L40 `revert_dialog: DisplayRevertDialog` — The confirmation a display-mode change waits behind. Built in setup(), on the options layer so it always covers the window it is asking about.
- L43 `revert_duration: float = DisplayRevertDialog.DEFAULT_DURATION` — How long the confirmation waits for an answer. A real run gets the shipped fifteen seconds; tooling and a test shorten it rather than sit through it.
- L47 `window_backend: DisplayWindowBackend = DisplayWindowBackend.new()` — The engine calls a display change makes. Injectable so a test can record the sequence a two-monitor machine would receive: a headless runner has one screen and…
- L50 `scale_keeper: DisplayScaleKeeper` — The node that notices the player moving the window to another monitor. Built in setup(), so a change nobody asked for through the options window still re-applie…
- L53 `window_override: Window` — A window a test can point the binding at instead of the scene's real one. Null in a run, which uses the viewport the battle scene is drawn on.
- L57 `_scene: BattleScene`
- L58 `_popup: SettingsPopup`
- L59 `_graphics_snapshot: Dictionary = {}`
- L60 `_accessibility_snapshot: Dictionary = {}`
- L61 `_applying: bool = false`
- L62 `_pending_revert: Dictionary = {}`
- L64 `_scratch_records: bool = false`
- L65 `_settle: bool = false`
- L66 `_oversampling_choice: float = FontOversampling.AUTOMATIC`

Public API:
- L76-97 `setup(scene: BattleScene, popup: SettingsPopup, scratch_dir: String) -> void` — Wires the binding to its scene and popup, loads both records from `scratch_dir` (or their real `user://` paths) and connects the two pages' requests. The tester…
- L103-107 `open() -> void` — The options window just opened: remember both records so Cancel can put them back, and paint the two pages from what the engine is actually running.
- L111-119 `refresh() -> void` — Repaints both pages without emitting a change signal.
- L124-128 `apply_all() -> void` — Turns both records into engine calls. Called after every preview, so the board changes while the player is still looking at the options window.
- L131-134 `save() -> void` — Keeps both records and writes them to disk. Called by the window's Apply.
- L138-147 `restore() -> void` — Puts both records back to the state the window opened with. Called by Cancel.
- L156-161 `restore_defaults() -> void` — Puts both records back where they shipped. Called by Restore Defaults. Deliberately unconfirmed: the default display mode is windowed 1280x720 on the monitor th…
- L170-185 `resync() -> void` — Re-applies the display contract to the window as it is now (not as the record was written): adopts the monitor it is really on, cuts a window that no longer fit…
- L192-226 `display_snapshot() -> Dictionary` — The window's live display state, as the debug palette shows it: which monitor it is on, what shape that monitor and the window are, the scale the canvas is draw…
- L232-251 `handle_display_tool(command: String, args: Dictionary) -> void` — Applies one window or display tool from the tester palette. These are the tester's own hand on the window, not a stored preference: they are honoured even on a…
- L368-369 `supports_msaa() -> bool` — Whether the renderer can anti-alias 2D at all. The GL Compatibility renderer cannot - `2D MSAA is not yet supported for GLES3.` is the only thing the call produ…

Private:
- L257-260 `_state`
- L263-267 `_feature_active`
- L270-273 `_path_in`
- L276-283 `_build_revert_dialog`
- L286-290 `_open_revert`
- L293-296 `_drop_pending`
- L299-302 `_restore_keyboard`
- L305-313 `_apply_graphics`
- L316-322 `_apply_window`
- L325-328 `_screen_count`
- L331-338 `_monitor_sizes`
- L341-344 `_primary_screen`
- L347-350 `_apply_vsync`
- L353-362 `_vsync_mode`
- L372-378 `_apply_msaa`
- L381-390 `_msaa_level`
- L393-400 `_apply_accessibility`
- L403-409 `_refresh_unit_accessibility`
- L412-418 `_apply_log_contrast`
- L421-427 `_apply_content_aspect`
- L430-436 `_apply_ui_scale`
- L439-452 `_apply_oversampling`
- L455-458 `_canvas_writable`
- L461-464 `_embedded`
- L467-472 `_window`
- L475-479 `_build_scale_keeper`
- L482-488 `_reapply_canvas_contract`
- L491-506 `_reconcile_window`
- L509-517 `_hop_monitor`
- L520-527 `_open_portrait_window`
- L530-536 `_debug_popup`
- L539-545 `_bind_debug_menu`
- L548-552 `_refresh_debug_menu`
- L555-562 `_to_float`
- L566-567 `_on_opened`
- L570-580 `_on_graphics_changed`
- L583-586 `_on_accessibility_changed`
- L589-590 `_on_accepted`
- L593-594 `_on_cancelled`
- L597-598 `_on_restore_defaults`
- L601-603 `_on_revert_kept`
- L606-614 `_on_revert_reverted`

Uses: AccessibilityProfile, AccessibilitySettings, BattleScene, ColorblindOverlay, DebugMenuPopup, DisplayModePlan, DisplayRevertDialog, DisplayScaleKeeper, DisplayWindowBackend, FeatureFlags, FontOversampling, GameState, GraphicsSettings, SettingsPopup
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/DisplayDebugPlaytestTest.gd, GDTest/DisplayOptionBindingTest.gd, GDTest/DisplayRevertPlaytestTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

