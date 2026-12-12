<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/dataBuilder.gd` — `class_name DataBuilder` extends `RefCounted`

`808` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L105-148 `build_json_bundle(sheets: Dictionary) -> Dictionary` — Builds every JSON payload from already-read worksheet grids.
- L157-174 `export_xlsx_to_json(xlsx_path: String = DEFAULT_XLSX_PATH, out_dir: String = DEFAULT_JSON_DIR, overwrite_existing: bool = true) -> Error` — Reads the workbook, validates it and writes the five JSON files. fresh checkout bootstraps data without clobbering hand/AI edits

Private:
- L178-203 `_write_bundle`
- L206-213 `_empty_bundle`
- L216-221 `_grid`
- L223-243 `_read_enums`
- L246-255 `_find_first_dense_row`
- L258-267 `_find_header_row`
- L270-286 `_parse_spec`
- L289-296 `_row_at`
- L299-315 `_to_int`
- L318-335 `_to_bool`
- L336-356 `_parse_table`
- L359-371 `_parse_column_specs`
- L374-379 `_primary_key_of`
- L382-408 `_parse_table_row`
- L411-426 `_warn_duplicate_id`
- L429-445 `_coerce`
- L448-453 `_cell_text`
- L456-463 `_coerce_int`
- L466-471 `_coerce_float`
- L474-481 `_coerce_bool`
- L484-497 `_coerce_list`
- L500-506 `_coerce_enum_or_unknown`
- L509-510 `_has_enum`
- L513-520 `_enum_contains`
- L523-533 `_ordered_record`
- L536-537 `_row_number`
- L538-548 `_read_skills`
- L551-584 `_read_effects`
- L587-609 `_attach_effects`
- L612-635 `_read_units`
- L636-672 `_read_waves`
- L675-692 `_read_config`
- L695-700 `_find_config_header`
- L703-724 `_normalise_config_allies`
- L725-742 `_parse_config_value`
- L745-756 `_scalar`
- L759-766 `_format_json_value`
- L769-778 `_format_json_object`
- L781-794 `_format_json_array`
- L797-806 `_is_inline_array`

Uses: XlsxReader
Used by: Tools/GameDataValidator.gd, Tools/export_xlsx_to_json.gd, Tools/validate_gameData.gd
Loads: res://Data/xlsx/game_data.xlsx, res://Data/json

