<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/DiffReviewParser.gd` — `class_name DiffReviewParser` extends `RefCounted`

`856` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L40 `STRICT_RULES: Array[String] = [` — Rules that `--strict` turns into failures. `untested_change` is deliberately not here: this repo names suites by behaviour (GDTest/TelemetryTest.gd covers GameM…
- L53 `JUNK_COMMENT_PATTERN: String` — Comment shapes that always rot, mirrored from Tools/line_godot_slop.py (the gate) but reported on the exact added line: a divider banner, a file-path header, a…
- L57 `PRIVATE_DECLARATION_PREFIXES: Array[String] = [` — A `##` block that documents one of these is published nowhere: the generator drops a private function's doc (Tools/gen_code_index.gd, `_append_functions`), so t…
- L62 `BANNED_PATTERNS: Array[String] = [` — Banned patterns, mirrored from Tools/line_godot_slop.py but reported on the exact added line so the comment points at the spot. The lint gate remains the blocke…
- L71 `FRAME_PUMP_PATTERN: String = "await get_tree().process_frame"` — The one pattern the lint gate exempts in `GDTest/`: a test needs real frames to let containers lay out, so flagging it here would cry wolf on the tests that are…
- L77 `UI_BYPASS_PATTERN: String` — How a test fakes a UI interaction instead of performing one: emitting `pressed`, or calling `_gui_input` / `_on_*_gui_input` directly. Both skip the engine hit…
- L79 `CORE_NODE_TYPES: Array[String] = [` — Core/ is the pure-logic layer; a Node type there cannot be tested headlessly.
- L82 `MARKER_TODO: String = "TODO"`
- L83 `MARKER_FIXME: String = "FIXME"`
- L84 `ASSERT_PREFIX: String = "assert"`
- L85 `TEST_FUNCTION_PREFIX: String = "test_"`
- L86 `DOCS_DIR: String = "Docs/"`
- L87 `JSON_SUFFIX: String = ".json"`
- L88 `FEATURES_PATH: String = "Data/json/features.json"`
- L89 `ROLLOUT_KEY: String = "rollout_percent"`
- L90 `ENABLED_KEY: String = "\"enabled\""`
- L94 `CANARY_KEY: String = "\"canary\""` — The reason an entry gives for being staged on a share of runs. A flag ships to every run by default, so a share below ROLLOUT_FULL has to be argued for in the e…
- L97 `ROLLOUT_FULL: int = 100` — A rollout of every bucket needs no reason. A newly enabled flag that lands under 100 without a `canary` line is the case this rule exists for: most players neve…
- L101 `TRUNK_PREFIXES: Array[String]` — Areas whose change carries the most blast radius: shared state and the core loops, the managers that own the turn machine, and the CI pipeline the gates themsel…
- L104 `TRUNK_FILES: Array[String] = [` — Single-instance seams that are trunk wherever they sit: the runtime config, the global signal bus, the shared effect interpreter and the one battle entry point.
- L116 `TRUNK_FAN_IN: int = 5` — A changed script this many others depend on is trunk by *measurement*, not by folder. Tools/review_diff.gd reads the fan-in off the generated map's `Used by` li…
- L117 `TIER_TRUNK: String = "trunk"`
- L118 `TIER_LEAF: String = "leaf"`
- L119 `RADIUS_HIGH: String = "high"`
- L120 `RADIUS_MEDIUM: String = "medium"`
- L121 `RADIUS_LOW: String = "low"`
- L127 `FEATURE_GATE_MARKERS: Array[String] = [` — Markers that show a change is behind a staged flag, which is what makes a leaf change safe to skim: the control path is untouched and the kill switch is one JSO…
- L135 `NON_SHIPPED_PREFIXES: Array[String] = [TEST_DIR, TOOLS_DIR]` — Paths that never ship in the game: a test suite or an offline tool. Nothing there can reach a player, so those files are neither trunk nor part of a script's *r…
- L141 `VENDORED_PREFIX: String = "addons/"` — Vendored third-party code (`addons/`). It ships, so it is not "non-shipped", but its shape belongs to the upstream project: the compile, lint, index and archite…
- L142 `AREA_VENDORED: String = "vendored"`

Public API:
- L150-178 `static parse_diff(diff_text: String) -> Array[Dictionary]` — Parses a unified diff into one record per file: `{path, entries, added, removed, is_new, is_deleted}` where `entries` is an ordered list of `{kind, text, line}`…
- L182-195 `static hunk_start_line(header: String) -> int` — The new-file line number the hunk starts at: `@@ -3,7 +9,4 @@` -> 9.
- L202-237 `static review(diff_text: String, options: Dictionary = {}) -> Dictionary` — Reviews a diff and returns `{files, changed_paths, blocking, advisory, stats, blast_radius, trunk_paths, feature_gated}`. `options` accepts `strict: bool`, `kno…
- L241-243 `static has_findings(result: Dictionary) -> bool` — True when the report has anything a reviewer should look at.
- L247-248 `static blocking_count(result: Dictionary) -> int` — How many findings would fail the run.
- L253-254 `static exit_code(result: Dictionary) -> int` — 1 when the report would fail, 0 otherwise. Advisory findings never fail; only what `--strict` promoted (or a rule that is inherently blocking) does.
- L263-269 `static review_tier(path_value: String, trunk_files: PackedStringArray = PackedStringArray()) -> String` — The review tier of one changed path. `trunk` code is where a wrong line reaches every player (shared state, the core loops, the gates themselves); `leaf` code i…
- L275-279 `static is_non_shipped(path_value: String) -> bool` — True when a path never ships in the game (a test suite or an offline tool). Such a change cannot reach a player, so it is neither trunk nor part of another scri…
- L288-301 `static fan_in_from_map(page_text: String) -> int` — The *runtime* fan-in the generated map records for a script: how many of the entries on the `Used by:` line of `Docs/map/<path>.md` actually ship. Test suites a…
- L310-311 `static reversibility(files: Array[Dictionary]) -> Dictionary` — Classifies a change as a one-way door (it takes effect outside the repo, so a revert does not undo it) or a two-way door (a revert or a flag flip restores the o…

Private:
- L317-323 `_trunk_paths`
- L326-332 `_radius`
- L335-342 `_is_leaf_game_code`
- L345-355 `_feature_gated`
- L358-366 `_mentions_gate`
- L369-375 `_added_texts`
- L378-385 `_one_way_findings`
- L388-395 `_assertionless_findings`
- L398-411 `_file_assertionless`
- L414-430 `_body_asserts`
- L433-438 `_continues_body`
- L441-448 `_has_assertion`
- L451-457 `_rollout_findings`
- L460-477 `_unstaged_flags`
- L480-481 `_enables_flag`
- L484-495 `_flag_declaration`
- L498-511 `_rollout_value`
- L514-518 `_dict`
- L521-529 `_start_file`
- L532-542 `_diff_path`
- L545-549 `_is_diff_header`
- L552-558 `_append_entry`
- L561-583 `_line_findings`
- L586-593 `_previous_surviving_line`
- L596-600 `_next_line`
- L604-610 `_comment_text`
- L613-624 `_comment_finding`
- L627-636 `_private_doc_finding`
- L639-651 `_ui_bypass_finding`
- L654-672 `_banned_finding`
- L675-681 `_code_part`
- L684-698 `_quoted_at`
- L701-713 `_todo_finding`
- L716-722 `_api_finding`
- L725-736 `_declared_function_name`
- L739-741 `_is_public_function`
- L744-749 `_risk_finding`
- L752-762 `_change_findings`
- L765-772 `_reviewable_lines`
- L775-781 `_needs_test`
- L784-790 `_line_totals`
- L793-810 `_stats`
- L813-826 `_area`
- L829-840 `_promote_strict`
- L843-852 `_finding`

Uses: CodeIndexParser, OneWayDoorClassifier, ShallowSliceRule, TrivialAssertionRule, WeakenedAssertionRule
Used by: GDTest/DiffReviewAssertionTest.gd, GDTest/DiffReviewCommentTest.gd, GDTest/DiffReviewOwnerSummaryTest.gd, GDTest/DiffReviewScopeTest.gd, GDTest/DiffReviewSliceTest.gd, GDTest/DiffReviewTautologyTest.gd, GDTest/DiffReviewTest.gd, GDTest/OneWayDoorReviewTest.gd, Tools/DiffReviewFormatter.gd, Tools/review_diff.gd
Loads: res://

