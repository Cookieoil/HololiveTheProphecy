<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/DiffReviewParser.gd` — `class_name DiffReviewParser` extends `RefCounted`

`862` lines · [back to the map](../../CODEBASE_MAP.md)

> Pure review layer behind Tools/review_diff.gd. Every function takes a unified diff as text and returns plain Dictionaries: no file system access, no git, no pri…

Sections: Constants · Public Methods · Private Methods

Constants:
- L26 `TEST_DIR: String = "GDTest/"`
- L27 `TOOLS_DIR: String = "Tools/"`
- L28 `CORE_DIR: String = "Core/"`
- L29 `DATA_DIR: String = "Data/"`
- L30 `SCRIPT_SUFFIX: String = ".gd"`
- L31 `SCENE_SUFFIX: String = ".tscn"`
- L33 `MAX_CHANGED_LINES: int = 400` — A diff this large cannot be reviewed properly in one pass; split it.
- L35 `MAX_CHANGED_LINES_HARD: int = 5000` — A diff past this many changed lines is refused under `--strict`; split the change instead.
- L42 `STRICT_RULES: Array[String] = [` — Rules that `--strict` turns into failures. `untested_change` is deliberately not here: this repo names suites by behaviour (GDTest/TelemetryTest.gd covers GameM…
- L56 `JUNK_COMMENT_PATTERN: String` — Comment shapes that always rot, mirrored from Tools/line_godot_slop.py (the gate) but reported on the exact added line: a divider banner, a file-path header, a…
- L60 `PRIVATE_DECLARATION_PREFIXES: Array[String] = [` — A `##` block that documents one of these is published nowhere: the generator drops a private function's doc (Tools/gen_code_index.gd, `_append_functions`), so t…
- L65 `BANNED_PATTERNS: Array[String] = [` — Banned patterns, mirrored from Tools/line_godot_slop.py but reported on the exact added line so the comment points at the spot. The lint gate remains the blocke…
- L74 `FRAME_PUMP_PATTERN: String = "await get_tree().process_frame"` — The one pattern the lint gate exempts in `GDTest/`: a test needs real frames to let containers lay out, so flagging it here would cry wolf on the tests that are…
- L80 `UI_BYPASS_PATTERN: String` — How a test fakes a UI interaction instead of performing one: emitting `pressed`, or calling `_gui_input` / `_on_*_gui_input` directly. Both skip the engine hit…
- L82 `CORE_NODE_TYPES: Array[String] = [` — Core/ is the pure-logic layer; a Node type there cannot be tested headlessly.
- L85 `MARKER_TODO: String = "TODO"`
- L86 `MARKER_FIXME: String = "FIXME"`
- L87 `ASSERT_PREFIX: String = "assert"`
- L88 `TEST_FUNCTION_PREFIX: String = "test_"`
- L89 `DOCS_DIR: String = "Docs/"`
- L90 `JSON_SUFFIX: String = ".json"`
- L91 `FEATURES_PATH: String = "Data/json/features.json"`
- L92 `ROLLOUT_KEY: String = "rollout_percent"`
- L93 `ENABLED_KEY: String = "\"enabled\""`
- L97 `CANARY_KEY: String = "\"canary\""` — The reason an entry gives for being staged on a share of runs. A flag ships to every run by default, so a share below ROLLOUT_FULL has to be argued for in the e…
- L100 `ROLLOUT_FULL: int = 100` — A rollout of every bucket needs no reason. A newly enabled flag that lands under 100 without a `canary` line is the case this rule exists for: most players neve…
- L104 `TRUNK_PREFIXES: Array[String]` — Areas whose change carries the most blast radius: shared state and the core loops, the managers that own the turn machine, and the CI pipeline the gates themsel…
- L107 `TRUNK_FILES: Array[String] = [` — Single-instance seams that are trunk wherever they sit: the runtime config, the global signal bus, the shared effect interpreter and the one battle entry point.
- L119 `TRUNK_FAN_IN: int = 5` — A changed script this many others depend on is trunk by *measurement*, not by folder. Tools/review_diff.gd reads the fan-in off the generated map's `Used by` li…
- L120 `TIER_TRUNK: String = "trunk"`
- L121 `TIER_LEAF: String = "leaf"`
- L122 `RADIUS_HIGH: String = "high"`
- L123 `RADIUS_MEDIUM: String = "medium"`
- L124 `RADIUS_LOW: String = "low"`
- L130 `FEATURE_GATE_MARKERS: Array[String] = [` — Markers that show a change is behind a staged flag, which is what makes a leaf change safe to skim: the control path is untouched and the kill switch is one JSO…
- L138 `NON_SHIPPED_PREFIXES: Array[String] = [TEST_DIR, TOOLS_DIR]` — Paths that never ship in the game: a test suite or an offline tool. Nothing there can reach a player, so those files are neither trunk nor part of a script's *r…
- L144 `VENDORED_PREFIX: String = "addons/"` — Vendored third-party code (`addons/`). It ships, so it is not "non-shipped", but its shape belongs to the upstream project: the compile, lint, index and archite…
- L145 `AREA_VENDORED: String = "vendored"`

Public API:
- L153-181 `static parse_diff(diff_text: String) -> Array[Dictionary]` — Parses a unified diff into one record per file: `{path, entries, added, removed, is_new, is_deleted}` where `entries` is an ordered list of `{kind, text, line}`…
- L185-198 `static hunk_start_line(header: String) -> int` — The new-file line number the hunk starts at: `@@ -3,7 +9,4 @@` -> 9.
- L205-240 `static review(diff_text: String, options: Dictionary = {}) -> Dictionary` — Reviews a diff and returns `{files, changed_paths, blocking, advisory, stats, blast_radius, trunk_paths, feature_gated}`. `options` accepts `strict: bool`, `kno…
- L244-246 `static has_findings(result: Dictionary) -> bool` — True when the report has anything a reviewer should look at.
- L250-251 `static blocking_count(result: Dictionary) -> int` — How many findings would fail the run.
- L256-257 `static exit_code(result: Dictionary) -> int` — 1 when the report would fail, 0 otherwise. Advisory findings never fail; only what `--strict` promoted (or a rule that is inherently blocking) does.
- L266-272 `static review_tier(path_value: String, trunk_files: PackedStringArray = PackedStringArray()) -> String` — The review tier of one changed path. `trunk` code is where a wrong line reaches every player (shared state, the core loops, the gates themselves); `leaf` code i…
- L278-282 `static is_non_shipped(path_value: String) -> bool` — True when a path never ships in the game (a test suite or an offline tool). Such a change cannot reach a player, so it is neither trunk nor part of another scri…
- L291-304 `static fan_in_from_map(page_text: String) -> int` — The *runtime* fan-in the generated map records for a script: how many of the entries on the `Used by:` line of `Docs/map/<path>.md` actually ship. Test suites a…
- L313-314 `static reversibility(files: Array[Dictionary]) -> Dictionary` — Classifies a change as a one-way door (it takes effect outside the repo, so a revert does not undo it) or a two-way door (a revert or a flag flip restores the o…

Private:
- L320-326 `_trunk_paths`
- L329-335 `_radius`
- L338-345 `_is_leaf_game_code`
- L348-358 `_feature_gated`
- L361-369 `_mentions_gate`
- L372-378 `_added_texts`
- L381-388 `_one_way_findings`
- L391-398 `_assertionless_findings`
- L401-414 `_file_assertionless`
- L417-433 `_body_asserts`
- L436-441 `_continues_body`
- L444-451 `_has_assertion`
- L454-460 `_rollout_findings`
- L463-480 `_unstaged_flags`
- L483-484 `_enables_flag`
- L487-498 `_flag_declaration`
- L501-514 `_rollout_value`
- L517-521 `_dict`
- L524-532 `_start_file`
- L535-545 `_diff_path`
- L548-552 `_is_diff_header`
- L555-561 `_append_entry`
- L564-586 `_line_findings`
- L589-596 `_previous_surviving_line`
- L599-603 `_next_line`
- L607-613 `_comment_text`
- L616-627 `_comment_finding`
- L630-639 `_private_doc_finding`
- L642-654 `_ui_bypass_finding`
- L657-675 `_banned_finding`
- L678-684 `_code_part`
- L687-701 `_quoted_at`
- L704-716 `_todo_finding`
- L719-725 `_api_finding`
- L728-739 `_declared_function_name`
- L742-744 `_is_public_function`
- L747-752 `_risk_finding`
- L755-768 `_change_findings`
- L771-778 `_reviewable_lines`
- L781-787 `_needs_test`
- L790-796 `_line_totals`
- L799-816 `_stats`
- L819-832 `_area`
- L835-846 `_promote_strict`
- L849-858 `_finding`

Uses: CodeIndexParser, OneWayDoorClassifier, ShallowSliceRule, TrivialAssertionRule, WeakenedAssertionRule
Used by: GDTest/DiffReviewAssertionTest.gd, GDTest/DiffReviewCommentTest.gd, GDTest/DiffReviewOwnerSummaryTest.gd, GDTest/DiffReviewScopeTest.gd, GDTest/DiffReviewSliceTest.gd, GDTest/DiffReviewTautologyTest.gd, GDTest/DiffReviewTest.gd, GDTest/OneWayDoorReviewTest.gd, Tools/DiffReviewFormatter.gd, Tools/review_diff.gd
Loads: res://

