<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/validate_gameData.gd` — `class_name GameDataValidatorRunner` extends `Node`

`363` lines · [back to the map](../../CODEBASE_MAP.md)

> Headless, offline validator for the whole game-data pipeline. res://Data/json/ is the single source of truth the game reads at runtime, while res://Data/xlsx/ga…

Sections: Constants · Private Variables · Lifecycle Methods · Private Methods

Constants:
- L23 `JSON_DIR: String = "res://Data/json"`
- L24 `SKILLS_PATH: String = JSON_DIR + "/skills.json"`
- L25 `ALLIES_PATH: String = JSON_DIR + "/allies.json"`
- L26 `ENEMIES_PATH: String = JSON_DIR + "/enemies.json"`
- L27 `WAVES_PATH: String = JSON_DIR + "/waves.json"`
- L28 `CONFIG_PATH: String = JSON_DIR + "/config.json"`
- L29 `ITEMS_PATH: String = JSON_DIR + "/items.json"`
- L31 `WORKBOOK_PATH: String = "res://Data/xlsx/game_data.xlsx"`
- L32 `DATA_BUILDER_PATH: String = "res://Tools/dataBuilder.gd"`
- L37 `DIAGNOSTIC_PATHS: Dictionary = {` — Diagnostic needle -> the res:// path it belongs to, in the order a message is matched, so Tools/ValidationReporter.gd can attribute a message to a repo file (an…
- L47 `ARG_JSON_ONLY: String = "--json-only"`
- L48 `ARG_STRICT: String = "--strict"`
- L49 `ARG_SUMMARY: String = "--summary"`
- L50 `ARG_HELP: String = "--help"`
- L53 `ENV_GITHUB_ACTIONS: String = "GITHUB_ACTIONS"` — GitHub Actions environment variables used for CI reporting.
- L54 `ENV_STEP_SUMMARY: String = "GITHUB_STEP_SUMMARY"`

State:
- L59 `_errors: PackedStringArray = PackedStringArray()`
- L60 `_warnings: PackedStringArray = PackedStringArray()`
- L61 `_skip_workbook: bool = false`
- L62 `_strict: bool = false`
- L64 `_rules: GameDataValidator = GameDataValidator.new()`
- L66 `_raw_text: Dictionary = {}`
- L68 `_summary_path: String = ""`
- L69 `_help_requested: bool = false`

Private:
- L73-87 `_ready`
- L89-105 `_parse_arguments`
- L109-134 `_report`
- L136-137 `_fail`
- L139-141 `_warn`
- L144-147 `_all_errors`
- L149-152 `_all_warnings`
- L154-185 `_validate_workbook`
- L187-189 `_bundle_count`
- L191-201 `_validate_runtime_json`
- L204-205 `_validate_bundle`
- L207-228 `_read_json_object`
- L230-253 `_check_loader_integration`
- L255-267 `_print_usage`
- L269-282 `_write_step_summary`
- L285-313 `_validate_loader_consistency`
- L315-342 `_validate_loaded_units`
- L344-361 `_database_fingerprint`

Uses: DataBuilder, DataLoader, GameDataValidator, GameDatabase, SkillData, UnitData, ValidationReporter, XlsxReader
Used by: GDTest/GameDataValidatorTest.gd
Loads: res://Data/json, res://Data/xlsx/game_data.xlsx, res://Tools/dataBuilder.gd, res://Tools/validator.tscn

