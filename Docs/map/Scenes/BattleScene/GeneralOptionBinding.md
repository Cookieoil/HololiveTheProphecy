<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/GeneralOptionBinding.gd` — `class_name GeneralOptionBinding` extends `RefCounted`

`129` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the General page of the options window: the LanguageSettings record, the locale it hands the engine, and the page's one request. Split out of Scenes/Battle…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L21 `FLAG_NAME: String = "general_language_settings"` — Staged flag that bounds the page (Data/json/features.json). Off hides the General tab and leaves the options window exactly as it shipped, so rollback is one JS…

State:
- L26 `settings: LanguageSettings` — The language record. The General page renders it.
- L30 `font_theme: Theme` — The theme whose font chain follows the chosen language. The project theme, so the words on screen and the locale the engine would translate with never disagree;…
- L34 `_scene: BattleScene`
- L35 `_popup: SettingsPopup`
- L36 `_snapshot: Dictionary = {}`

Public API:
- L43-56 `setup(scene: BattleScene, popup: SettingsPopup, path_override: String) -> void` — Wires the binding to its scene and popup, loads the record from `path_override` (or the real `user://` path) and connects the page's request plus the window's t…
- L61-65 `refresh() -> void` — Shows or hides the page for this run and repaints it without emitting a change signal.
- L75-77 `apply_locale() -> void` — Points the engine at the stored locale. Called after every preview and after a rollback, so the words on screen and the locale the engine would translate with a…

Private:
- L84-88 `_feature_active`
- L91-96 `_state`
- L100-103 `_on_language_changed`
- L106-108 `_on_opened`
- L111-113 `_on_accepted`
- L116-121 `_on_cancelled`
- L124-127 `_on_restore_defaults`

Uses: BattleScene, FeatureFlags, FontFallbackPlan, GameState, LanguageSettings, SettingsPopup
Used by: GDTest/GeneralTabPlaytestTest.gd, Scenes/BattleScene/BattleScene.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

