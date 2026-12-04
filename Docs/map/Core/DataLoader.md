<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/DataLoader.gd` — `class_name DataLoader` extends `RefCounted`

`554` lines · [back to the map](../../CODEBASE_MAP.md)

> Runtime loader for the game data JSON files in res://Data/json/. Those JSON files are the single source of truth; the workbook (res://Data/xlsx/game_data.xlsx)…

Sections: Constants · Private Variables · Public Methods · Private Methods

Constants:
- L14 `JSON_DIR: String = "res://Data/json"`
- L15 `SKILLS_PATH: String = "res://Data/json/skills.json"`
- L16 `ALLIES_PATH: String = "res://Data/json/allies.json"`
- L17 `ENEMIES_PATH: String = "res://Data/json/enemies.json"`
- L18 `WAVES_PATH: String = "res://Data/json/waves.json"`
- L19 `CONFIG_PATH: String = "res://Data/json/config.json"`
- L20 `FLAGS_PATH: String = "res://Data/json/features.json"`
- L22 `DEFAULT_MAX_MOXIE: int = 20`
- L23 `DEFAULT_MAX_HP: int = 10`
- L26 `ACTION_MAP: Dictionary = {` — JSON enum strings -> runtime enums (mirrors the Enums sheet).
- L41 `TARGET_MODE_MAP: Dictionary = {`
- L51 `VALUE_SOURCE_MAP: Dictionary = {`
- L62 `MERGED_MODE_MAP: Dictionary = {`
- L67 `CONDITION_MAP: Dictionary = {`
- L71 `CARD_SELECT_MAP: Dictionary = {`
- L76 `CARD_MOD_MAP: Dictionary = {`

State:
- L83 `_db: GameDatabase = null`
- L84 `_errors: PackedStringArray = PackedStringArray()`

Public API:
- L88-103 `static db() -> GameDatabase` — Returns the cached database, loading the JSON files on first use.
- L109-128 `static load_database() -> GameDatabase` — Reads every JSON file and rebuilds a fresh GameDatabase. Problems are collected in get_errors() instead of aborting immediately so tooling can report them all a…
- L132-133 `static get_errors() -> PackedStringArray` — Problems collected by the most recent db() or load_database() call.
- L137-139 `static reload() -> void` — Drops the cached database so the next db() call re-reads the JSON files.
- L143-149 `static quit_code(code: int) -> void` — Quits the running game with the given exit code (no-op inside the editor).

Private:
- L154-169 `_read_json_object`
- L175-180 `_compute_balance_hash`
- L185-193 `_read_text`
- L198-200 `_get_int`
- L203-219 `_to_int`
- L222-240 `_get_bool`
- L243-250 `_get_string`
- L253-263 `_get_string_array`
- L266-271 `_get_array`
- L272-295 `_build_skills`
- L298-312 `_add_effects`
- L317-339 `_sorted_effects`
- L342-379 `_build_effect_block`
- L384-388 `_resolve_enum`
- L389-407 `_build_units`
- L410-418 `_resolve_skill`
- L421-454 `_build_waves`
- L458-469 `_clone_unit`
- L473-484 `_build_flags`
- L490-507 `_build_config`
- L510-526 `_build_decklist`
- L529-535 `_build_dice_progression`
- L540-552 `_build_config_allies`

Uses: EffectBlock, FeatureFlags, GameDatabase, GameState, SkillData, UnitData
Used by: GDTest/AllyKitTest.gd, GDTest/DataLoaderTest.gd, GDTest/EffectBlockMessageTest.gd, GDTest/EnemySkillBalanceTest.gd, GDTest/KeywordGlossaryTest.gd, GDTest/TelemetryFoundationTest.gd, Managers/TelemetryManager.gd, Scenes/BattleScene/BattleScene.gd, Tools/BattleSimulator.gd, Tools/GameDataValidator.gd, Tools/validate_gameData.gd
Loads: res://Data/json, res://Data/json/skills.json, res://Data/json/allies.json, res://Data/json/enemies.json, res://Data/json/waves.json, res://Data/json/config.json, res://Data/json/features.json, res://Tools/export_xlsx_to_json.gd

