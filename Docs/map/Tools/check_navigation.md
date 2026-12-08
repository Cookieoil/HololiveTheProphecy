<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/check_navigation.gd` extends `SceneTree`

`776` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L107-117 `_report`
- L120-121 `_read`
- L124-125 `_read_lines`
- L131-136 `_indexed_entry_count`
- L139-161 `_collect`
- L164-171 `_tree_fingerprints`
- L174-194 `_check_committed_artifacts`
- L197-224 `_parse_symbol_rows`
- L227-243 `_parse_location`
- L246-274 `_check_rows_are_valid`
- L278-291 `_check_lookup_recipes`
- L294-299 `_rows_named`
- L302-306 `_join`
- L310-330 `_check_declaration_coverage`
- L333-340 `_is_indexed`
- L345-359 `_scan_declarations`
- L362-370 `_declaration_rest`
- L373-378 `_declaration_kind`
- L381-409 `_check_links`
- L412-427 `_extract_links`
- L430-438 `_resolve_relative`
- L441-460 `_check_scenes`
- L463-472 `_scan_node_names`
- L476-499 `_check_signal_table`
- L502-506 `_signal_row`
- L510-535 `_check_data_table`
- L540-567 `_run_isolated_generation_tests`
- L570-583 `_expect_generator`
- L586-587 `_project_dir`
- L590-596 `_first_page`
- L599-600 `_append_text`
- L603-612 `_write_text`
- L615-626 `_remove_dir`
- L629-641 `_collect_dirs`
- L644-646 `_check_committed_docs_untouched`
- L649-671 `_run_benchmark`
- L674-715 `_benchmark_tasks`
- L718-719 `_whole`
- L722-723 `_grep`
- L726-734 `_row_range`
- L739-749 `_used_by_files`
- L752-774 `_measure`

Uses: CodeIndexParser
Used by: —
Loads: res://Docs/CODEBASE_MAP.md, res://Docs/symbols.tsv, res://Docs/map, res://Docs/SCRIPTS.md, res://Docs/SIGNALS.md, res://Docs/SCENES.md, res://Docs/DATA_SHAPES.md, res://Tools/gen_code_index.gd, res://, res://Data/json, res://Managers/EventBus.gd, res://reports/navigation-test, res://.godot/, res://reports/, res://Trash/, res://bin/, res://Docs, res://Docs/, res://Core/Card.gd, res://Managers/GameManager.gd

