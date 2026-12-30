<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/DiffReviewParser.gd` — `class_name DiffReviewParser` extends `RefCounted`

`863` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L57 `JUNK_COMMENT_PATTERN: String` — Comment shapes that always rot, mirrored from Tools/line_godot_slop.py (the gate) but reported on the exact added line: a divider banner, a file-path header, a…
- L61 `PRIVATE_DECLARATION_PREFIXES: Array[String] = [` — A `##` block that documents one of these is published nowhere: the generator drops a private function's doc (Tools/gen_code_index.gd, `_append_functions`), so t…
- L66 `BANNED_PATTERNS: Array[String] = [` — Banned patterns, mirrored from Tools/line_godot_slop.py but reported on the exact added line so the comment points at the spot. The lint gate remains the blocke…
- L75 `FRAME_PUMP_PATTERN: String = "await get_tree().process_frame"` — The one pattern the lint gate exempts in `GDTest/`: a test needs real frames to let containers lay out, so flagging it here would cry wolf on the tests that are…
- L81 `UI_BYPASS_PATTERN: String` — How a test fakes a UI interaction instead of performing one: emitting `pressed`, or calling `_gui_input` / `_on_*_gui_input` directly. Both skip the engine hit…
- L83 `CORE_NODE_TYPES: Array[String] = [` — Core/ is the pure-logic layer; a Node type there cannot be tested headlessly.
- L86 `MARKER_TODO: String = "TODO"`
- L87 `MARKER_FIXME: String = "FIXME"`
- L88 `ASSERT_PREFIX: String = "assert"`
- L89 `TEST_FUNCTION_PREFIX: String = "test_"`
- L90 `DOCS_DIR: String = "Docs/"`
- L91 `JSON_SUFFIX: String = ".json"`
- L92 `FEATURES_PATH: String = "Data/json/features.json"`
- L93 `ROLLOUT_KEY: String = "rollout_percent"`
- L94 `ENABLED_KEY: String = "\"enabled\""`
- L98 `CANARY_KEY: String = "\"canary\""` — The reason an entry gives for being staged on a share of runs. A flag ships to every run by default, so a share below ROLLOUT_FULL has to be argued for in the e…
- L101 `ROLLOUT_FULL: int = 100` — A rollout of every bucket needs no reason. A newly enabled flag that lands under 100 without a `canary` line is the case this rule exists for: most players neve…
- L105 `TRUNK_PREFIXES: Array[String]` — Areas whose change carries the most blast radius: shared state and the core loops, the managers that own the turn machine, and the CI pipeline the gates themsel…
- L108 `TRUNK_FILES: Array[String] = [` — Single-instance seams that are trunk wherever they sit: the runtime config, the global signal bus, the shared effect interpreter and the one battle entry point.
- L120 `TRUNK_FAN_IN: int = 5` — A changed script this many others depend on is trunk by *measurement*, not by folder. Tools/review_diff.gd reads the fan-in off the generated map's `Used by` li…
- L121 `TIER_TRUNK: String = "trunk"`
- L122 `TIER_LEAF: String = "leaf"`
- L123 `RADIUS_HIGH: String = "high"`
- L124 `RADIUS_MEDIUM: String = "medium"`
- L125 `RADIUS_LOW: String = "low"`
- L131 `FEATURE_GATE_MARKERS: Array[String] = [` — Markers that show a change is behind a staged flag, which is what makes a leaf change safe to skim: the control path is untouched and the kill switch is one JSO…
- L139 `NON_SHIPPED_PREFIXES: Array[String] = [TEST_DIR, TOOLS_DIR]` — Paths that never ship in the game: a test suite or an offline tool. Nothing there can reach a player, so those files are neither trunk nor part of a script's *r…
- L145 `VENDORED_PREFIX: String = "addons/"` — Vendored third-party code (`addons/`). It ships, so it is not "non-shipped", but its shape belongs to the upstream project: the compile, lint, index and archite…
- L146 `AREA_VENDORED: String = "vendored"`

Public API:
- L154-182 `static parse_diff(diff_text: String) -> Array[Dictionary]` — Parses a unified diff into one record per file: `{path, entries, added, removed, is_new, is_deleted}` where `entries` is an ordered list of `{kind, text, line}`…
- L186-199 `static hunk_start_line(header: String) -> int` — The new-file line number the hunk starts at: `@@ -3,7 +9,4 @@` -> 9.
- L206-241 `static review(diff_text: String, options: Dictionary = {}) -> Dictionary` — Reviews a diff and returns `{files, changed_paths, blocking, advisory, stats, blast_radius, trunk_paths, feature_gated}`. `options` accepts `strict: bool`, `kno…
- L245-247 `static has_findings(result: Dictionary) -> bool` — True when the report has anything a reviewer should look at.
- L251-252 `static blocking_count(result: Dictionary) -> int` — How many findings would fail the run.
- L257-258 `static exit_code(result: Dictionary) -> int` — 1 when the report would fail, 0 otherwise. Advisory findings never fail; only what `--strict` promoted (or a rule that is inherently blocking) does.
- L267-273 `static review_tier(path_value: String, trunk_files: PackedStringArray = PackedStringArray()) -> String` — The review tier of one changed path. `trunk` code is where a wrong line reaches every player (shared state, the core loops, the gates themselves); `leaf` code i…
- L279-283 `static is_non_shipped(path_value: String) -> bool` — True when a path never ships in the game (a test suite or an offline tool). Such a change cannot reach a player, so it is neither trunk nor part of another scri…
- L292-305 `static fan_in_from_map(page_text: String) -> int` — The *runtime* fan-in the generated map records for a script: how many of the entries on the `Used by:` line of `Docs/map/<path>.md` actually ship. Test suites a…
- L314-315 `static reversibility(files: Array[Dictionary]) -> Dictionary` — Classifies a change as a one-way door (it takes effect outside the repo, so a revert does not undo it) or a two-way door (a revert or a flag flip restores the o…

Private:
- L321-327 `_trunk_paths`
- L330-336 `_radius`
- L339-346 `_is_leaf_game_code`
- L349-359 `_feature_gated`
- L362-370 `_mentions_gate`
- L373-379 `_added_texts`
- L382-389 `_one_way_findings`
- L392-399 `_assertionless_findings`
- L402-415 `_file_assertionless`
- L418-434 `_body_asserts`
- L437-442 `_continues_body`
- L445-452 `_has_assertion`
- L455-461 `_rollout_findings`
- L464-481 `_unstaged_flags`
- L484-485 `_enables_flag`
- L488-499 `_flag_declaration`
- L502-515 `_rollout_value`
- L518-522 `_dict`
- L525-533 `_start_file`
- L536-546 `_diff_path`
- L549-553 `_is_diff_header`
- L556-562 `_append_entry`
- L565-587 `_line_findings`
- L590-597 `_previous_surviving_line`
- L600-604 `_next_line`
- L608-614 `_comment_text`
- L617-628 `_comment_finding`
- L631-640 `_private_doc_finding`
- L643-655 `_ui_bypass_finding`
- L658-676 `_banned_finding`
- L679-685 `_code_part`
- L688-702 `_quoted_at`
- L705-717 `_todo_finding`
- L720-726 `_api_finding`
- L729-740 `_declared_function_name`
- L743-745 `_is_public_function`
- L748-753 `_risk_finding`
- L756-769 `_change_findings`
- L772-779 `_reviewable_lines`
- L782-788 `_needs_test`
- L791-797 `_line_totals`
- L800-817 `_stats`
- L820-833 `_area`
- L836-847 `_promote_strict`
- L850-859 `_finding`

Uses: CodeIndexParser, OneWayDoorClassifier, ShallowSliceRule, TrivialAssertionRule, WeakenedAssertionRule
Used by: GDTest/DiffReviewAssertionTest.gd, GDTest/DiffReviewCommentTest.gd, GDTest/DiffReviewOwnerSummaryTest.gd, GDTest/DiffReviewScopeTest.gd, GDTest/DiffReviewSliceTest.gd, GDTest/DiffReviewTautologyTest.gd, GDTest/DiffReviewTest.gd, GDTest/OneWayDoorReviewTest.gd, Tools/DiffReviewFormatter.gd, Tools/review_diff.gd
Loads: res://

