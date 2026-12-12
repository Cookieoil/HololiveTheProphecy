<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/DataLoader.gd` — `class_name DataLoader` extends `RefCounted`

`573` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L23 `DEFAULT_MAX_MOXIE: int = 20`
- L24 `DEFAULT_MAX_HP: int = 10`
- L27 `ACTION_MAP: Dictionary = {` — JSON enum strings -> runtime enums (mirrors the Enums sheet).
- L42 `TARGET_MODE_MAP: Dictionary = {`
- L52 `VALUE_SOURCE_MAP: Dictionary = {`
- L63 `MERGED_MODE_MAP: Dictionary = {`
- L68 `CONDITION_MAP: Dictionary = {`
- L72 `CARD_SELECT_MAP: Dictionary = {`
- L77 `CARD_MOD_MAP: Dictionary = {`

State:
- L84 `_db: GameDatabase = null`
- L85 `_errors: PackedStringArray = PackedStringArray()`

Public API:
- L89-104 `static db() -> GameDatabase` — Returns the cached database, loading the JSON files on first use.
- L110-130 `static load_database() -> GameDatabase` — Reads every JSON file and rebuilds a fresh GameDatabase. Problems are collected in get_errors() instead of aborting immediately so tooling can report them all a…
- L134-135 `static get_errors() -> PackedStringArray` — Problems collected by the most recent db() or load_database() call.
- L139-141 `static reload() -> void` — Drops the cached database so the next db() call re-reads the JSON files.
- L145-151 `static quit_code(code: int) -> void` — Quits the running game with the given exit code (no-op inside the editor).

Private:
- L156-171 `_read_json_object`
- L177-182 `_compute_balance_hash`
- L187-195 `_read_text`
- L200-202 `_get_int`
- L205-221 `_to_int`
- L224-242 `_get_bool`
- L245-252 `_get_string`
- L255-265 `_get_string_array`
- L268-273 `_get_array`
- L274-298 `_build_skills`
- L301-315 `_add_effects`
- L320-342 `_sorted_effects`
- L345-382 `_build_effect_block`
- L387-391 `_resolve_enum`
- L392-410 `_build_units`
- L413-421 `_resolve_skill`
- L424-457 `_build_waves`
- L461-472 `_clone_unit`
- L473-485 `_build_items`
- L491-502 `_build_flags`
- L508-526 `_build_config`
- L529-545 `_build_decklist`
- L548-554 `_build_dice_progression`
- L559-571 `_build_config_allies`

Uses: EffectBlock, FeatureFlags, GameDatabase, GameState, ItemDefinition, SkillData, UnitData
Used by: GDTest/AllyKitTest.gd, GDTest/BattleStagePlaytestTest.gd, GDTest/CameraChoreographyTest.gd, GDTest/DataLoaderTest.gd, GDTest/EffectBlockMessageTest.gd, GDTest/EnemySkillBalanceTest.gd, GDTest/ItemRulesTest.gd, GDTest/ItemSocketTest.gd, GDTest/KeywordGlossaryTest.gd, GDTest/RunSaveCheckpointTest.gd, GDTest/RunSaveResumePlaytestTest.gd, GDTest/RunSaveSerializerTest.gd, GDTest/StoneTextTest.gd, GDTest/TelemetryFoundationTest.gd, Managers/TelemetryManager.gd, Managers/TelemetryUploader.gd, Scenes/BattleScene/BattleScene.gd, Tools/BattleSimulator.gd, Tools/GameDataValidator.gd, Tools/validate_gameData.gd
Loads: res://Data/json, res://Data/json/skills.json, res://Data/json/allies.json, res://Data/json/enemies.json, res://Data/json/waves.json, res://Data/json/config.json, res://Data/json/features.json, res://Data/json/items.json, res://Tools/export_xlsx_to_json.gd

