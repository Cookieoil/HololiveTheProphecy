<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/check_navigation.gd` extends `SceneTree`

`751` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L60 `MAP_MAX_LINES: int = 200` — The overview is the file a reader opens first, so it has a hard size budget.
- L61 `MAP_MAX_BYTES: int = 24000`
- L62 `MAX_REPORTED_FAILURES: int = 20`

State:
- L66 `_failures: PackedStringArray = PackedStringArray()`
- L67 `_checks: int = 0`

Private:
- L71-85 `_initialize`
- L89-97 `_check`
- L100-108 `_report`
- L111-112 `_read`
- L115-116 `_read_lines`
- L119-141 `_collect`
- L144-151 `_tree_fingerprints`
- L154-172 `_check_committed_artifacts`
- L175-202 `_parse_symbol_rows`
- L205-221 `_parse_location`
- L224-252 `_check_rows_are_valid`
- L256-269 `_check_lookup_recipes`
- L272-277 `_rows_named`
- L280-284 `_join`
- L288-308 `_check_declaration_coverage`
- L311-318 `_is_indexed`
- L323-337 `_scan_declarations`
- L340-348 `_declaration_rest`
- L351-356 `_declaration_kind`
- L359-384 `_check_links`
- L387-402 `_extract_links`
- L405-413 `_resolve_relative`
- L416-435 `_check_scenes`
- L438-447 `_scan_node_names`
- L451-474 `_check_signal_table`
- L477-481 `_signal_row`
- L485-510 `_check_data_table`
- L515-542 `_run_isolated_generation_tests`
- L545-558 `_expect_generator`
- L561-562 `_project_dir`
- L565-571 `_first_page`
- L574-575 `_append_text`
- L578-587 `_write_text`
- L590-601 `_remove_dir`
- L604-616 `_collect_dirs`
- L619-621 `_check_committed_docs_untouched`
- L624-646 `_run_benchmark`
- L649-690 `_benchmark_tasks`
- L693-694 `_whole`
- L697-698 `_grep`
- L701-709 `_row_range`
- L714-724 `_used_by_files`
- L727-749 `_measure`

Uses: CodeIndexParser
Used by: —
Loads: res://Docs/CODEBASE_MAP.md, res://Docs/symbols.tsv, res://Docs/map, res://Tools/gen_code_index.gd, res://, res://Data/json, res://Managers/EventBus.gd, res://reports/navigation-test, res://.godot/, res://reports/, res://Trash/, res://bin/, res://Docs, res://Docs/, res://Core/Card.gd, res://Managers/GameManager.gd, res://Scenes/Cards/CardUI.gd, res://Scenes/Cards/CardUI.tscn, res://Scenes/HUD/BattleOverlayController.gd, res://Scenes/BattleScene/BattleScene.tscn

