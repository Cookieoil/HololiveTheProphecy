<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/check_navigation.gd` extends `SceneTree`

`758` lines · [back to the map](../../CODEBASE_MAP.md)

> Test harness for the generated navigation set in Docs/. Two jobs: 1. Verify the committed artifacts against the sources with independent scans (coverage, ranges…

Sections: Constants · Private Variables · Lifecycle Methods · Private Methods

Constants:
- L22 `MAP_PATH: String = "res://Docs/CODEBASE_MAP.md"`
- L23 `SYMBOLS_PATH: String = "res://Docs/symbols.tsv"`
- L24 `MAP_DIR: String = "res://Docs/map"`
- L26 `SCRIPTS_PATH: String = "res://Docs/SCRIPTS.md"` — The sibling tables the slim overview links to; the signal and data checks read these.
- L27 `SIGNALS_PATH: String = "res://Docs/SIGNALS.md"`
- L28 `SCENES_PATH: String = "res://Docs/SCENES.md"`
- L29 `DATA_PATH: String = "res://Docs/DATA_SHAPES.md"`
- L30 `GENERATOR_PATH: String = "res://Tools/gen_code_index.gd"`
- L31 `GENERATE_COMMAND: String`
- L32 `ROOT_DIR: String = "res://"`
- L33 `DATA_JSON_DIR: String = "res://Data/json"`
- L34 `EVENT_BUS_PATH: String = "res://Managers/EventBus.gd"`
- L35 `TEST_OUT_DIR: String = "res://reports/navigation-test"`
- L36 `EXCLUDED_DIRS: PackedStringArray = [`
- L43 `KINDS: PackedStringArray`
- L48 `DECLARATION_PREFIXES: Array[Array] = [` — The column-0 declarations the oracle recognises, as `[prefix, kind]`. A table rather than a ladder because this is an independent second opinion on the parser:…
- L59 `ANNOTATED_VAR_PREFIXES: PackedStringArray = ["@export", "@onready"]` — The two annotations that can carry a declaration (`@export var x` / `@onready var x`).
- L60 `ARG_BENCHMARK: String = "--benchmark"`
- L61 `ARG_CHECK: String = "--check"`
- L62 `ARG_OUTPUT_DIR: String = "--output-dir"`
- L63 `ENV_GITHUB_ACTIONS: String = "GITHUB_ACTIONS"`
- L67 `MAP_MAX_LINES: int = 70` — The overview is now a fixed-size directory (subsystems plus links), so it has a hard, fixed cap that does not grow with the codebase - only the sibling tables d…
- L68 `MAP_MAX_BYTES: int = 7000`
- L69 `MAX_REPORTED_FAILURES: int = 20`

State:
- L73 `_failures: PackedStringArray = PackedStringArray()`
- L74 `_checks: int = 0`

Private:
- L78-90 `_initialize`
- L94-102 `_check`
- L105-115 `_report`
- L118-119 `_read`
- L122-123 `_read_lines`
- L126-131 `_indexed_entry_count`
- L134-154 `_collect`
- L157-164 `_tree_fingerprints`
- L167-187 `_check_committed_artifacts`
- L190-217 `_parse_symbol_rows`
- L220-236 `_parse_location`
- L239-267 `_check_rows_are_valid`
- L271-284 `_check_lookup_recipes`
- L287-292 `_rows_named`
- L295-299 `_join`
- L302-322 `_check_declaration_coverage`
- L325-332 `_is_indexed`
- L335-349 `_scan_declarations`
- L352-360 `_declaration_rest`
- L363-368 `_declaration_kind`
- L371-399 `_check_links`
- L402-417 `_extract_links`
- L420-428 `_resolve_relative`
- L431-448 `_check_scenes`
- L451-460 `_scan_node_names`
- L463-486 `_check_signal_table`
- L489-493 `_signal_row`
- L496-521 `_check_data_table`
- L524-551 `_run_isolated_generation_tests`
- L554-567 `_expect_generator`
- L570-571 `_project_dir`
- L574-580 `_first_page`
- L583-584 `_append_text`
- L587-596 `_write_text`
- L599-610 `_remove_dir`
- L613-625 `_collect_dirs`
- L628-630 `_check_committed_docs_untouched`
- L633-655 `_run_benchmark`
- L658-699 `_benchmark_tasks`
- L702-703 `_whole`
- L706-707 `_grep`
- L710-718 `_row_range`
- L721-731 `_used_by_files`
- L734-756 `_measure`

Uses: CodeIndexParser
Used by: —
Loads: res://Docs/CODEBASE_MAP.md, res://Docs/symbols.tsv, res://Docs/map, res://Docs/SCRIPTS.md, res://Docs/SIGNALS.md, res://Docs/SCENES.md, res://Docs/DATA_SHAPES.md, res://Tools/gen_code_index.gd, res://, res://Data/json, res://Managers/EventBus.gd, res://reports/navigation-test, res://.godot/, res://reports/, res://Trash/, res://bin/, res://Docs, res://Docs/, res://Core/Card.gd, res://Managers/GameManager.gd

