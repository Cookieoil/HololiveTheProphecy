<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/GeneralOptionBinding.gd` — `class_name GeneralOptionBinding` extends `RefCounted`

`220` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the General page of the options window: the LanguageSettings and GameplaySettings records behind its two groups, the locale it hands the engine, and the pa…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L29 `FLAG_NAME: String = "general_language_settings"` — Staged flag that bounds the page (Data/json/features.json). Off hides the General tab - unless the Gameplay group's own flag keeps it alive - and leaves the opt…
- L32 `LIVE_FLAG_NAME: String = "live_translations"` — Staged flag that bounds loading the translation catalogs (Data/json/features.json). Off means the `.po` files are never read, so every string stays the English…
- L35 `FAST_MODE_FLAG: String = "fast_mode"` — Staged flag that bounds the Gameplay group and the pacing it switches (Data/json/features.json). Off hides the row and forces the shipped speed.

State:
- L40 `settings: LanguageSettings` — The language record. The General page's language group renders it.
- L43 `gameplay: GameplaySettings` — The gameplay record. The General page's Gameplay group renders it, and BattleSpeedProfile mirrors it.
- L47 `_scene: BattleScene`
- L48 `_popup: SettingsPopup`
- L49 `_snapshot: Dictionary = {}`
- L50 `_gameplay_snapshot: Dictionary = {}`

Public API:
- L61-84 `setup(scene: BattleScene, popup: SettingsPopup, path_override: String) -> void` — Wires the binding to its scene and popup, loads both records from `path_override` (or the real `user://` paths) and connects the page's two requests plus the wi…
- L90-95 `refresh() -> void` — Shows or hides each half of the page for this run and repaints both without emitting a change signal. The tab itself stays while either half is live.
- L104-110 `refresh_staged_flags() -> void` — Applies the staged flags and republishes the pacing, without repainting either page. The flag set resolves inside GameManager.setup_game(), after this window wa…
- L121-124 `apply_locale() -> void` — Points the engine at the stored locale. Called after every preview and after a rollback, so the words on screen and the locale the engine would translate with a…
- L130-131 `apply_speed() -> void` — Publishes the pacing every animator reads. Called after every switch and after a rollback, and once more when the experiment's flag set resolves, so a run that…

Private:
- L137-141 `_translation_active`
- L147-151 `_feature_active`
- L154-158 `_fast_mode_active`
- L161-166 `_state`
- L170-173 `_on_language_changed`
- L176-181 `_on_fast_mode_changed`
- L184-187 `_on_opened`
- L190-194 `_on_accepted`
- L197-206 `_on_cancelled`
- L209-214 `_on_restore_defaults`
- L217-218 `_on_wave_started`

Uses: BattleScene, BattleSpeedProfile, FeatureFlags, GameState, GameplaySettings, LanguageSettings, SettingsPopup, TranslationLoader
Used by: GDTest/GeneralTabPlaytestTest.gd, Scenes/BattleScene/BattleScene.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

