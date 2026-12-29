<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleScene/GeneralOptionBinding.gd` — `class_name GeneralOptionBinding` extends `RefCounted`

`286` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the General page of the options window: the LanguageSettings and GameplaySettings records behind its two groups, the locale it hands the engine, and the pa…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L29 `FLAG_NAME: String = "general_language_settings"` — Staged flag that bounds the page (Data/json/features.json). Off hides the General tab - unless the Gameplay group's own flag keeps it alive - and leaves the opt…
- L32 `LIVE_FLAG_NAME: String = "live_translations"` — Staged flag that bounds loading the translation catalogs (Data/json/features.json). Off means the `.po` files are never read, so every string stays the English…
- L35 `SPEED_FLAG: String = "battle_speed"` — Staged flag that bounds the Gameplay group and the pace it sets (Data/json/features.json). Off hides the row and forces the shipped speed.
- L38 `TOOLTIP_FLAG: String = "tooltip_comfort"` — Staged flag that bounds the Tooltips group and the comfort it applies (Data/json/features.json). Off hides the rows and restores the instant slab.

State:
- L43 `settings: LanguageSettings` — The language record. The General page's language group renders it.
- L46 `gameplay: GameplaySettings` — The gameplay record. The General page's Gameplay group renders it, and BattleSpeedProfile mirrors it.
- L49 `tooltip: TooltipSettings` — The tooltip comfort record. The General page's Tooltips group renders it, and TooltipProfile mirrors it.
- L53 `_scene: BattleScene`
- L54 `_popup: SettingsPopup`
- L55 `_snapshot: Dictionary = {}`
- L56 `_gameplay_snapshot: Dictionary = {}`
- L57 `_tooltip_snapshot: Dictionary = {}`

Public API:
- L68-98 `setup(scene: BattleScene, popup: SettingsPopup, path_override: String) -> void` — Wires the binding to its scene and popup, loads both records from `path_override` (or the real `user://` paths) and connects the page's two requests plus the wi…
- L104-110 `refresh() -> void` — Shows or hides each half of the page for this run and repaints both without emitting a change signal. The tab itself stays while either half is live.
- L119-127 `refresh_staged_flags() -> void` — Applies the staged flags and republishes the pacing, without repainting either page. The flag set resolves inside GameManager.setup_game(), after this window wa…
- L138-141 `apply_locale() -> void` — Points the engine at the stored locale. Called after every preview and after a rollback, so the words on screen and the locale the engine would translate with a…
- L147-148 `apply_speed() -> void` — Publishes the pace every animator reads. Called after every stop and after a rollback, and once more when the experiment's flag set resolves, so a run outside t…
- L154-159 `apply_tooltip() -> void` — Publishes the tooltip comfort the overlay reads. Called after every stop and after a rollback, and once more when the experiment's flag set resolves: a run outs…

Private:
- L163-166 `_active_speed`
- L169-173 `_translation_active`
- L176-180 `_feature_active`
- L183-187 `_speed_active`
- L190-194 `_tooltip_active`
- L197-202 `_state`
- L206-209 `_on_language_changed`
- L212-217 `_on_battle_speed_changed`
- L220-225 `_on_tooltip_delay_changed`
- L228-233 `_on_minimal_tooltips_toggled`
- L236-240 `_on_opened`
- L243-249 `_on_accepted`
- L252-265 `_on_cancelled`
- L268-275 `_on_restore_defaults`
- L278-279 `_on_wave_started`
- L282-284 `_on_scene_exited`

Uses: BattleScene, BattleSpeedProfile, FeatureFlags, GameState, GameplaySettings, LanguageSettings, SettingsPopup, TooltipProfile, TooltipSettings, TranslationLoader
Used by: GDTest/GeneralTabPlaytestTest.gd, Scenes/BattleScene/BattleScene.gd
Loads: —

