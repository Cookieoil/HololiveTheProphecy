<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/validate_gameData.gd` — `class_name GameDataValidatorRunner` extends `Node`

`382` lines · [back to the map](../../CODEBASE_MAP.md)

> Headless, offline validator for the whole game-data pipeline. res://Data/json/ is the single source of truth the game reads at runtime, while res://Data/xlsx/ga…

Sections: Constants · Private Variables · Lifecycle Methods · Private Methods

Constants:
- L23 `JSON_DIR: String = "res://Data/json"`
- L24 `SKILLS_PATH: String = JSON_DIR + "/skills.json"`
- L25 `ALLIES_PATH: String = JSON_DIR + "/allies.json"`
- L26 `ENEMIES_PATH: String = JSON_DIR + "/enemies.json"`
- L27 `WAVES_PATH: String = JSON_DIR + "/waves.json"`
- L28 `CONFIG_PATH: String = JSON_DIR + "/config.json"`
- L30 `WORKBOOK_PATH: String = "res://Data/xlsx/game_data.xlsx"`
- L31 `DATA_BUILDER_PATH: String = "res://Tools/dataBuilder.gd"`
- L36 `DIAGNOSTIC_PATHS: Dictionary = {` — Diagnostic needle -> the res:// path it belongs to, in the order a message is matched, so Tools/ValidationReporter.gd can attribute a message to a repo file (an…
- L45 `ARG_JSON_ONLY: String = "--json-only"`
- L46 `ARG_STRICT: String = "--strict"`
- L47 `ARG_SUMMARY: String = "--summary"`
- L48 `ARG_HELP: String = "--help"`
- L51 `ENV_GITHUB_ACTIONS: String = "GITHUB_ACTIONS"` — GitHub Actions environment variables used for CI reporting.
- L52 `ENV_STEP_SUMMARY: String = "GITHUB_STEP_SUMMARY"`

State:
- L57 `_errors: PackedStringArray = PackedStringArray()`
- L58 `_warnings: PackedStringArray = PackedStringArray()`
- L59 `_skip_workbook: bool = false`
- L60 `_strict: bool = false`
- L64 `_rules: GameDataValidator = GameDataValidator.new()`
- L67 `_raw_text: Dictionary = {}`
- L69 `_summary_path: String = ""`
- L70 `_help_requested: bool = false`

Private:
- L74-88 `_ready`
- L92-108 `_parse_arguments`
- L112-139 `_report`
- L141-142 `_fail`
- L145-147 `_warn`
- L151-154 `_all_errors`
- L156-159 `_all_warnings`
- L164-195 `_validate_workbook`
- L197-199 `_bundle_count`
- L201-212 `_validate_runtime_json`
- L217-218 `_validate_bundle`
- L221-242 `_read_json_object`
- L246-269 `_check_loader_integration`
- L271-283 `_print_usage`
- L285-298 `_write_step_summary`
- L302-330 `_validate_loader_consistency`
- L332-361 `_validate_loaded_units`
- L363-380 `_database_fingerprint`

Uses: DataBuilder, DataLoader, GameDataValidator, GameDatabase, SkillData, UnitData, ValidationReporter, XlsxReader
Used by: GDTest/GameDataValidatorTest.gd
Loads: res://Data/json, res://Data/xlsx/game_data.xlsx, res://Tools/dataBuilder.gd, res://Tools/validator.tscn

