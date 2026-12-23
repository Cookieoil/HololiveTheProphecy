<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/dataBuilder.gd` — `class_name DataBuilder` extends `RefCounted`

`809` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L98 `errors: PackedStringArray = []` — Blocking problems found while reading the workbook. Export stops when set.
- L100 `warnings: PackedStringArray = []` — Non-blocking notes (duplicate ids, skipped files, ...).

Public API:
- L106-149 `build_json_bundle(sheets: Dictionary) -> Dictionary` — Builds every JSON payload from already-read worksheet grids.
- L158-175 `export_xlsx_to_json(xlsx_path: String = DEFAULT_XLSX_PATH, out_dir: String = DEFAULT_JSON_DIR, overwrite_existing: bool = true) -> Error` — Reads the workbook, validates it and writes the five JSON files. fresh checkout bootstraps data without clobbering hand/AI edits

Private:
- L179-204 `_write_bundle`
- L207-214 `_empty_bundle`
- L217-222 `_grid`
- L224-244 `_read_enums`
- L247-256 `_find_first_dense_row`
- L259-268 `_find_header_row`
- L271-287 `_parse_spec`
- L290-297 `_row_at`
- L300-316 `_to_int`
- L319-336 `_to_bool`
- L337-357 `_parse_table`
- L360-372 `_parse_column_specs`
- L375-380 `_primary_key_of`
- L383-409 `_parse_table_row`
- L412-427 `_warn_duplicate_id`
- L430-446 `_coerce`
- L449-454 `_cell_text`
- L457-464 `_coerce_int`
- L467-472 `_coerce_float`
- L475-482 `_coerce_bool`
- L485-498 `_coerce_list`
- L501-507 `_coerce_enum_or_unknown`
- L510-511 `_has_enum`
- L514-521 `_enum_contains`
- L524-534 `_ordered_record`
- L537-538 `_row_number`
- L539-549 `_read_skills`
- L552-585 `_read_effects`
- L588-610 `_attach_effects`
- L613-636 `_read_units`
- L637-673 `_read_waves`
- L676-693 `_read_config`
- L696-701 `_find_config_header`
- L704-725 `_normalise_config_allies`
- L726-743 `_parse_config_value`
- L746-757 `_scalar`
- L760-767 `_format_json_value`
- L770-779 `_format_json_object`
- L782-795 `_format_json_array`
- L798-807 `_is_inline_array`

Uses: XlsxReader
Used by: Tools/GameDataValidator.gd, Tools/export_xlsx_to_json.gd, Tools/validate_gameData.gd
Loads: res://Data/xlsx/game_data.xlsx, res://Data/json

