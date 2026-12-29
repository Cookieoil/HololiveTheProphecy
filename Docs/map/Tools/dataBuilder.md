<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/dataBuilder.gd` — `class_name DataBuilder` extends `RefCounted`

`794` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L300-301 `_to_int`
- L304-321 `_to_bool`
- L322-342 `_parse_table`
- L345-357 `_parse_column_specs`
- L360-365 `_primary_key_of`
- L368-394 `_parse_table_row`
- L397-412 `_warn_duplicate_id`
- L415-431 `_coerce`
- L434-439 `_cell_text`
- L442-449 `_coerce_int`
- L452-457 `_coerce_float`
- L460-467 `_coerce_bool`
- L470-483 `_coerce_list`
- L486-492 `_coerce_enum_or_unknown`
- L495-496 `_has_enum`
- L499-506 `_enum_contains`
- L509-519 `_ordered_record`
- L522-523 `_row_number`
- L524-534 `_read_skills`
- L537-570 `_read_effects`
- L573-595 `_attach_effects`
- L598-621 `_read_units`
- L622-658 `_read_waves`
- L661-678 `_read_config`
- L681-686 `_find_config_header`
- L689-710 `_normalise_config_allies`
- L711-728 `_parse_config_value`
- L731-742 `_scalar`
- L745-752 `_format_json_value`
- L755-764 `_format_json_object`
- L767-780 `_format_json_array`
- L783-792 `_is_inline_array`

Uses: JsonCoerce, XlsxReader
Used by: Tools/GameDataValidator.gd, Tools/export_xlsx_to_json.gd, Tools/validate_gameData.gd
Loads: res://Data/xlsx/game_data.xlsx, res://Data/json

