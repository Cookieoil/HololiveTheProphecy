<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/GeneralOptionBinding.gd` — `class_name GeneralOptionBinding` extends `RefCounted`

`225` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the General page of the options window: the LanguageSettings and GameplaySettings records behind its two groups, the locale it hands the engine, and the pa…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L29 `FLAG_NAME: String = "general_language_settings"` — Staged flag that bounds the page (Data/json/features.json). Off hides the General tab - unless the Gameplay group's own flag keeps it alive - and leaves the opt…
- L32 `LIVE_FLAG_NAME: String = "live_translations"` — Staged flag that bounds loading the translation catalogs (Data/json/features.json). Off means the `.po` files are never read, so every string stays the English…
- L35 `SPEED_FLAG: String = "battle_speed"` — Staged flag that bounds the Gameplay group and the pace it sets (Data/json/features.json). Off hides the row and forces the shipped speed.

State:
- L40 `settings: LanguageSettings` — The language record. The General page's language group renders it.
- L43 `gameplay: GameplaySettings` — The gameplay record. The General page's Gameplay group renders it, and BattleSpeedProfile mirrors it.
- L47 `_scene: BattleScene`
- L48 `_popup: SettingsPopup`
- L49 `_snapshot: Dictionary = {}`
- L50 `_gameplay_snapshot: Dictionary = {}`

Public API:
- L61-83 `setup(scene: BattleScene, popup: SettingsPopup, path_override: String) -> void` — Wires the binding to its scene and popup, loads both records from `path_override` (or the real `user://` paths) and connects the page's two requests plus the wi…
- L89-94 `refresh() -> void` — Shows or hides each half of the page for this run and repaints both without emitting a change signal. The tab itself stays while either half is live.
- L103-109 `refresh_staged_flags() -> void` — Applies the staged flags and republishes the pacing, without repainting either page. The flag set resolves inside GameManager.setup_game(), after this window wa…
- L120-123 `apply_locale() -> void` — Points the engine at the stored locale. Called after every preview and after a rollback, so the words on screen and the locale the engine would translate with a…
- L129-130 `apply_speed() -> void` — Publishes the pace every animator reads. Called after every stop and after a rollback, and once more when the experiment's flag set resolves, so a run outside t…

Private:
- L134-137 `_active_speed`
- L140-144 `_translation_active`
- L147-151 `_feature_active`
- L154-158 `_speed_active`
- L161-166 `_state`
- L170-173 `_on_language_changed`
- L176-181 `_on_battle_speed_changed`
- L184-187 `_on_opened`
- L190-194 `_on_accepted`
- L197-206 `_on_cancelled`
- L209-214 `_on_restore_defaults`
- L217-218 `_on_wave_started`
- L221-223 `_on_scene_exited`

Uses: BattleScene, BattleSpeedProfile, FeatureFlags, GameState, GameplaySettings, LanguageSettings, SettingsPopup, TranslationLoader
Used by: GDTest/GeneralTabPlaytestTest.gd, Scenes/BattleScene/BattleScene.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

