<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/check_navigation.gd` extends `SceneTree`

`779` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L75 `MAP_BYTES_PER_EXTRA_ENTRY: int = 192` — What one map row actually costs: the path, the class name, the line count and a role clipped to 61 bytes, which measures out at 190-200 bytes across the current…
- L76 `MAX_REPORTED_FAILURES: int = 20`

State:
- L80 `_failures: PackedStringArray = PackedStringArray()`
- L81 `_checks: int = 0`

Private:
- L85-99 `_initialize`
- L103-111 `_check`
- L114-122 `_report`
- L125-126 `_read`
- L129-130 `_read_lines`
- L136-141 `_indexed_entry_count`
- L144-166 `_collect`
- L169-176 `_tree_fingerprints`
- L179-200 `_check_committed_artifacts`
- L203-230 `_parse_symbol_rows`
- L233-249 `_parse_location`
- L252-280 `_check_rows_are_valid`
- L284-297 `_check_lookup_recipes`
- L300-305 `_rows_named`
- L308-312 `_join`
- L316-336 `_check_declaration_coverage`
- L339-346 `_is_indexed`
- L351-365 `_scan_declarations`
- L368-376 `_declaration_rest`
- L379-384 `_declaration_kind`
- L387-412 `_check_links`
- L415-430 `_extract_links`
- L433-441 `_resolve_relative`
- L444-463 `_check_scenes`
- L466-475 `_scan_node_names`
- L479-502 `_check_signal_table`
- L505-509 `_signal_row`
- L513-538 `_check_data_table`
- L543-570 `_run_isolated_generation_tests`
- L573-586 `_expect_generator`
- L589-590 `_project_dir`
- L593-599 `_first_page`
- L602-603 `_append_text`
- L606-615 `_write_text`
- L618-629 `_remove_dir`
- L632-644 `_collect_dirs`
- L647-649 `_check_committed_docs_untouched`
- L652-674 `_run_benchmark`
- L677-718 `_benchmark_tasks`
- L721-722 `_whole`
- L725-726 `_grep`
- L729-737 `_row_range`
- L742-752 `_used_by_files`
- L755-777 `_measure`

Uses: CodeIndexParser
Used by: —
Loads: res://Docs/CODEBASE_MAP.md, res://Docs/symbols.tsv, res://Docs/map, res://Tools/gen_code_index.gd, res://, res://Data/json, res://Managers/EventBus.gd, res://reports/navigation-test, res://.godot/, res://reports/, res://Trash/, res://bin/, res://Docs, res://Docs/, res://Core/Card.gd, res://Managers/GameManager.gd, res://Scenes/Cards/CardUI.gd, res://Scenes/Cards/CardUI.tscn, res://Scenes/HUD/BattleOverlayController.gd, res://Scenes/BattleScene/BattleScene.tscn

