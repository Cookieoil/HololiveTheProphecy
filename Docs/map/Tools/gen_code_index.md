<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/gen_code_index.gd` extends `SceneTree`

`801` lines · [back to the map](../../CODEBASE_MAP.md)

> Headless symbol-index generator for this repository. Parses every first-party GDScript source and writes the navigation set that replaces reading the sources: D…

Sections: Constants · Private Variables · Lifecycle Methods · Private Methods

Constants:
- L37 `ROOT_DIR: String = "res://"`
- L40 `DEFAULT_DOCS_DIR: String = "res://Docs"` — Default output; `--output-dir` overrides it (the test harness generates into res://reports/ so the committed Docs/ is never touched by a test run).
- L41 `MAP_FILE_NAME: String = "CODEBASE_MAP.md"`
- L42 `SYMBOLS_FILE_NAME: String = "symbols.tsv"`
- L43 `MAP_DIR_NAME: String = "map"`
- L44 `EVENT_BUS_PATH: String = "res://Managers/EventBus.gd"`
- L45 `DATA_JSON_DIR: String = "res://Data/json"`
- L46 `GENERATE_COMMAND: String`
- L47 `ARG_CHECK: String = "--check"`
- L48 `ARG_OUTPUT_DIR: String = "--output-dir"`
- L49 `ENV_GITHUB_ACTIONS: String = "GITHUB_ACTIONS"`
- L52 `SYMBOLS_HEADER: String` — First line of symbols.tsv: names the columns and states the convention.
- L55 `EXCLUDED_DIRS: PackedStringArray = [` — Folders that hold no first-party game code (vendor, scratch, generated output).
- L64 `MAX_REGIONS_LISTED: int = 8` — Only the overview needs a cap; everything else scales with the codebase.

State:
- L68 `_script_paths: PackedStringArray = PackedStringArray()`
- L69 `_scene_paths: PackedStringArray = PackedStringArray()`
- L70 `_infos: Array[Dictionary] = []`
- L71 `_texts: Dictionary = {}`
- L72 `_class_names: PackedStringArray = PackedStringArray()`
- L73 `_check_only: bool = false`
- L74 `_docs_dir: String = DEFAULT_DOCS_DIR`

Private:
- L78-103 `_initialize`
- L107-113 `_read_output_dir`
- L116-117 `_map_path`
- L120-121 `_symbols_path`
- L124-125 `_map_dir`
- L130-139 `_build_artifacts`
- L142-161 `_collect`
- L164-172 `_is_excluded`
- L175-176 `_normalized_text`
- L179-192 `_write_text`
- L195-198 `_matches_artifact`
- L203-211 `_orphan_pages`
- L214-235 `_report_staleness`
- L238-256 `_write_artifacts`
- L259-260 `_script_page_path`
- L263-264 `_scene_page_path`
- L267-269 `_up_to_map_link`
- L272-273 `_map_link`
- L278-288 `_prune_empty_map_dirs`
- L291-303 `_collect_dirs`
- L306-311 `_find_info`
- L314-342 `_render_symbols`
- L345-351 `_append_entry_rows`
- L354-374 `_append_function_rows`
- L377-381 `_symbol_row`
- L384-386 `_append_row`
- L389-401 `_build_used_by`
- L404-405 `_cell`
- L408-411 `_join_paths`
- L414-418 `_compact_regions`
- L421-451 `_collect_global_signals`
- L456-460 `_collect_scenes`
- L463-470 `_collect_data_files`
- L472-505 `_render_map`
- L508-509 `_game_infos`
- L512-513 `_test_infos`
- L516-521 `_infos_with_tests`
- L524-542 `_append_script_table`
- L545-574 `_render_script_page`
- L577-586 `_append_enum_lines`
- L589-598 `_append_inner_class_lines`
- L601-606 `_append_dependencies`
- L611-645 `_render_scene_page`
- L648-664 `_append_declarations`
- L667-679 `_declaration_text`
- L682-699 `_append_functions`
- L704-719 `_public_function_line`
- L724-730 `_append_section`
- L734-750 `_append_signal_table`
- L753-774 `_append_scene_table`
- L777-799 `_append_data_table`

Uses: CodeIndexParser
Used by: —
Loads: res://, res://Docs, res://Managers/EventBus.gd, res://Data/json, res://Tools/gen_code_index.gd, res://.godot/, res://reports/, res://Trash/, res://bin/, res://Tools/check_navigation.gd

