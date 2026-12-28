<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/DataLoader.gd` — `class_name DataLoader` extends `RefCounted`

`557` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L21 `ITEMS_PATH: String = "res://Data/json/items.json"`
- L22 `STATUSES_PATH: String = "res://Data/json/statuses.json"`
- L24 `DEFAULT_MAX_MOXIE: int = 20`
- L25 `DEFAULT_MAX_HP: int = 10`
- L28 `ACTION_MAP: Dictionary = {` — JSON enum strings -> runtime enums (mirrors the Enums sheet).
- L43 `TARGET_MODE_MAP: Dictionary = {`
- L53 `VALUE_SOURCE_MAP: Dictionary = {`
- L64 `MERGED_MODE_MAP: Dictionary = {`
- L69 `CONDITION_MAP: Dictionary = {`
- L73 `CARD_SELECT_MAP: Dictionary = {`
- L78 `CARD_MOD_MAP: Dictionary = {`

State:
- L85 `_db: GameDatabase = null`
- L86 `_errors: PackedStringArray = PackedStringArray()`

Public API:
- L90-105 `static db() -> GameDatabase` — Returns the cached database, loading the JSON files on first use.
- L111-133 `static load_database() -> GameDatabase` — Reads every JSON file and rebuilds a fresh GameDatabase. Problems are collected in get_errors() instead of aborting immediately so tooling can report them all a…
- L137-138 `static get_errors() -> PackedStringArray` — Problems collected by the most recent db() or load_database() call.
- L142-144 `static reload() -> void` — Drops the cached database so the next db() call re-reads the JSON files.
- L148-154 `static quit_code(code: int) -> void` — Quits the running game with the given exit code (no-op inside the editor).

Private:
- L158-173 `_read_json_object`
- L177-182 `_compute_balance_hash`
- L185-193 `_read_text`
- L196-198 `_get_int`
- L201-217 `_to_int`
- L220-238 `_get_bool`
- L241-248 `_get_string`
- L251-261 `_get_string_array`
- L264-269 `_get_array`
- L270-294 `_build_skills`
- L297-311 `_add_effects`
- L314-336 `_sorted_effects`
- L339-376 `_build_effect_block`
- L379-383 `_resolve_enum`
- L384-403 `_build_units`
- L406-414 `_resolve_skill`
- L417-450 `_build_waves`
- L453-465 `_clone_unit`
- L466-478 `_build_items`
- L481-492 `_build_flags`
- L495-512 `_build_config`
- L515-531 `_build_decklist`
- L534-540 `_build_dice_progression`
- L543-555 `_build_config_allies`

Uses: EffectBlock, FeatureFlags, GameDatabase, GameState, ItemDefinition, SkillData, StatusRegistry, UnitData
Used by: GDTest/AllyKitTest.gd, GDTest/BattleStagePlaytestTest.gd, GDTest/CameraChoreographyTest.gd, GDTest/DataLoaderTest.gd, GDTest/EffectBlockMessageTest.gd, GDTest/EnemySkillBalanceTest.gd, GDTest/ItemRulesTest.gd, GDTest/ItemSocketTest.gd, GDTest/KeywordGlossaryTest.gd, GDTest/KitProseFormatterTest.gd, GDTest/RunSaveCheckpointTest.gd, GDTest/RunSaveResumePlaytestTest.gd, GDTest/RunSaveSerializerTest.gd, GDTest/StatusRegistryTest.gd, GDTest/StoneTextTest.gd, GDTest/TelemetryFoundationTest.gd, GDTest/UnitHealthBarTest.gd, Managers/TelemetryManager.gd, Scenes/BattleScene/BattleScene.gd, Tools/BattleSimulator.gd, Tools/GameDataValidator.gd, Tools/PlaytestRunner.gd, Tools/SnapshotRunner.gd, Tools/validate_gameData.gd
Loads: res://Data/json, res://Data/json/skills.json, res://Data/json/allies.json, res://Data/json/enemies.json, res://Data/json/waves.json, res://Data/json/config.json, res://Data/json/features.json, res://Data/json/items.json, res://Data/json/statuses.json

