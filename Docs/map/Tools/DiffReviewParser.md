<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/DiffReviewParser.gd` — `class_name DiffReviewParser` extends `RefCounted`

`851` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L38 `STRICT_RULES: Array[String] = [` — Rules that `--strict` turns into failures. `untested_change` is deliberately not here: this repo names suites by behaviour (GDTest/TelemetryTest.gd covers GameM…
- L49 `JUNK_COMMENT_PATTERN: String` — Comment shapes that always rot, mirrored from Tools/line_godot_slop.py (the gate) but reported on the exact added line: a divider banner, a file-path header, a…
- L53 `PRIVATE_DECLARATION_PREFIXES: Array[String] = [` — A `##` block that documents one of these is published nowhere: the generator drops a private function's doc (Tools/gen_code_index.gd, `_append_functions`), so t…
- L58 `BANNED_PATTERNS: Array[String] = [` — Banned patterns, mirrored from Tools/line_godot_slop.py but reported on the exact added line so the comment points at the spot. The lint gate remains the blocke…
- L67 `FRAME_PUMP_PATTERN: String = "await get_tree().process_frame"` — The one pattern the lint gate exempts in `GDTest/`: a test needs real frames to let containers lay out, so flagging it here would cry wolf on the tests that are…
- L73 `UI_BYPASS_PATTERN: String` — How a test fakes a UI interaction instead of performing one: emitting `pressed`, or calling `_gui_input` / `_on_*_gui_input` directly. Both skip the engine hit…
- L75 `CORE_NODE_TYPES: Array[String] = [` — Core/ is the pure-logic layer; a Node type there cannot be tested headlessly.
- L78 `MARKER_TODO: String = "TODO"`
- L79 `MARKER_FIXME: String = "FIXME"`
- L80 `ASSERT_PREFIX: String = "assert"`
- L81 `TEST_FUNCTION_PREFIX: String = "test_"`
- L82 `DOCS_DIR: String = "Docs/"`
- L83 `JSON_SUFFIX: String = ".json"`
- L84 `FEATURES_PATH: String = "Data/json/features.json"`
- L85 `ROLLOUT_KEY: String = "rollout_percent"`
- L86 `ENABLED_KEY: String = "\"enabled\""`
- L90 `CANARY_KEY: String = "\"canary\""` — The reason an entry gives for being staged on a share of runs. A flag ships to every run by default, so a share below ROLLOUT_FULL has to be argued for in the e…
- L93 `ROLLOUT_FULL: int = 100` — A rollout of every bucket needs no reason. A newly enabled flag that lands under 100 without a `canary` line is the case this rule exists for: most players neve…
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
- L137 `VENDORED_PREFIX: String = "addons/"` — Vendored third-party code (`addons/`). It ships, so it is not "non-shipped", but its shape belongs to the upstream project: the compile, lint, index and archite…
- L138 `AREA_VENDORED: String = "vendored"`

Public API:
- L146-174 `static parse_diff(diff_text: String) -> Array[Dictionary]` — Parses a unified diff into one record per file: `{path, entries, added, removed, is_new, is_deleted}` where `entries` is an ordered list of `{kind, text, line}`…
- L178-191 `static hunk_start_line(header: String) -> int` — The new-file line number the hunk starts at: `@@ -3,7 +9,4 @@` -> 9.
- L198-230 `static review(diff_text: String, options: Dictionary = {}) -> Dictionary` — Reviews a diff and returns `{files, changed_paths, blocking, advisory, stats, blast_radius, trunk_paths, feature_gated}`. `options` accepts `strict: bool`, `kno…
- L234-236 `static has_findings(result: Dictionary) -> bool` — True when the report has anything a reviewer should look at.
- L240-241 `static blocking_count(result: Dictionary) -> int` — How many findings would fail the run.
- L246-247 `static exit_code(result: Dictionary) -> int` — 1 when the report would fail, 0 otherwise. Advisory findings never fail; only what `--strict` promoted (or a rule that is inherently blocking) does.
- L256-262 `static review_tier(path_value: String, trunk_files: PackedStringArray = PackedStringArray()) -> String` — The review tier of one changed path. `trunk` code is where a wrong line reaches every player (shared state, the core loops, the gates themselves); `leaf` code i…
- L268-272 `static is_non_shipped(path_value: String) -> bool` — True when a path never ships in the game (a test suite or an offline tool). Such a change cannot reach a player, so it is neither trunk nor part of another scri…
- L281-294 `static fan_in_from_map(page_text: String) -> int` — The *runtime* fan-in the generated map records for a script: how many of the entries on the `Used by:` line of `Docs/map/<path>.md` actually ship. Test suites a…
- L303-304 `static reversibility(files: Array[Dictionary]) -> Dictionary` — Classifies a change as a one-way door (it takes effect outside the repo, so a revert does not undo it) or a two-way door (a revert or a flag flip restores the o…

Private:
- L310-316 `_trunk_paths`
- L319-325 `_radius`
- L328-335 `_is_leaf_game_code`
- L338-348 `_feature_gated`
- L351-359 `_mentions_gate`
- L362-368 `_added_texts`
- L371-378 `_one_way_findings`
- L381-388 `_assertionless_findings`
- L391-404 `_file_assertionless`
- L407-423 `_body_asserts`
- L426-431 `_continues_body`
- L434-441 `_has_assertion`
- L444-450 `_rollout_findings`
- L453-470 `_unstaged_flags`
- L473-474 `_enables_flag`
- L477-488 `_flag_declaration`
- L491-504 `_rollout_value`
- L507-511 `_dict`
- L514-522 `_start_file`
- L525-535 `_diff_path`
- L538-542 `_is_diff_header`
- L545-551 `_append_entry`
- L554-576 `_line_findings`
- L579-586 `_previous_surviving_line`
- L589-593 `_next_line`
- L599-605 `_comment_text`
- L608-619 `_comment_finding`
- L622-631 `_private_doc_finding`
- L634-646 `_ui_bypass_finding`
- L649-667 `_banned_finding`
- L670-676 `_code_part`
- L679-693 `_quoted_at`
- L696-708 `_todo_finding`
- L711-717 `_api_finding`
- L720-731 `_declared_function_name`
- L734-736 `_is_public_function`
- L739-744 `_risk_finding`
- L747-757 `_change_findings`
- L760-767 `_reviewable_lines`
- L770-776 `_needs_test`
- L779-785 `_line_totals`
- L788-805 `_stats`
- L808-821 `_area`
- L824-835 `_promote_strict`
- L838-847 `_finding`

Uses: CodeIndexParser, OneWayDoorClassifier
Used by: GDTest/DiffReviewCommentTest.gd, GDTest/DiffReviewTest.gd, GDTest/OneWayDoorReviewTest.gd, Tools/DiffReviewFormatter.gd, Tools/review_diff.gd
Loads: res://

