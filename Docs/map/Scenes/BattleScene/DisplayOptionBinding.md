<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/DisplayOptionBinding.gd` — `class_name DisplayOptionBinding` extends `RefCounted`

`576` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L196-206 `resync() -> void` — Re-applies the display contract to the window as it is now, rather than to the record as it was written. Called by the keeper when the player drags the window o…
- L212-244 `display_snapshot() -> Dictionary` — The window's live display state, as the debug palette shows it: which monitor it is on, what shape that monitor and the window are, the scale the canvas is draw…
- L250-267 `handle_display_tool(command: String, args: Dictionary) -> void` — Applies one window or display tool from the tester palette. These are the tester's own hand on the window, not a stored preference: they are honoured even on a…

Private:
- L273-276 `_state`
- L282-286 `_feature_active`
- L289-292 `_path_in`
- L295-305 `_build_revert_dialog`
- L310-314 `_open_revert`
- L320-323 `_drop_pending`
- L328-331 `_restore_keyboard`
- L334-339 `_apply_graphics`
- L342-345 `_apply_window`
- L348-351 `_screen_count`
- L354-357 `_apply_vsync`
- L360-369 `_vsync_mode`
- L372-378 `_apply_msaa`
- L381-390 `_msaa_level`
- L393-399 `_apply_accessibility`
- L402-405 `_refresh_unit_accessibility`
- L408-414 `_apply_log_contrast`
- L417-423 `_apply_content_aspect`
- L426-432 `_apply_ui_scale`
- L435-438 `_canvas_writable`
- L441-446 `_window`
- L449-453 `_build_scale_keeper`
- L456-470 `_reconcile_window`
- L473-481 `_hop_monitor`
- L484-491 `_open_portrait_window`
- L494-500 `_debug_popup`
- L503-509 `_bind_debug_menu`
- L512-516 `_refresh_debug_menu`
- L519-526 `_to_float`
- L530-531 `_on_opened`
- L534-540 `_on_graphics_changed`
- L543-546 `_on_accessibility_changed`
- L549-550 `_on_accepted`
- L553-554 `_on_cancelled`
- L557-558 `_on_restore_defaults`
- L561-563 `_on_revert_kept`
- L566-574 `_on_revert_reverted`

Uses: AccessibilityProfile, AccessibilitySettings, BattleScene, ColorblindOverlay, DebugMenuPopup, DisplayModePlan, DisplayRevertDialog, DisplayScaleKeeper, DisplayWindowBackend, FeatureFlags, GameState, GraphicsSettings, SettingsPopup
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/DisplayDebugPlaytestTest.gd, GDTest/DisplayOptionBindingTest.gd, GDTest/DisplayRevertPlaytestTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

