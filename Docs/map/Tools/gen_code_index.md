<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/gen_code_index.gd` extends `SceneTree`

`874` lines · [back to the map](../../CODEBASE_MAP.md)

> Headless symbol-index generator for this repository. Parses every first-party GDScript source and writes the navigation set that replaces reading the sources: D…

Sections: Constants · Private Variables · Lifecycle Methods · Private Methods

Constants:
- L37 `ROOT_DIR: String = "res://"`
- L40 `DEFAULT_DOCS_DIR: String = "res://Docs"` — Default output; `--output-dir` overrides it (the test harness generates into res://reports/ so the committed Docs/ is never touched by a test run).
- L41 `MAP_FILE_NAME: String = "CODEBASE_MAP.md"`
- L42 `SYMBOLS_FILE_NAME: String = "symbols.tsv"`
- L43 `MAP_DIR_NAME: String = "map"`
- L45 `SCRIPTS_FILE_NAME: String = "SCRIPTS.md"` — Sibling tables the slim overview links to, so no single cold-start read carries them.
- L46 `SIGNALS_FILE_NAME: String = "SIGNALS.md"`
- L47 `SCENES_FILE_NAME: String = "SCENES.md"`
- L48 `DATA_FILE_NAME: String = "DATA_SHAPES.md"`
- L51 `OVERVIEW_ARTIFACT_COUNT: int = 6` — The non-page artifacts: the overview, symbols, and the four sibling tables. Page count is `artifacts.size() - OVERVIEW_ARTIFACT_COUNT`.
- L52 `GENERATED_NOTICE: String`
- L53 `EVENT_BUS_PATH: String = "res://Managers/EventBus.gd"`
- L54 `DATA_JSON_DIR: String = "res://Data/json"`
- L55 `GENERATE_COMMAND: String`
- L56 `ARG_CHECK: String = "--check"`
- L57 `ARG_OUTPUT_DIR: String = "--output-dir"`
- L58 `ENV_GITHUB_ACTIONS: String = "GITHUB_ACTIONS"`
- L61 `SYMBOLS_HEADER: String` — First line of symbols.tsv: names the columns and states the convention.
- L64 `EXCLUDED_DIRS: PackedStringArray = [` — Folders that hold no first-party game code (vendor, scratch, generated output).
- L74 `MAX_REGIONS_LISTED: int = 8` — Only the overview needs a cap; everything else scales with the codebase.

State:
- L78 `_script_paths: PackedStringArray = PackedStringArray()`
- L79 `_scene_paths: PackedStringArray = PackedStringArray()`
- L80 `_infos: Array[Dictionary] = []`
- L81 `_texts: Dictionary = {}`
- L82 `_class_names: PackedStringArray = PackedStringArray()`
- L83 `_check_only: bool = false`
- L84 `_docs_dir: String = DEFAULT_DOCS_DIR`

Private:
- L88-113 `_initialize`
- L117-123 `_read_output_dir`
- L126-127 `_map_path`
- L130-131 `_symbols_path`
- L134-135 `_map_dir`
- L138-151 `_build_artifacts`
- L154-170 `_collect`
- L173-179 `_is_excluded`
- L182-183 `_normalized_text`
- L186-199 `_write_text`
- L202-205 `_matches_artifact`
- L208-216 `_orphan_pages`
- L219-240 `_report_staleness`
- L243-261 `_write_artifacts`
- L264-265 `_script_page_path`
- L268-269 `_scene_page_path`
- L272-274 `_up_to_map_link`
- L277-278 `_map_link`
- L281-290 `_prune_empty_map_dirs`
- L293-305 `_collect_dirs`
- L308-313 `_find_info`
- L316-344 `_render_symbols`
- L347-353 `_append_entry_rows`
- L356-376 `_append_function_rows`
- L379-383 `_symbol_row`
- L386-388 `_append_row`
- L391-403 `_build_used_by`
- L406-407 `_cell`
- L410-413 `_join_paths`
- L416-420 `_compact_regions`
- L423-453 `_collect_global_signals`
- L456-460 `_collect_scenes`
- L463-470 `_collect_data_files`
- L472-503 `_render_map`
- L506-517 `_append_subsystem_table`
- L520-537 `_subsystem_rows`
- L540-542 `_area_of`
- L545-554 `_render_scripts`
- L557-564 `_render_signals`
- L567-576 `_render_scenes`
- L579-586 `_render_data`
- L589-590 `_game_infos`
- L593-594 `_test_infos`
- L597-602 `_infos_with_tests`
- L605-623 `_append_script_table`
- L626-655 `_render_script_page`
- L658-667 `_append_enum_lines`
- L670-679 `_append_inner_class_lines`
- L682-687 `_append_dependencies`
- L690-724 `_render_scene_page`
- L727-743 `_append_declarations`
- L746-758 `_declaration_text`
- L761-778 `_append_functions`
- L781-796 `_public_function_line`
- L799-805 `_append_section`
- L809-825 `_append_signal_table`
- L828-847 `_append_scene_table`
- L850-872 `_append_data_table`

Uses: CodeIndexParser
Used by: —
Loads: res://, res://Docs, res://Managers/EventBus.gd, res://Data/json, res://Tools/gen_code_index.gd, res://.godot/, res://reports/, res://Trash/, res://bin/, res://Playground/, res://Tools/check_navigation.gd

