<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/DisplayOptionBinding.gd` — `class_name DisplayOptionBinding` extends `RefCounted`

`276` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the display and accessibility halves of the options window: the GraphicsSettings and AccessibilitySettings records, the colour-blind overlay and the engine…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L18 `GRAPHICS_FILE_NAME: String = "graphics_settings.json"`
- L19 `ACCESSIBILITY_FILE_NAME: String = "accessibility_settings.json"`
- L23 `HIGH_CONTRAST_COLOR: Color = Color(1.0, 0.98, 0.86)` — The brighter battle-log colour the high-contrast option asks for. The default is removed rather than restored, so the log keeps whatever the theme says unless t…
- L24 `HEADLESS_DRIVER: String = "headless"`
- L27 `FLAG_NAME: String = "display_accessibility_settings"` — Staged flag that bounds both pages (Data/json/features.json). Off hides the two pages and stops the stored records from being applied, so rollback is one JSON e…

State:
- L32 `settings: GraphicsSettings` — The display record. The Graphics page renders it.
- L34 `accessibility: AccessibilitySettings` — The accessibility record. The Accessibility page renders it.
- L36 `overlay: ColorblindOverlay` — The full-screen correction layer. Built in setup(), above every other layer.
- L40 `_scene: BattleScene`
- L41 `_popup: SettingsPopup`
- L42 `_graphics_snapshot: Dictionary = {}`
- L43 `_accessibility_snapshot: Dictionary = {}`

Public API:
- L49-68 `setup(scene: BattleScene, popup: SettingsPopup, scratch_dir: String) -> void` — Wires the binding to its scene and popup, loads both records from `scratch_dir` (or their real `user://` paths) and connects the two pages' requests.
- L74-77 `open() -> void` — The options window just opened: remember both records so Cancel can put them back, and paint the two pages from what the engine is actually running.
- L81-86 `refresh() -> void` — Repaints both pages without emitting a change signal.
- L91-95 `apply_all() -> void` — Turns both records into engine calls. Called after every preview, so the board changes while the player is still looking at the options window.
- L99-101 `save() -> void` — Keeps both records and writes them to disk. Called by the window's Apply.
- L105-113 `restore() -> void` — Puts both records back to the state the window opened with. Called by Cancel.
- L117-121 `restore_defaults() -> void` — Puts both records back where they shipped. Called by Restore Defaults.

Private:
- L126-129 `_state`
- L135-139 `_feature_active`
- L142-145 `_path_in`
- L148-152 `_apply_graphics`
- L155-167 `_apply_window`
- L170-173 `_apply_vsync`
- L176-185 `_vsync_mode`
- L188-194 `_apply_msaa`
- L197-206 `_msaa_level`
- L209-214 `_apply_accessibility`
- L217-223 `_apply_log_contrast`
- L226-232 `_apply_ui_scale`
- L237-238 `_on_opened`
- L241-244 `_on_graphics_changed`
- L247-250 `_on_graphics_reset`
- L253-256 `_on_accessibility_changed`
- L259-262 `_on_accessibility_reset`
- L265-266 `_on_accepted`
- L269-270 `_on_cancelled`
- L273-274 `_on_restore_defaults`

Uses: AccessibilityProfile, AccessibilitySettings, BattleScene, ColorblindOverlay, FeatureFlags, GameState, GraphicsSettings, SettingsPopup
Used by: GDTest/BattleScenePlaytestTest.gd, GDTest/DisplayOptionBindingTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

