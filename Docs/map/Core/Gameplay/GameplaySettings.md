<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Gameplay/GameplaySettings.gd` — `class_name GameplaySettings` extends `RefCounted`

`97` lines · [back to the map](../../../CODEBASE_MAP.md)

> The player's gameplay preferences, starting with Fast Mode: the record behind one switch on the General page. Pure on purpose, like LanguageSettings and Accessi…

Sections: Constants · Public Variables · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L18 `SCHEMA_VERSION: int = 1`
- L19 `FILE_NAME: String = "gameplay_settings.json"`
- L20 `DEFAULT_PATH: String = "user://" + FILE_NAME`

State:
- L25 `storage_path: String = DEFAULT_PATH` — Where the record is saved. Injectable so tooling never overwrites a real answer.
- L28 `fast_mode: bool = false` — Fast Mode: combat animations and the waits between them play at BattleSpeedProfile.FAST_SCALE. Off is the shipped pacing.

Public API:
- L40-41 `restore_defaults() -> void` — Puts every preference back where it shipped.
- L45-46 `to_dict() -> Dictionary` — A plain snapshot for the Cancel rollback and for the JSON file.
- L51-52 `apply_dict(snapshot: Dictionary) -> void` — Restores a snapshot. Anything that is not a boolean reads as the shipped value, so a hand-edited file cannot leave the switch in a state the page cannot draw.
- L56-57 `set_fast_mode(enabled: bool) -> void` — The single writer's entry point: flip the switch.
- L61-62 `is_shipped_pace() -> bool` — True when the record asks for the shipped pacing rather than Fast Mode.
- L66-73 `load_from_path(path: String = "") -> void` — Loads the record from disk. A missing or corrupt file leaves the defaults in place.
- L77-86 `save_to_path(path: String = "") -> bool` — Saves the record. Returns false when the file cannot be written.

Private:
- L32-34 `_init`
- L91-95 `_read_bool`

Uses: —
Used by: Core/Gameplay/BattleSpeedProfile.gd, GDTest/GameplaySettingsTest.gd, GDTest/GeneralTabPlaytestTest.gd, Scenes/BattleScene/GeneralOptionBinding.gd, Scenes/HUD/GeneralTabView.gd, Scenes/HUD/SettingsPopup.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

