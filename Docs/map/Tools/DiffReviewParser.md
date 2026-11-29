<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/DiffReviewParser.gd` — `class_name DiffReviewParser` extends `RefCounted`

`813` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L62 `CORE_NODE_TYPES: Array[String] = [` — Core/ is the pure-logic layer; a Node type there cannot be tested headlessly.
- L65 `MARKER_TODO: String = "TODO"`
- L66 `MARKER_FIXME: String = "FIXME"`
- L67 `ASSERT_PREFIX: String = "assert"`
- L68 `TEST_FUNCTION_PREFIX: String = "test_"`
- L69 `DOCS_DIR: String = "Docs/"`
- L70 `JSON_SUFFIX: String = ".json"`
- L71 `FEATURES_PATH: String = "Data/json/features.json"`
- L72 `ROLLOUT_KEY: String = "rollout_percent"`
- L73 `ENABLED_KEY: String = "\"enabled\""`
- L77 `ROLLOUT_FULL: int = 100` — A rollout of every bucket is not a canary: a newly enabled flag that lands already at 100 (or with no `rollout_percent` at all, which means 100) skips the stage…
- L81 `TRUNK_PREFIXES: Array[String]` — Areas whose change carries the most blast radius: shared state and the core loops, the managers that own the turn machine, and the CI pipeline the gates themsel…
- L84 `TRUNK_FILES: Array[String] = [` — Single-instance seams that are trunk wherever they sit: the runtime config, the global signal bus, the shared effect interpreter and the one battle entry point.
- L96 `TRUNK_FAN_IN: int = 5` — A changed script this many others depend on is trunk by *measurement*, not by folder. Tools/review_diff.gd reads the fan-in off the generated map's `Used by` li…
- L97 `TIER_TRUNK: String = "trunk"`
- L98 `TIER_LEAF: String = "leaf"`
- L99 `RADIUS_HIGH: String = "high"`
- L100 `RADIUS_MEDIUM: String = "medium"`
- L101 `RADIUS_LOW: String = "low"`
- L107 `FEATURE_GATE_MARKERS: Array[String] = [` — Markers that show a change is behind a staged flag, which is what makes a leaf change safe to skim: the control path is untouched and the kill switch is one JSO…
- L115 `NON_SHIPPED_PREFIXES: Array[String] = [TEST_DIR, TOOLS_DIR]` — Paths that never ship in the game: a test suite or an offline tool. Nothing there can reach a player, so those files are neither trunk nor part of a script's *r…

Public API:
- L123-151 `static parse_diff(diff_text: String) -> Array[Dictionary]` — Parses a unified diff into one record per file: `{path, entries, added, removed, is_new, is_deleted}` where `entries` is an ordered list of `{kind, text, line}`…
- L155-168 `static hunk_start_line(header: String) -> int` — The new-file line number the hunk starts at: `@@ -3,7 +9,4 @@` -> 9.
- L175-204 `static review(diff_text: String, options: Dictionary = {}) -> Dictionary` — Reviews a diff and returns `{files, changed_paths, blocking, advisory, stats, blast_radius, trunk_paths, feature_gated}`. `options` accepts `strict: bool`, `kno…
- L208-210 `static has_findings(result: Dictionary) -> bool` — True when the report has anything a reviewer should look at.
- L214-215 `static blocking_count(result: Dictionary) -> int` — How many findings would fail the run.
- L220-221 `static exit_code(result: Dictionary) -> int` — 1 when the report would fail, 0 otherwise. Advisory findings never fail; only what `--strict` promoted (or a rule that is inherently blocking) does.
- L230-236 `static review_tier(path_value: String, trunk_files: PackedStringArray = PackedStringArray()) -> String` — The review tier of one changed path. `trunk` code is where a wrong line reaches every player (shared state, the core loops, the gates themselves); `leaf` code i…
- L242-246 `static is_non_shipped(path_value: String) -> bool` — True when a path never ships in the game (a test suite or an offline tool). Such a change cannot reach a player, so it is neither trunk nor part of another scri…
- L255-268 `static fan_in_from_map(page_text: String) -> int` — The *runtime* fan-in the generated map records for a script: how many of the entries on the `Used by:` line of `Docs/map/<path>.md` actually ship. Test suites a…

Private:
- L274-280 `_trunk_paths`
- L283-289 `_radius`
- L292-297 `_is_leaf_game_code`
- L300-310 `_feature_gated`
- L313-321 `_mentions_gate`
- L324-330 `_added_texts`
- L337-344 `_assertionless_findings`
- L347-360 `_file_assertionless`
- L370-385 `_body_asserts`
- L388-393 `_continues_body`
- L396-403 `_has_assertion`
- L412-418 `_rollout_findings`
- L421-435 `_unstaged_flags`
- L438-439 `_enables_flag`
- L442-450 `_rollout_after`
- L456-469 `_rollout_value`
- L472-476 `_dict`
- L479-487 `_start_file`
- L490-500 `_diff_path`
- L503-507 `_is_diff_header`
- L510-516 `_append_entry`
- L519-538 `_line_findings`
- L541-545 `_previous_line`
- L548-552 `_next_line`
- L558-564 `_comment_text`
- L568-579 `_comment_finding`
- L584-593 `_private_doc_finding`
- L596-615 `_banned_finding`
- L621-627 `_code_part`
- L630-644 `_quoted_at`
- L652-664 `_todo_finding`
- L667-675 `_api_finding`
- L681-692 `_declared_function_name`
- L695-697 `_is_public_function`
- L700-705 `_risk_finding`
- L708-718 `_change_findings`
- L724-730 `_reviewable_lines`
- L733-739 `_needs_test`
- L742-748 `_line_totals`
- L751-767 `_stats`
- L770-781 `_area`
- L786-797 `_promote_strict`
- L800-809 `_finding`

Uses: CodeIndexParser
Used by: GDTest/DiffReviewTest.gd, Tools/DiffReviewFormatter.gd, Tools/review_diff.gd
Loads: res://

