<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/check_navigation.gd` extends `SceneTree`

`759` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L44 `KINDS: PackedStringArray`
- L49 `DECLARATION_PREFIXES: Array[Array] = [` — The column-0 declarations the oracle recognises, as `[prefix, kind]`. A table rather than a ladder because this is an independent second opinion on the parser:…
- L60 `ANNOTATED_VAR_PREFIXES: PackedStringArray = ["@export", "@onready"]` — The two annotations that can carry a declaration (`@export var x` / `@onready var x`).
- L61 `ARG_BENCHMARK: String = "--benchmark"`
- L62 `ARG_CHECK: String = "--check"`
- L63 `ARG_OUTPUT_DIR: String = "--output-dir"`
- L64 `ENV_GITHUB_ACTIONS: String = "GITHUB_ACTIONS"`
- L68 `MAP_MAX_LINES: int = 70` — The overview is now a fixed-size directory (subsystems plus links), so it has a hard, fixed cap that does not grow with the codebase - only the sibling tables d…
- L69 `MAP_MAX_BYTES: int = 7000`
- L70 `MAX_REPORTED_FAILURES: int = 20`

State:
- L74 `_failures: PackedStringArray = PackedStringArray()`
- L75 `_checks: int = 0`

Private:
- L79-91 `_initialize`
- L95-103 `_check`
- L106-116 `_report`
- L119-120 `_read`
- L123-124 `_read_lines`
- L127-132 `_indexed_entry_count`
- L135-155 `_collect`
- L158-165 `_tree_fingerprints`
- L168-188 `_check_committed_artifacts`
- L191-218 `_parse_symbol_rows`
- L221-237 `_parse_location`
- L240-268 `_check_rows_are_valid`
- L272-285 `_check_lookup_recipes`
- L288-293 `_rows_named`
- L296-300 `_join`
- L303-323 `_check_declaration_coverage`
- L326-333 `_is_indexed`
- L336-350 `_scan_declarations`
- L353-361 `_declaration_rest`
- L364-369 `_declaration_kind`
- L372-400 `_check_links`
- L403-418 `_extract_links`
- L421-429 `_resolve_relative`
- L432-449 `_check_scenes`
- L452-461 `_scan_node_names`
- L464-487 `_check_signal_table`
- L490-494 `_signal_row`
- L497-522 `_check_data_table`
- L525-552 `_run_isolated_generation_tests`
- L555-568 `_expect_generator`
- L571-572 `_project_dir`
- L575-581 `_first_page`
- L584-585 `_append_text`
- L588-597 `_write_text`
- L600-611 `_remove_dir`
- L614-626 `_collect_dirs`
- L629-631 `_check_committed_docs_untouched`
- L634-656 `_run_benchmark`
- L659-700 `_benchmark_tasks`
- L703-704 `_whole`
- L707-708 `_grep`
- L711-719 `_row_range`
- L722-732 `_used_by_files`
- L735-757 `_measure`

Uses: CodeIndexParser
Used by: —
Loads: res://Docs/CODEBASE_MAP.md, res://Docs/symbols.tsv, res://Docs/map, res://Docs/SCRIPTS.md, res://Docs/SIGNALS.md, res://Docs/SCENES.md, res://Docs/DATA_SHAPES.md, res://Tools/gen_code_index.gd, res://, res://Data/json, res://Managers/EventBus.gd, res://reports/navigation-test, res://.godot/, res://reports/, res://Trash/, res://bin/, res://Playground/, res://Docs, res://Docs/, res://Core/Card.gd

