<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Gameplay/GameplaySettings.gd` — `class_name GameplaySettings` extends `RefCounted`

`160` lines · [back to the map](../../../CODEBASE_MAP.md)

> The player's gameplay preferences, starting with Battle Speed: the record behind the speed gauge on the General page. Pure on purpose, like LanguageSettings and…

Sections: Constants · Public Variables · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L24 `SCHEMA_VERSION: int = 2`
- L25 `FILE_NAME: String = "gameplay_settings.json"`
- L26 `DEFAULT_PATH: String = "user://" + FILE_NAME`
- L29 `SPEEDS: Array[float] = [1.0, 1.25, 1.5, 1.75, 2.0]` — The speeds a player can pick, slowest first. All exact binary fractions, so a stored value and a shipped stop compare equal without an epsilon and no stop drift…
- L31 `DEFAULT_SPEED: float = 1.0` — The shipped pace: every animation and hold at the length it was authored.
- L34 `TIMES_SIGN: String = "×"` — The multiplication sign the gauge's labels end on. U+00D7 rather than the letter `x`, because it is the glyph every other surface on this screen would use for a…

State:
- L39 `storage_path: String = DEFAULT_PATH` — Where the record is saved. Injectable so tooling never overwrites a real answer.
- L42 `battle_speed: float = DEFAULT_SPEED` — Battle Speed: combat animations and the waits between them divide by this. Always one of SPEEDS; DEFAULT_SPEED is the shipped pacing.

Public API:
- L54-55 `restore_defaults() -> void` — Puts every preference back where it shipped.
- L59-60 `to_dict() -> Dictionary` — A plain snapshot for the Cancel rollback and for the JSON file.
- L65-66 `apply_dict(snapshot: Dictionary) -> void` — Restores a snapshot. Only a shipped stop survives, so a hand-edited file cannot leave the gauge with no stop lit and the battle at a pace nobody chose.
- L71-72 `set_battle_speed(speed: float) -> void` — The single writer's entry point: take a stop off the gauge. A value between two stops snaps to the nearer one rather than being refused, because the gauge can o…
- L76-77 `speed_index() -> int` — Which stop the gauge should light.
- L81-82 `is_shipped_pace() -> bool` — True when the record asks for the shipped pacing.
- L86-94 `static snap(speed: float) -> float` — The stop nearest `speed`, or the shipped one when the number is off the scale entirely.
- L98-102 `static index_of(speed: float) -> int` — The index of a stop in SPEEDS, or -1 when the number is not one of them.
- L106-109 `static speed_at(index: int) -> float` — The stop at an index, and the shipped one for an index off either end.
- L116-121 `static label_for(speed: float) -> String` — What the gauge writes on a stop: `1×`, `1.25×`, `1.5×`, `1.75×`, `2×`. Derived from the number rather than kept in a parallel list of strings, because two lists…
- L125-130 `load_from_path(path: String = "") -> void` — Loads the record from disk. A missing or corrupt file leaves the defaults in place.
- L134-136 `save_to_path(path: String = "") -> bool` — Saves the record. Returns false when the file cannot be written.

Private:
- L46-48 `_init`
- L141-148 `_read_speed`
- L152-158 `_legacy_speed`

Uses: SettingsStorage
Used by: Core/Gameplay/BattleSpeedProfile.gd, GDTest/GameplaySettingsTest.gd, GDTest/GeneralTabPlaytestTest.gd, Scenes/BattleScene/GeneralOptionBinding.gd, Scenes/HUD/GeneralTabView.gd, Scenes/HUD/SettingsPopup.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd
Loads: —

