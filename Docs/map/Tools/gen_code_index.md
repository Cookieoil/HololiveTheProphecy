<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/gen_code_index.gd` extends `SceneTree`

`893` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L73 `MAX_REGIONS_LISTED: int = 8` — Only the overview needs a cap; everything else scales with the codebase.

State:
- L77 `_script_paths: PackedStringArray = PackedStringArray()`
- L78 `_scene_paths: PackedStringArray = PackedStringArray()`
- L79 `_infos: Array[Dictionary] = []`
- L80 `_texts: Dictionary = {}`
- L81 `_class_names: PackedStringArray = PackedStringArray()`
- L82 `_check_only: bool = false`
- L83 `_docs_dir: String = DEFAULT_DOCS_DIR`

Private:
- L87-112 `_initialize`
- L116-122 `_read_output_dir`
- L125-126 `_map_path`
- L129-130 `_symbols_path`
- L133-134 `_map_dir`
- L139-152 `_build_artifacts`
- L155-174 `_collect`
- L177-185 `_is_excluded`
- L188-189 `_normalized_text`
- L192-205 `_write_text`
- L208-211 `_matches_artifact`
- L216-224 `_orphan_pages`
- L227-248 `_report_staleness`
- L251-269 `_write_artifacts`
- L272-273 `_script_page_path`
- L276-277 `_scene_page_path`
- L280-282 `_up_to_map_link`
- L285-286 `_map_link`
- L291-301 `_prune_empty_map_dirs`
- L304-316 `_collect_dirs`
- L319-324 `_find_info`
- L327-355 `_render_symbols`
- L358-364 `_append_entry_rows`
- L367-387 `_append_function_rows`
- L390-394 `_symbol_row`
- L397-399 `_append_row`
- L402-414 `_build_used_by`
- L417-418 `_cell`
- L421-424 `_join_paths`
- L427-431 `_compact_regions`
- L434-464 `_collect_global_signals`
- L469-473 `_collect_scenes`
- L476-483 `_collect_data_files`
- L485-516 `_render_map`
- L519-530 `_append_subsystem_table`
- L533-550 `_subsystem_rows`
- L553-555 `_area_of`
- L558-567 `_render_scripts`
- L570-577 `_render_signals`
- L580-589 `_render_scenes`
- L592-599 `_render_data`
- L602-603 `_game_infos`
- L606-607 `_test_infos`
- L610-615 `_infos_with_tests`
- L618-636 `_append_script_table`
- L639-668 `_render_script_page`
- L671-680 `_append_enum_lines`
- L683-692 `_append_inner_class_lines`
- L695-700 `_append_dependencies`
- L705-739 `_render_scene_page`
- L742-758 `_append_declarations`
- L761-773 `_declaration_text`
- L776-793 `_append_functions`
- L798-813 `_public_function_line`
- L818-824 `_append_section`
- L828-844 `_append_signal_table`
- L847-866 `_append_scene_table`
- L869-891 `_append_data_table`

Uses: CodeIndexParser
Used by: —
Loads: res://, res://Docs, res://Managers/EventBus.gd, res://Data/json, res://Tools/gen_code_index.gd, res://.godot/, res://reports/, res://Trash/, res://bin/, res://Tools/check_navigation.gd

