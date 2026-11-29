<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/dataBuilder.gd` — `class_name DataBuilder` extends `RefCounted`

`830` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L61 `EFFECT_DEFAULTS: Dictionary = {`
- L83 `UNIT_DEFAULTS: Dictionary = {`

State:
- L96 `errors: PackedStringArray = []` — Blocking problems found while reading the workbook. Export stops when set.
- L98 `warnings: PackedStringArray = []` — Non-blocking notes (duplicate ids, skipped files, ...).

Public API:
- L104-148 `build_json_bundle(sheets: Dictionary) -> Dictionary` — Builds every JSON payload from already-read worksheet grids.
- L157-174 `export_xlsx_to_json(xlsx_path: String = DEFAULT_XLSX_PATH, out_dir: String = DEFAULT_JSON_DIR, overwrite_existing: bool = true) -> Error` — Reads the workbook, validates it and writes the five JSON files. fresh checkout bootstraps data without clobbering hand/AI edits

Private:
- L178-203 `_write_bundle`
- L207-214 `_empty_bundle`
- L217-222 `_grid`
- L224-245 `_read_enums`
- L248-257 `_find_first_dense_row`
- L260-269 `_find_header_row`
- L272-288 `_parse_spec`
- L291-298 `_row_at`
- L301-317 `_to_int`
- L320-337 `_to_bool`
- L338-358 `_parse_table`
- L364-376 `_parse_column_specs`
- L379-384 `_primary_key_of`
- L389-415 `_parse_table_row`
- L418-433 `_warn_duplicate_id`
- L436-452 `_coerce`
- L455-460 `_cell_text`
- L465-472 `_coerce_int`
- L475-480 `_coerce_float`
- L483-490 `_coerce_bool`
- L496-509 `_coerce_list`
- L512-518 `_coerce_enum_or_unknown`
- L521-522 `_has_enum`
- L525-532 `_enum_contains`
- L537-547 `_ordered_record`
- L550-551 `_row_number`
- L552-562 `_read_skills`
- L565-598 `_read_effects`
- L601-623 `_attach_effects`
- L628-651 `_read_units`
- L652-688 `_read_waves`
- L691-708 `_read_config`
- L711-716 `_find_config_header`
- L722-743 `_normalise_config_allies`
- L744-761 `_parse_config_value`
- L764-775 `_scalar`
- L781-788 `_format_json_value`
- L791-800 `_format_json_object`
- L803-816 `_format_json_array`
- L819-828 `_is_inline_array`

Uses: XlsxReader
Used by: Tools/GameDataValidator.gd, Tools/export_xlsx_to_json.gd, Tools/validate_gameData.gd
Loads: res://Data/xlsx/game_data.xlsx, res://Data/json

