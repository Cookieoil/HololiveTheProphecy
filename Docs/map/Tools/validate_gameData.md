<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/validate_gameData.gd` — `class_name GameDataValidatorRunner` extends `Node`

`366` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L30 `STATUSES_PATH: String = JSON_DIR + "/statuses.json"`
- L32 `WORKBOOK_PATH: String = "res://Data/xlsx/game_data.xlsx"`
- L33 `DATA_BUILDER_PATH: String = "res://Tools/dataBuilder.gd"`
- L38 `DIAGNOSTIC_PATHS: Dictionary = {` — Diagnostic needle -> the res:// path it belongs to, in the order a message is matched, so Tools/ValidationReporter.gd can attribute a message to a repo file (an…
- L49 `ARG_JSON_ONLY: String = "--json-only"`
- L50 `ARG_STRICT: String = "--strict"`
- L51 `ARG_SUMMARY: String = "--summary"`
- L52 `ARG_HELP: String = "--help"`
- L55 `ENV_GITHUB_ACTIONS: String = "GITHUB_ACTIONS"` — GitHub Actions environment variables used for CI reporting.
- L56 `ENV_STEP_SUMMARY: String = "GITHUB_STEP_SUMMARY"`

State:
- L61 `_errors: PackedStringArray = PackedStringArray()`
- L62 `_warnings: PackedStringArray = PackedStringArray()`
- L63 `_skip_workbook: bool = false`
- L64 `_strict: bool = false`
- L66 `_rules: GameDataValidator = GameDataValidator.new()`
- L68 `_raw_text: Dictionary = {}`
- L70 `_summary_path: String = ""`
- L71 `_help_requested: bool = false`

Private:
- L75-89 `_ready`
- L91-107 `_parse_arguments`
- L111-136 `_report`
- L138-139 `_fail`
- L141-143 `_warn`
- L146-149 `_all_errors`
- L151-154 `_all_warnings`
- L156-187 `_validate_workbook`
- L189-191 `_bundle_count`
- L193-204 `_validate_runtime_json`
- L207-208 `_validate_bundle`
- L210-231 `_read_json_object`
- L233-256 `_check_loader_integration`
- L258-270 `_print_usage`
- L272-285 `_write_step_summary`
- L288-316 `_validate_loader_consistency`
- L318-345 `_validate_loaded_units`
- L347-364 `_database_fingerprint`

Uses: DataBuilder, DataLoader, GameDataValidator, GameDatabase, SkillData, UnitData, ValidationReporter, XlsxReader
Used by: GDTest/GameDataValidatorTest.gd
Loads: res://Data/json, res://Data/xlsx/game_data.xlsx, res://Tools/dataBuilder.gd, res://Tools/validator.tscn

