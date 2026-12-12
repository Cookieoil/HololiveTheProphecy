<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/dataBuilder.gd` — `class_name DataBuilder` extends `RefCounted`

`831` lines · [back to the map](../../CODEBASE_MAP.md)

> Converts the bulk-entry workbook (res://Data/xlsx/game_data.xlsx) into the JSON files stored in res://Data/json/. Those JSON files are the single source of trut…

Sections: Constants · Public Variables · Public Methods · Private Methods

Constants:
- L22 `DEFAULT_XLSX_PATH: String = "res://Data/xlsx/game_data.xlsx"`
- L23 `DEFAULT_JSON_DIR: String = "res://Data/json"`
- L24 `JSON_INDENT: String = "\t"`
- L25 `HEADER_SCAN_ROWS: int = 10`
- L26 `DEFAULT_MAX_MOXIE: int = 20`
- L28 `SKILLS_FILE: String = "skills.json"`
- L29 `ALLIES_FILE: String = "allies.json"`
- L30 `ENEMIES_FILE: String = "enemies.json"`
- L31 `WAVES_FILE: String = "waves.json"`
- L32 `CONFIG_FILE: String = "config.json"`
- L34 `REQUIRED_SHEETS: PackedStringArray = [`
- L37 `VALID_TRIGGERS: PackedStringArray = ["base", "merged"]`
- L38 `UNIT_SKILL_SLOTS: PackedStringArray = ["skill_1", "skill_2", "ultimate"]`
- L41 `JSON_FILE_KEYS: Dictionary = {` — Emitted JSON file -> key inside the bundle returned by build_json_bundle().
- L51 `SKILL_DEFAULTS: Dictionary = {` — Field order and fallback value used when emitting each JSON object. Keeping the order stable keeps hand/AI edits readable.
- L62 `EFFECT_DEFAULTS: Dictionary = {`
- L84 `UNIT_DEFAULTS: Dictionary = {`

State:
- L97 `errors: PackedStringArray = []` — Blocking problems found while reading the workbook. Export stops when set.
- L99 `warnings: PackedStringArray = []` — Non-blocking notes (duplicate ids, skipped files, ...).

Public API:
- L105-149 `build_json_bundle(sheets: Dictionary) -> Dictionary` — Builds every JSON payload from already-read worksheet grids.
- L158-175 `export_xlsx_to_json(xlsx_path: String = DEFAULT_XLSX_PATH, out_dir: String = DEFAULT_JSON_DIR, overwrite_existing: bool = true) -> Error` — Reads the workbook, validates it and writes the five JSON files. fresh checkout bootstraps data without clobbering hand/AI edits

Private:
- L179-204 `_write_bundle`
- L208-215 `_empty_bundle`
- L218-223 `_grid`
- L225-246 `_read_enums`
- L249-258 `_find_first_dense_row`
- L261-270 `_find_header_row`
- L273-289 `_parse_spec`
- L292-299 `_row_at`
- L302-318 `_to_int`
- L321-338 `_to_bool`
- L339-359 `_parse_table`
- L365-377 `_parse_column_specs`
- L380-385 `_primary_key_of`
- L390-416 `_parse_table_row`
- L419-434 `_warn_duplicate_id`
- L437-453 `_coerce`
- L456-461 `_cell_text`
- L466-473 `_coerce_int`
- L476-481 `_coerce_float`
- L484-491 `_coerce_bool`
- L497-510 `_coerce_list`
- L513-519 `_coerce_enum_or_unknown`
- L522-523 `_has_enum`
- L526-533 `_enum_contains`
- L538-548 `_ordered_record`
- L551-552 `_row_number`
- L553-563 `_read_skills`
- L566-599 `_read_effects`
- L602-624 `_attach_effects`
- L629-652 `_read_units`
- L653-689 `_read_waves`
- L692-709 `_read_config`
- L712-717 `_find_config_header`
- L723-744 `_normalise_config_allies`
- L745-762 `_parse_config_value`
- L765-776 `_scalar`
- L782-789 `_format_json_value`
- L792-801 `_format_json_object`
- L804-817 `_format_json_array`
- L820-829 `_is_inline_array`

Uses: XlsxReader
Used by: Tools/GameDataValidator.gd, Tools/export_xlsx_to_json.gd, Tools/validate_gameData.gd
Loads: res://Data/xlsx/game_data.xlsx, res://Data/json

