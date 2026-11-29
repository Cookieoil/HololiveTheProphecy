<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/DiffReviewParser.gd` — `class_name DiffReviewParser` extends `RefCounted`

`847` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L76 `UI_BYPASS_PATTERN: String` — How a test fakes a UI interaction instead of performing one: emitting a button's `pressed` signal, or calling a widget's `_gui_input` / `_on_*_gui_input` handle…
- L78 `CORE_NODE_TYPES: Array[String] = [` — Core/ is the pure-logic layer; a Node type there cannot be tested headlessly.
- L81 `MARKER_TODO: String = "TODO"`
- L82 `MARKER_FIXME: String = "FIXME"`
- L83 `ASSERT_PREFIX: String = "assert"`
- L84 `TEST_FUNCTION_PREFIX: String = "test_"`
- L85 `DOCS_DIR: String = "Docs/"`
- L86 `JSON_SUFFIX: String = ".json"`
- L87 `FEATURES_PATH: String = "Data/json/features.json"`
- L88 `ROLLOUT_KEY: String = "rollout_percent"`
- L89 `ENABLED_KEY: String = "\"enabled\""`
- L93 `ROLLOUT_FULL: int = 100` — A rollout of every bucket is not a canary: a newly enabled flag that lands already at 100 (or with no `rollout_percent` at all, which means 100) skips the stage…
- L97 `TRUNK_PREFIXES: Array[String]` — Areas whose change carries the most blast radius: shared state and the core loops, the managers that own the turn machine, and the CI pipeline the gates themsel…
- L100 `TRUNK_FILES: Array[String] = [` — Single-instance seams that are trunk wherever they sit: the runtime config, the global signal bus, the shared effect interpreter and the one battle entry point.
- L112 `TRUNK_FAN_IN: int = 5` — A changed script this many others depend on is trunk by *measurement*, not by folder. Tools/review_diff.gd reads the fan-in off the generated map's `Used by` li…
- L113 `TIER_TRUNK: String = "trunk"`
- L114 `TIER_LEAF: String = "leaf"`
- L115 `RADIUS_HIGH: String = "high"`
- L116 `RADIUS_MEDIUM: String = "medium"`
- L117 `RADIUS_LOW: String = "low"`
- L123 `FEATURE_GATE_MARKERS: Array[String] = [` — Markers that show a change is behind a staged flag, which is what makes a leaf change safe to skim: the control path is untouched and the kill switch is one JSO…
- L131 `NON_SHIPPED_PREFIXES: Array[String] = [TEST_DIR, TOOLS_DIR]` — Paths that never ship in the game: a test suite or an offline tool. Nothing there can reach a player, so those files are neither trunk nor part of a script's *r…

Public API:
- L139-167 `static parse_diff(diff_text: String) -> Array[Dictionary]` — Parses a unified diff into one record per file: `{path, entries, added, removed, is_new, is_deleted}` where `entries` is an ordered list of `{kind, text, line}`…
- L171-184 `static hunk_start_line(header: String) -> int` — The new-file line number the hunk starts at: `@@ -3,7 +9,4 @@` -> 9.
- L191-220 `static review(diff_text: String, options: Dictionary = {}) -> Dictionary` — Reviews a diff and returns `{files, changed_paths, blocking, advisory, stats, blast_radius, trunk_paths, feature_gated}`. `options` accepts `strict: bool`, `kno…
- L224-226 `static has_findings(result: Dictionary) -> bool` — True when the report has anything a reviewer should look at.
- L230-231 `static blocking_count(result: Dictionary) -> int` — How many findings would fail the run.
- L236-237 `static exit_code(result: Dictionary) -> int` — 1 when the report would fail, 0 otherwise. Advisory findings never fail; only what `--strict` promoted (or a rule that is inherently blocking) does.
- L246-252 `static review_tier(path_value: String, trunk_files: PackedStringArray = PackedStringArray()) -> String` — The review tier of one changed path. `trunk` code is where a wrong line reaches every player (shared state, the core loops, the gates themselves); `leaf` code i…
- L258-262 `static is_non_shipped(path_value: String) -> bool` — True when a path never ships in the game (a test suite or an offline tool). Such a change cannot reach a player, so it is neither trunk nor part of another scri…
- L271-284 `static fan_in_from_map(page_text: String) -> int` — The *runtime* fan-in the generated map records for a script: how many of the entries on the `Used by:` line of `Docs/map/<path>.md` actually ship. Test suites a…

Private:
- L290-296 `_trunk_paths`
- L299-305 `_radius`
- L308-313 `_is_leaf_game_code`
- L316-326 `_feature_gated`
- L329-337 `_mentions_gate`
- L340-346 `_added_texts`
- L353-360 `_assertionless_findings`
- L363-376 `_file_assertionless`
- L386-401 `_body_asserts`
- L404-409 `_continues_body`
- L412-419 `_has_assertion`
- L428-434 `_rollout_findings`
- L437-451 `_unstaged_flags`
- L454-455 `_enables_flag`
- L458-466 `_rollout_after`
- L472-485 `_rollout_value`
- L488-492 `_dict`
- L495-503 `_start_file`
- L506-516 `_diff_path`
- L519-523 `_is_diff_header`
- L526-532 `_append_entry`
- L535-555 `_line_findings`
- L558-562 `_previous_line`
- L565-569 `_next_line`
- L575-581 `_comment_text`
- L585-596 `_comment_finding`
- L601-610 `_private_doc_finding`
- L613-625 `_ui_bypass_finding`
- L628-649 `_banned_finding`
- L655-661 `_code_part`
- L664-678 `_quoted_at`
- L686-698 `_todo_finding`
- L701-709 `_api_finding`
- L715-726 `_declared_function_name`
- L729-731 `_is_public_function`
- L734-739 `_risk_finding`
- L742-752 `_change_findings`
- L758-764 `_reviewable_lines`
- L767-773 `_needs_test`
- L776-782 `_line_totals`
- L785-801 `_stats`
- L804-815 `_area`
- L820-831 `_promote_strict`
- L834-843 `_finding`

Uses: CodeIndexParser
Used by: GDTest/DiffReviewTest.gd, Tools/DiffReviewFormatter.gd, Tools/review_diff.gd
Loads: res://

