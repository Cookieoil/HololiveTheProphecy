<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/GeneralOptionBinding.gd` — `class_name GeneralOptionBinding` extends `RefCounted`

`138` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the General page of the options window: the LanguageSettings record, the locale it hands the engine, and the page's one request. Split out of Scenes/Battle…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L21 `FLAG_NAME: String = "general_language_settings"` — Staged flag that bounds the page (Data/json/features.json). Off hides the General tab and leaves the options window exactly as it shipped, so rollback is one JS…
- L24 `LIVE_FLAG_NAME: String = "live_translations"` — Staged flag that bounds loading the translation catalogs (Data/json/features.json). Off means the `.po` files are never read, so every string stays the English…

State:
- L29 `settings: LanguageSettings` — The language record. The General page renders it.
- L33 `_scene: BattleScene`
- L34 `_popup: SettingsPopup`
- L35 `_snapshot: Dictionary = {}`

Public API:
- L42-54 `setup(scene: BattleScene, popup: SettingsPopup, path_override: String) -> void` — Wires the binding to its scene and popup, loads the record from `path_override` (or the real `user://` path) and connects the page's request plus the window's t…
- L59-63 `refresh() -> void` — Shows or hides the page for this run and repaints it without emitting a change signal.
- L74-77 `apply_locale() -> void` — Points the engine at the stored locale. Called after every preview and after a rollback, so the words on screen and the locale the engine would translate with a…

Private:
- L83-87 `_translation_active`
- L93-97 `_feature_active`
- L100-105 `_state`
- L109-112 `_on_language_changed`
- L115-117 `_on_opened`
- L120-122 `_on_accepted`
- L125-130 `_on_cancelled`
- L133-136 `_on_restore_defaults`

Uses: BattleScene, FeatureFlags, GameState, LanguageSettings, SettingsPopup, TranslationLoader
Used by: GDTest/GeneralTabPlaytestTest.gd, Scenes/BattleScene/BattleScene.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

