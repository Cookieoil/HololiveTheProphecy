<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/DisplayOptionBinding.gd` — `class_name DisplayOptionBinding` extends `RefCounted`

`582` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the display and accessibility halves of the options window: the GraphicsSettings and AccessibilitySettings records, the colour-blind overlay and the engine…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L40 `GRAPHICS_FILE_NAME: String = "graphics_settings.json"`
- L41 `ACCESSIBILITY_FILE_NAME: String = "accessibility_settings.json"`
- L45 `HIGH_CONTRAST_COLOR: Color = Color(1.0, 0.98, 0.86)` — The brighter battle-log colour the high-contrast option asks for. The default is removed rather than restored, so the log keeps whatever the theme says unless t…
- L48 `FLAG_NAME: String = "display_accessibility_settings"` — Staged flag that bounds both pages (Data/json/features.json). Off hides the two pages and stops the stored records from being applied, so rollback is one JSON e…

State:
- L53 `settings: GraphicsSettings` — The display record. The Graphics page renders it.
- L55 `accessibility: AccessibilitySettings` — The accessibility record. The Accessibility page renders it.
- L57 `overlay: ColorblindOverlay` — The full-screen correction layer. Built in setup(), above every other layer.
- L60 `revert_dialog: DisplayRevertDialog` — The confirmation a display-mode change waits behind. Built in setup(), on the options layer so it always covers the window it is asking about.
- L63 `revert_duration: float = DisplayRevertDialog.DEFAULT_DURATION` — How long the confirmation waits for an answer. A real run gets the shipped fifteen seconds; tooling and a test shorten it rather than sit through it.
- L67 `window_backend: DisplayWindowBackend = DisplayWindowBackend.new()` — The engine calls a display change makes. Injectable so a test can record the sequence a two-monitor machine would receive: a headless runner has one screen and…
- L70 `scale_keeper: DisplayScaleKeeper` — The node that notices the player moving the window to another monitor. Built in setup(), so a change nobody asked for through the options window still re-applie…
- L73 `window_override: Window` — A window a test can point the binding at instead of the scene's real one. Null in a run, which uses the viewport the battle scene is drawn on.
- L77 `_scene: BattleScene`
- L78 `_popup: SettingsPopup`
- L79 `_graphics_snapshot: Dictionary = {}`
- L80 `_accessibility_snapshot: Dictionary = {}`
- L82 `_applying: bool = false`
- L85 `_pending_revert: Dictionary = {}`
- L90 `_scratch_records: bool = false`

Public API:
- L100-121 `setup(scene: BattleScene, popup: SettingsPopup, scratch_dir: String) -> void` — Wires the binding to its scene and popup, loads both records from `scratch_dir` (or their real `user://` paths) and connects the two pages' requests. The tester…
- L127-131 `open() -> void` — The options window just opened: remember both records so Cancel can put them back, and paint the two pages from what the engine is actually running.
- L135-141 `refresh() -> void` — Repaints both pages without emitting a change signal.
- L146-150 `apply_all() -> void` — Turns both records into engine calls. Called after every preview, so the board changes while the player is still looking at the options window.
- L154-157 `save() -> void` — Keeps both records and writes them to disk. Called by the window's Apply.
- L161-170 `restore() -> void` — Puts both records back to the state the window opened with. Called by Cancel.
- L177-182 `restore_defaults() -> void` — Puts both records back where they shipped. Called by Restore Defaults. Deliberately unconfirmed: the default display mode is windowed 1280x720 on the first moni…
- L200-210 `resync() -> void` — Re-applies the display contract to the window as it is now, rather than to the record as it was written. Called by the keeper when the player drags the window o…
- L216-248 `display_snapshot() -> Dictionary` — The window's live display state, as the debug palette shows it: which monitor it is on, what shape that monitor and the window are, the scale the canvas is draw…
- L254-271 `handle_display_tool(command: String, args: Dictionary) -> void` — Applies one window or display tool from the tester palette. These are the tester's own hand on the window, not a stored preference: they are honoured even on a…

Private:
- L277-280 `_state`
- L286-290 `_feature_active`
- L293-296 `_path_in`
- L299-309 `_build_revert_dialog`
- L314-318 `_open_revert`
- L324-327 `_drop_pending`
- L332-335 `_restore_keyboard`
- L338-343 `_apply_graphics`
- L346-349 `_apply_window`
- L352-355 `_screen_count`
- L358-361 `_apply_vsync`
- L364-373 `_vsync_mode`
- L376-382 `_apply_msaa`
- L385-394 `_msaa_level`
- L397-403 `_apply_accessibility`
- L406-409 `_refresh_unit_accessibility`
- L412-418 `_apply_log_contrast`
- L421-427 `_apply_content_aspect`
- L430-436 `_apply_ui_scale`
- L439-442 `_canvas_writable`
- L445-450 `_window`
- L453-457 `_build_scale_keeper`
- L460-476 `_reconcile_window`
- L479-487 `_hop_monitor`
- L490-497 `_open_portrait_window`
- L500-506 `_debug_popup`
- L509-515 `_bind_debug_menu`
- L518-522 `_refresh_debug_menu`
- L525-532 `_to_float`
- L536-537 `_on_opened`
- L540-546 `_on_graphics_changed`
- L549-552 `_on_accessibility_changed`
- L555-556 `_on_accepted`
- L559-560 `_on_cancelled`
- L563-564 `_on_restore_defaults`
- L567-569 `_on_revert_kept`
- L572-580 `_on_revert_reverted`

Uses: AccessibilityProfile, AccessibilitySettings, BattleScene, ColorblindOverlay, DebugMenuPopup, DisplayModePlan, DisplayRevertDialog, DisplayScaleKeeper, DisplayWindowBackend, FeatureFlags, GameState, GraphicsSettings, SettingsPopup
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/DisplayDebugPlaytestTest.gd, GDTest/DisplayOptionBindingTest.gd, GDTest/DisplayRevertPlaytestTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

