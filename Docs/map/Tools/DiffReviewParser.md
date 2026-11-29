<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/DiffReviewParser.gd` — `class_name DiffReviewParser` extends `RefCounted`

`843` lines · [back to the map](../../CODEBASE_MAP.md)

> Pure review layer behind Tools/review_diff.gd. Every function takes a unified diff as text and returns plain Dictionaries: no file system access, no git, no pri…

Sections: Constants · Public Methods · Private Methods

Constants:
- L24 `TEST_DIR: String = "GDTest/"`
- L25 `TOOLS_DIR: String = "Tools/"`
- L26 `CORE_DIR: String = "Core/"`
- L27 `DATA_DIR: String = "Data/"`
- L28 `SCRIPT_SUFFIX: String = ".gd"`
- L29 `SCENE_SUFFIX: String = ".tscn"`
- L31 `MAX_CHANGED_LINES: int = 400` — A diff this large cannot be reviewed properly in one pass; split it.
- L36 `STRICT_RULES: Array[String] = [` — Rules that `--strict` turns into failures. `untested_change` is deliberately not here: this repo names suites by behaviour (GDTest/TelemetryTest.gd covers GameM…
- L46 `JUNK_COMMENT_PATTERN: String` — Comment shapes that always rot, mirrored from Tools/line_godot_slop.py (the gate) but reported on the exact added line: a divider banner, a file-path header, a…
- L50 `PRIVATE_DECLARATION_PREFIXES: Array[String] = [` — A `##` block that documents one of these is published nowhere: the generator drops a private function's doc (Tools/gen_code_index.gd, `_append_functions`), so t…
- L55 `BANNED_PATTERNS: Array[String] = [` — Banned patterns, mirrored from Tools/line_godot_slop.py but reported on the exact added line so the comment points at the spot. The lint gate remains the blocke…
- L64 `FRAME_PUMP_PATTERN: String = "await get_tree().process_frame"` — The one pattern the lint gate exempts in `GDTest/`: a test needs real frames to let containers lay out, so flagging it here would cry wolf on the tests that are…
- L72 `UI_BYPASS_PATTERN: String` — How a test fakes a UI interaction instead of performing one: emitting a button's `pressed` signal, or calling a widget's `_gui_input` / `_on_*_gui_input` handle…
- L74 `CORE_NODE_TYPES: Array[String] = [` — Core/ is the pure-logic layer; a Node type there cannot be tested headlessly.
- L77 `MARKER_TODO: String = "TODO"`
- L78 `MARKER_FIXME: String = "FIXME"`
- L79 `ASSERT_PREFIX: String = "assert"`
- L80 `TEST_FUNCTION_PREFIX: String = "test_"`
- L81 `DOCS_DIR: String = "Docs/"`
- L82 `JSON_SUFFIX: String = ".json"`
- L83 `FEATURES_PATH: String = "Data/json/features.json"`
- L84 `ROLLOUT_KEY: String = "rollout_percent"`
- L85 `ENABLED_KEY: String = "\"enabled\""`
- L89 `ROLLOUT_FULL: int = 100` — A rollout of every bucket is not a canary: a newly enabled flag that lands already at 100 (or with no `rollout_percent` at all, which means 100) skips the stage…
- L93 `TRUNK_PREFIXES: Array[String]` — Areas whose change carries the most blast radius: shared state and the core loops, the managers that own the turn machine, and the CI pipeline the gates themsel…
- L96 `TRUNK_FILES: Array[String] = [` — Single-instance seams that are trunk wherever they sit: the runtime config, the global signal bus, the shared effect interpreter and the one battle entry point.
- L108 `TRUNK_FAN_IN: int = 5` — A changed script this many others depend on is trunk by *measurement*, not by folder. Tools/review_diff.gd reads the fan-in off the generated map's `Used by` li…
- L109 `TIER_TRUNK: String = "trunk"`
- L110 `TIER_LEAF: String = "leaf"`
- L111 `RADIUS_HIGH: String = "high"`
- L112 `RADIUS_MEDIUM: String = "medium"`
- L113 `RADIUS_LOW: String = "low"`
- L119 `FEATURE_GATE_MARKERS: Array[String] = [` — Markers that show a change is behind a staged flag, which is what makes a leaf change safe to skim: the control path is untouched and the kill switch is one JSO…
- L127 `NON_SHIPPED_PREFIXES: Array[String] = [TEST_DIR, TOOLS_DIR]` — Paths that never ship in the game: a test suite or an offline tool. Nothing there can reach a player, so those files are neither trunk nor part of a script's *r…

Public API:
- L135-163 `static parse_diff(diff_text: String) -> Array[Dictionary]` — Parses a unified diff into one record per file: `{path, entries, added, removed, is_new, is_deleted}` where `entries` is an ordered list of `{kind, text, line}`…
- L167-180 `static hunk_start_line(header: String) -> int` — The new-file line number the hunk starts at: `@@ -3,7 +9,4 @@` -> 9.
- L187-216 `static review(diff_text: String, options: Dictionary = {}) -> Dictionary` — Reviews a diff and returns `{files, changed_paths, blocking, advisory, stats, blast_radius, trunk_paths, feature_gated}`. `options` accepts `strict: bool`, `kno…
- L220-222 `static has_findings(result: Dictionary) -> bool` — True when the report has anything a reviewer should look at.
- L226-227 `static blocking_count(result: Dictionary) -> int` — How many findings would fail the run.
- L232-233 `static exit_code(result: Dictionary) -> int` — 1 when the report would fail, 0 otherwise. Advisory findings never fail; only what `--strict` promoted (or a rule that is inherently blocking) does.
- L242-248 `static review_tier(path_value: String, trunk_files: PackedStringArray = PackedStringArray()) -> String` — The review tier of one changed path. `trunk` code is where a wrong line reaches every player (shared state, the core loops, the gates themselves); `leaf` code i…
- L254-258 `static is_non_shipped(path_value: String) -> bool` — True when a path never ships in the game (a test suite or an offline tool). Such a change cannot reach a player, so it is neither trunk nor part of another scri…
- L267-280 `static fan_in_from_map(page_text: String) -> int` — The *runtime* fan-in the generated map records for a script: how many of the entries on the `Used by:` line of `Docs/map/<path>.md` actually ship. Test suites a…

Private:
- L286-292 `_trunk_paths`
- L295-301 `_radius`
- L304-309 `_is_leaf_game_code`
- L312-322 `_feature_gated`
- L325-333 `_mentions_gate`
- L336-342 `_added_texts`
- L349-356 `_assertionless_findings`
- L359-372 `_file_assertionless`
- L382-397 `_body_asserts`
- L400-405 `_continues_body`
- L408-415 `_has_assertion`
- L424-430 `_rollout_findings`
- L433-447 `_unstaged_flags`
- L450-451 `_enables_flag`
- L454-462 `_rollout_after`
- L468-481 `_rollout_value`
- L484-488 `_dict`
- L491-499 `_start_file`
- L502-512 `_diff_path`
- L515-519 `_is_diff_header`
- L522-528 `_append_entry`
- L531-551 `_line_findings`
- L554-558 `_previous_line`
- L561-565 `_next_line`
- L571-577 `_comment_text`
- L581-592 `_comment_finding`
- L597-606 `_private_doc_finding`
- L609-621 `_ui_bypass_finding`
- L624-645 `_banned_finding`
- L651-657 `_code_part`
- L660-674 `_quoted_at`
- L682-694 `_todo_finding`
- L697-705 `_api_finding`
- L711-722 `_declared_function_name`
- L725-727 `_is_public_function`
- L730-735 `_risk_finding`
- L738-748 `_change_findings`
- L754-760 `_reviewable_lines`
- L763-769 `_needs_test`
- L772-778 `_line_totals`
- L781-797 `_stats`
- L800-811 `_area`
- L816-827 `_promote_strict`
- L830-839 `_finding`

Uses: CodeIndexParser
Used by: GDTest/DiffReviewTest.gd, Tools/DiffReviewFormatter.gd, Tools/review_diff.gd
Loads: res://

