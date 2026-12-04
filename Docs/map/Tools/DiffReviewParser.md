<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/DiffReviewParser.gd` — `class_name DiffReviewParser` extends `RefCounted`

`856` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L93 `CANARY_KEY: String = "\"canary\""` — The reason an entry gives for being staged on a share of runs. A flag ships to every run by default, so a share below ROLLOUT_FULL has to be argued for in the e…
- L96 `ROLLOUT_FULL: int = 100` — A rollout of every bucket needs no reason. A newly enabled flag that lands under 100 without a `canary` line is the case this rule exists for: most players neve…
- L100 `TRUNK_PREFIXES: Array[String]` — Areas whose change carries the most blast radius: shared state and the core loops, the managers that own the turn machine, and the CI pipeline the gates themsel…
- L103 `TRUNK_FILES: Array[String] = [` — Single-instance seams that are trunk wherever they sit: the runtime config, the global signal bus, the shared effect interpreter and the one battle entry point.
- L115 `TRUNK_FAN_IN: int = 5` — A changed script this many others depend on is trunk by *measurement*, not by folder. Tools/review_diff.gd reads the fan-in off the generated map's `Used by` li…
- L116 `TIER_TRUNK: String = "trunk"`
- L117 `TIER_LEAF: String = "leaf"`
- L118 `RADIUS_HIGH: String = "high"`
- L119 `RADIUS_MEDIUM: String = "medium"`
- L120 `RADIUS_LOW: String = "low"`
- L126 `FEATURE_GATE_MARKERS: Array[String] = [` — Markers that show a change is behind a staged flag, which is what makes a leaf change safe to skim: the control path is untouched and the kill switch is one JSO…
- L134 `NON_SHIPPED_PREFIXES: Array[String] = [TEST_DIR, TOOLS_DIR]` — Paths that never ship in the game: a test suite or an offline tool. Nothing there can reach a player, so those files are neither trunk nor part of a script's *r…

Public API:
- L142-170 `static parse_diff(diff_text: String) -> Array[Dictionary]` — Parses a unified diff into one record per file: `{path, entries, added, removed, is_new, is_deleted}` where `entries` is an ordered list of `{kind, text, line}`…
- L174-187 `static hunk_start_line(header: String) -> int` — The new-file line number the hunk starts at: `@@ -3,7 +9,4 @@` -> 9.
- L194-223 `static review(diff_text: String, options: Dictionary = {}) -> Dictionary` — Reviews a diff and returns `{files, changed_paths, blocking, advisory, stats, blast_radius, trunk_paths, feature_gated}`. `options` accepts `strict: bool`, `kno…
- L227-229 `static has_findings(result: Dictionary) -> bool` — True when the report has anything a reviewer should look at.
- L233-234 `static blocking_count(result: Dictionary) -> int` — How many findings would fail the run.
- L239-240 `static exit_code(result: Dictionary) -> int` — 1 when the report would fail, 0 otherwise. Advisory findings never fail; only what `--strict` promoted (or a rule that is inherently blocking) does.
- L249-255 `static review_tier(path_value: String, trunk_files: PackedStringArray = PackedStringArray()) -> String` — The review tier of one changed path. `trunk` code is where a wrong line reaches every player (shared state, the core loops, the gates themselves); `leaf` code i…
- L261-265 `static is_non_shipped(path_value: String) -> bool` — True when a path never ships in the game (a test suite or an offline tool). Such a change cannot reach a player, so it is neither trunk nor part of another scri…
- L274-287 `static fan_in_from_map(page_text: String) -> int` — The *runtime* fan-in the generated map records for a script: how many of the entries on the `Used by:` line of `Docs/map/<path>.md` actually ship. Test suites a…

Private:
- L293-299 `_trunk_paths`
- L302-308 `_radius`
- L311-316 `_is_leaf_game_code`
- L319-329 `_feature_gated`
- L332-340 `_mentions_gate`
- L343-349 `_added_texts`
- L356-363 `_assertionless_findings`
- L366-379 `_file_assertionless`
- L389-404 `_body_asserts`
- L407-412 `_continues_body`
- L415-422 `_has_assertion`
- L430-436 `_rollout_findings`
- L439-456 `_unstaged_flags`
- L459-460 `_enables_flag`
- L464-475 `_flag_declaration`
- L481-494 `_rollout_value`
- L497-501 `_dict`
- L504-512 `_start_file`
- L515-525 `_diff_path`
- L528-532 `_is_diff_header`
- L535-541 `_append_entry`
- L544-564 `_line_findings`
- L567-571 `_previous_line`
- L574-578 `_next_line`
- L584-590 `_comment_text`
- L594-605 `_comment_finding`
- L610-619 `_private_doc_finding`
- L622-634 `_ui_bypass_finding`
- L637-658 `_banned_finding`
- L664-670 `_code_part`
- L673-687 `_quoted_at`
- L695-707 `_todo_finding`
- L710-718 `_api_finding`
- L724-735 `_declared_function_name`
- L738-740 `_is_public_function`
- L743-748 `_risk_finding`
- L751-761 `_change_findings`
- L767-773 `_reviewable_lines`
- L776-782 `_needs_test`
- L785-791 `_line_totals`
- L794-810 `_stats`
- L813-824 `_area`
- L829-840 `_promote_strict`
- L843-852 `_finding`

Uses: CodeIndexParser
Used by: GDTest/DiffReviewTest.gd, Tools/DiffReviewFormatter.gd, Tools/review_diff.gd
Loads: res://

