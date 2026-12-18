<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/gen_code_index.gd` extends `SceneTree`

`873` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L137-150 `_build_artifacts`
- L153-169 `_collect`
- L172-178 `_is_excluded`
- L181-182 `_normalized_text`
- L185-198 `_write_text`
- L201-204 `_matches_artifact`
- L207-215 `_orphan_pages`
- L218-239 `_report_staleness`
- L242-260 `_write_artifacts`
- L263-264 `_script_page_path`
- L267-268 `_scene_page_path`
- L271-273 `_up_to_map_link`
- L276-277 `_map_link`
- L280-289 `_prune_empty_map_dirs`
- L292-304 `_collect_dirs`
- L307-312 `_find_info`
- L315-343 `_render_symbols`
- L346-352 `_append_entry_rows`
- L355-375 `_append_function_rows`
- L378-382 `_symbol_row`
- L385-387 `_append_row`
- L390-402 `_build_used_by`
- L405-406 `_cell`
- L409-412 `_join_paths`
- L415-419 `_compact_regions`
- L422-452 `_collect_global_signals`
- L455-459 `_collect_scenes`
- L462-469 `_collect_data_files`
- L471-502 `_render_map`
- L505-516 `_append_subsystem_table`
- L519-536 `_subsystem_rows`
- L539-541 `_area_of`
- L544-553 `_render_scripts`
- L556-563 `_render_signals`
- L566-575 `_render_scenes`
- L578-585 `_render_data`
- L588-589 `_game_infos`
- L592-593 `_test_infos`
- L596-601 `_infos_with_tests`
- L604-622 `_append_script_table`
- L625-654 `_render_script_page`
- L657-666 `_append_enum_lines`
- L669-678 `_append_inner_class_lines`
- L681-686 `_append_dependencies`
- L689-723 `_render_scene_page`
- L726-742 `_append_declarations`
- L745-757 `_declaration_text`
- L760-777 `_append_functions`
- L780-795 `_public_function_line`
- L798-804 `_append_section`
- L808-824 `_append_signal_table`
- L827-846 `_append_scene_table`
- L849-871 `_append_data_table`

Uses: CodeIndexParser
Used by: —
Loads: res://, res://Docs, res://Managers/EventBus.gd, res://Data/json, res://Tools/gen_code_index.gd, res://.godot/, res://reports/, res://Trash/, res://bin/, res://Tools/check_navigation.gd

