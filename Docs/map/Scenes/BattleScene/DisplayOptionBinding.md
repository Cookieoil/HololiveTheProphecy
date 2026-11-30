<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/DisplayOptionBinding.gd` — `class_name DisplayOptionBinding` extends `RefCounted`

`366` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the display and accessibility halves of the options window: the GraphicsSettings and AccessibilitySettings records, the colour-blind overlay and the engine…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L31 `GRAPHICS_FILE_NAME: String = "graphics_settings.json"`
- L32 `ACCESSIBILITY_FILE_NAME: String = "accessibility_settings.json"`
- L36 `HIGH_CONTRAST_COLOR: Color = Color(1.0, 0.98, 0.86)` — The brighter battle-log colour the high-contrast option asks for. The default is removed rather than restored, so the log keeps whatever the theme says unless t…
- L39 `FLAG_NAME: String = "display_accessibility_settings"` — Staged flag that bounds both pages (Data/json/features.json). Off hides the two pages and stops the stored records from being applied, so rollback is one JSON e…

State:
- L44 `settings: GraphicsSettings` — The display record. The Graphics page renders it.
- L46 `accessibility: AccessibilitySettings` — The accessibility record. The Accessibility page renders it.
- L48 `overlay: ColorblindOverlay` — The full-screen correction layer. Built in setup(), above every other layer.
- L51 `revert_dialog: DisplayRevertDialog` — The confirmation a display-mode change waits behind. Built in setup(), on the options layer so it always covers the window it is asking about.
- L54 `revert_duration: float = DisplayRevertDialog.DEFAULT_DURATION` — How long the confirmation waits for an answer. A real run gets the shipped fifteen seconds; tooling and a test shorten it rather than sit through it.
- L58 `window_backend: DisplayWindowBackend = DisplayWindowBackend.new()` — The engine calls a display change makes. Injectable so a test can record the sequence a two-monitor machine would receive: a headless runner has one screen and…
- L62 `_scene: BattleScene`
- L63 `_popup: SettingsPopup`
- L64 `_graphics_snapshot: Dictionary = {}`
- L65 `_accessibility_snapshot: Dictionary = {}`
- L69 `_pending_revert: Dictionary = {}`
- L74 `_scratch_records: bool = false`

Public API:
- L80-99 `setup(scene: BattleScene, popup: SettingsPopup, scratch_dir: String) -> void` — Wires the binding to its scene and popup, loads both records from `scratch_dir` (or their real `user://` paths) and connects the two pages' requests.
- L105-109 `open() -> void` — The options window just opened: remember both records so Cancel can put them back, and paint the two pages from what the engine is actually running.
- L113-118 `refresh() -> void` — Repaints both pages without emitting a change signal.
- L123-127 `apply_all() -> void` — Turns both records into engine calls. Called after every preview, so the board changes while the player is still looking at the options window.
- L131-134 `save() -> void` — Keeps both records and writes them to disk. Called by the window's Apply.
- L138-147 `restore() -> void` — Puts both records back to the state the window opened with. Called by Cancel.
- L154-159 `restore_defaults() -> void` — Puts both records back where they shipped. Called by Restore Defaults. Deliberately unconfirmed: the default display mode is windowed 1280x720 on the first moni…

Private:
- L164-167 `_state`
- L173-177 `_feature_active`
- L180-183 `_path_in`
- L186-196 `_build_revert_dialog`
- L201-205 `_open_revert`
- L211-214 `_drop_pending`
- L219-222 `_restore_keyboard`
- L225-229 `_apply_graphics`
- L232-235 `_apply_window`
- L238-241 `_screen_count`
- L244-247 `_apply_vsync`
- L250-259 `_vsync_mode`
- L262-268 `_apply_msaa`
- L271-280 `_msaa_level`
- L283-289 `_apply_accessibility`
- L292-295 `_refresh_unit_accessibility`
- L298-304 `_apply_log_contrast`
- L307-315 `_apply_ui_scale`
- L320-321 `_on_opened`
- L324-330 `_on_graphics_changed`
- L333-336 `_on_accessibility_changed`
- L339-340 `_on_accepted`
- L343-344 `_on_cancelled`
- L347-348 `_on_restore_defaults`
- L351-353 `_on_revert_kept`
- L356-364 `_on_revert_reverted`

Uses: AccessibilityProfile, AccessibilitySettings, BattleScene, ColorblindOverlay, DisplayRevertDialog, DisplayWindowBackend, FeatureFlags, GameState, GraphicsSettings, SettingsPopup
Used by: GDTest/AccessibilityPlaytestTest.gd, GDTest/BattleScenePlaytestTest.gd, GDTest/DisplayOptionBindingTest.gd, GDTest/DisplayRevertPlaytestTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

