<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/DisplayOptionBinding.gd` — `class_name DisplayOptionBinding` extends `RefCounted`

`347` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the display and accessibility halves of the options window: the GraphicsSettings and AccessibilitySettings records, the colour-blind overlay and the engine…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L25 `GRAPHICS_FILE_NAME: String = "graphics_settings.json"`
- L26 `ACCESSIBILITY_FILE_NAME: String = "accessibility_settings.json"`
- L30 `HIGH_CONTRAST_COLOR: Color = Color(1.0, 0.98, 0.86)` — The brighter battle-log colour the high-contrast option asks for. The default is removed rather than restored, so the log keeps whatever the theme says unless t…
- L31 `HEADLESS_DRIVER: String = "headless"`
- L34 `FLAG_NAME: String = "display_accessibility_settings"` — Staged flag that bounds both pages (Data/json/features.json). Off hides the two pages and stops the stored records from being applied, so rollback is one JSON e…

State:
- L39 `settings: GraphicsSettings` — The display record. The Graphics page renders it.
- L41 `accessibility: AccessibilitySettings` — The accessibility record. The Accessibility page renders it.
- L43 `overlay: ColorblindOverlay` — The full-screen correction layer. Built in setup(), above every other layer.
- L46 `revert_dialog: DisplayRevertDialog` — The confirmation a display-mode change waits behind. Built in setup(), on the options layer so it always covers the window it is asking about.
- L49 `revert_duration: float = DisplayRevertDialog.DEFAULT_DURATION` — How long the confirmation waits for an answer. A real run gets the shipped fifteen seconds; tooling and a test shorten it rather than sit through it.
- L53 `_scene: BattleScene`
- L54 `_popup: SettingsPopup`
- L55 `_graphics_snapshot: Dictionary = {}`
- L56 `_accessibility_snapshot: Dictionary = {}`
- L60 `_pending_revert: Dictionary = {}`

Public API:
- L66-84 `setup(scene: BattleScene, popup: SettingsPopup, scratch_dir: String) -> void` — Wires the binding to its scene and popup, loads both records from `scratch_dir` (or their real `user://` paths) and connects the two pages' requests.
- L90-94 `open() -> void` — The options window just opened: remember both records so Cancel can put them back, and paint the two pages from what the engine is actually running.
- L98-103 `refresh() -> void` — Repaints both pages without emitting a change signal.
- L108-112 `apply_all() -> void` — Turns both records into engine calls. Called after every preview, so the board changes while the player is still looking at the options window.
- L116-119 `save() -> void` — Keeps both records and writes them to disk. Called by the window's Apply.
- L123-132 `restore() -> void` — Puts both records back to the state the window opened with. Called by Cancel.
- L139-144 `restore_defaults() -> void` — Puts both records back where they shipped. Called by Restore Defaults. Deliberately unconfirmed: the default display mode is windowed 1280x720 on the first moni…

Private:
- L149-152 `_state`
- L158-162 `_feature_active`
- L165-168 `_path_in`
- L171-181 `_build_revert_dialog`
- L186-190 `_open_revert`
- L196-199 `_drop_pending`
- L204-207 `_restore_keyboard`
- L210-214 `_apply_graphics`
- L217-229 `_apply_window`
- L232-235 `_apply_vsync`
- L238-247 `_vsync_mode`
- L250-256 `_apply_msaa`
- L259-268 `_msaa_level`
- L271-276 `_apply_accessibility`
- L279-285 `_apply_log_contrast`
- L288-296 `_apply_ui_scale`
- L301-302 `_on_opened`
- L305-311 `_on_graphics_changed`
- L314-317 `_on_accessibility_changed`
- L320-321 `_on_accepted`
- L324-325 `_on_cancelled`
- L328-329 `_on_restore_defaults`
- L332-334 `_on_revert_kept`
- L337-345 `_on_revert_reverted`

Uses: AccessibilityProfile, AccessibilitySettings, BattleScene, ColorblindOverlay, DisplayRevertDialog, FeatureFlags, GameState, GraphicsSettings, SettingsPopup
Used by: GDTest/BattleScenePlaytestTest.gd, GDTest/DisplayOptionBindingTest.gd, GDTest/DisplayRevertPlaytestTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

