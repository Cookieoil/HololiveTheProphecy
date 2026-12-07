<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/check_navigation.gd` extends `SceneTree`

`774` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L78-92 `_initialize`
- L96-104 `_check`
- L107-115 `_report`
- L118-119 `_read`
- L122-123 `_read_lines`
- L129-134 `_indexed_entry_count`
- L137-159 `_collect`
- L162-169 `_tree_fingerprints`
- L172-192 `_check_committed_artifacts`
- L195-222 `_parse_symbol_rows`
- L225-241 `_parse_location`
- L244-272 `_check_rows_are_valid`
- L276-289 `_check_lookup_recipes`
- L292-297 `_rows_named`
- L300-304 `_join`
- L308-328 `_check_declaration_coverage`
- L331-338 `_is_indexed`
- L343-357 `_scan_declarations`
- L360-368 `_declaration_rest`
- L371-376 `_declaration_kind`
- L379-407 `_check_links`
- L410-425 `_extract_links`
- L428-436 `_resolve_relative`
- L439-458 `_check_scenes`
- L461-470 `_scan_node_names`
- L474-497 `_check_signal_table`
- L500-504 `_signal_row`
- L508-533 `_check_data_table`
- L538-565 `_run_isolated_generation_tests`
- L568-581 `_expect_generator`
- L584-585 `_project_dir`
- L588-594 `_first_page`
- L597-598 `_append_text`
- L601-610 `_write_text`
- L613-624 `_remove_dir`
- L627-639 `_collect_dirs`
- L642-644 `_check_committed_docs_untouched`
- L647-669 `_run_benchmark`
- L672-713 `_benchmark_tasks`
- L716-717 `_whole`
- L720-721 `_grep`
- L724-732 `_row_range`
- L737-747 `_used_by_files`
- L750-772 `_measure`

Uses: CodeIndexParser
Used by: —
Loads: res://Docs/CODEBASE_MAP.md, res://Docs/symbols.tsv, res://Docs/map, res://Docs/SCRIPTS.md, res://Docs/SIGNALS.md, res://Docs/SCENES.md, res://Docs/DATA_SHAPES.md, res://Tools/gen_code_index.gd, res://, res://Data/json, res://Managers/EventBus.gd, res://reports/navigation-test, res://.godot/, res://reports/, res://Trash/, res://bin/, res://Docs, res://Docs/, res://Core/Card.gd, res://Managers/GameManager.gd

