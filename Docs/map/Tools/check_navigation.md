<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/check_navigation.gd` extends `SceneTree`

`774` lines · [back to the map](../../CODEBASE_MAP.md)

> Test harness for the generated navigation set in Docs/. Two jobs: 1. Verify the committed artifacts against the sources with independent scans (coverage, ranges…

Sections: Constants · Private Variables · Lifecycle Methods · Private Methods

Constants:
- L22 `MAP_PATH: String = "res://Docs/CODEBASE_MAP.md"`
- L23 `SYMBOLS_PATH: String = "res://Docs/symbols.tsv"`
- L24 `MAP_DIR: String = "res://Docs/map"`
- L25 `GENERATOR_PATH: String = "res://Tools/gen_code_index.gd"`
- L26 `GENERATE_COMMAND: String`
- L27 `ROOT_DIR: String = "res://"`
- L28 `DATA_JSON_DIR: String = "res://Data/json"`
- L29 `EVENT_BUS_PATH: String = "res://Managers/EventBus.gd"`
- L30 `TEST_OUT_DIR: String = "res://reports/navigation-test"`
- L31 `EXCLUDED_DIRS: PackedStringArray = [`
- L38 `KINDS: PackedStringArray`
- L43 `DECLARATION_PREFIXES: Array[Array] = [` — The column-0 declarations the oracle recognises, as `[prefix, kind]`. A table rather than a ladder because this is an independent second opinion on the parser:…
- L54 `ANNOTATED_VAR_PREFIXES: PackedStringArray = ["@export", "@onready"]` — The two annotations that can carry a declaration (`@export var x` / `@onready var x`).
- L55 `ARG_BENCHMARK: String = "--benchmark"`
- L56 `ARG_CHECK: String = "--check"`
- L57 `ARG_OUTPUT_DIR: String = "--output-dir"`
- L58 `ENV_GITHUB_ACTIONS: String = "GITHUB_ACTIONS"`
- L65 `MAP_MAX_LINES: int = 200` — The overview is the file a reader opens first, so it has a hard size budget. The budget is expressed as the allowance the map had when it listed `MAP_BASE_ENTRI…
- L66 `MAP_MAX_BYTES: int = 24000`
- L68 `MAP_BASE_ENTRIES: int = 124` — The indexed entries the budget above was sized for (scripts + tests + scenes + data).
- L69 `MAP_LINES_PER_EXTRA_ENTRY: int = 2`
- L70 `MAP_BYTES_PER_EXTRA_ENTRY: int = 160`
- L71 `MAX_REPORTED_FAILURES: int = 20`

State:
- L75 `_failures: PackedStringArray = PackedStringArray()`
- L76 `_checks: int = 0`

Private:
- L80-94 `_initialize`
- L98-106 `_check`
- L109-117 `_report`
- L120-121 `_read`
- L124-125 `_read_lines`
- L131-136 `_indexed_entry_count`
- L139-161 `_collect`
- L164-171 `_tree_fingerprints`
- L174-195 `_check_committed_artifacts`
- L198-225 `_parse_symbol_rows`
- L228-244 `_parse_location`
- L247-275 `_check_rows_are_valid`
- L279-292 `_check_lookup_recipes`
- L295-300 `_rows_named`
- L303-307 `_join`
- L311-331 `_check_declaration_coverage`
- L334-341 `_is_indexed`
- L346-360 `_scan_declarations`
- L363-371 `_declaration_rest`
- L374-379 `_declaration_kind`
- L382-407 `_check_links`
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
Loads: res://Docs/CODEBASE_MAP.md, res://Docs/symbols.tsv, res://Docs/map, res://Tools/gen_code_index.gd, res://, res://Data/json, res://Managers/EventBus.gd, res://reports/navigation-test, res://.godot/, res://reports/, res://Trash/, res://bin/, res://Docs, res://Docs/, res://Core/Card.gd, res://Managers/GameManager.gd, res://Scenes/Cards/CardUI.gd, res://Scenes/Cards/CardUI.tscn, res://Scenes/HUD/BattleOverlayController.gd, res://Scenes/BattleScene/BattleScene.tscn

