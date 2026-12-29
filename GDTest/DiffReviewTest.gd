class_name DiffReviewTest
extends GdUnitTestSuite
## Fixture tests for the review layer behind Tools/review_diff.gd: the rules in
## Tools/DiffReviewParser.gd and the rendering in Tools/DiffReviewFormatter.gd. Each
## fixture is an inline unified diff, so the test never depends on the shape of the
## current branch and the expected line numbers are meaningful rather than incidental.

func _rules(result: Dictionary) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for section: String in ["blocking", "advisory"]:
		for raw: Variant in CodeIndexParser.dict_array(result, section):
			if not (raw is Dictionary):
				continue
			var finding: Dictionary = raw
			names.append(CodeIndexParser.dict_string(finding, "rule"))
	return names


func _where(result: Dictionary, rule: String) -> String:
	for section: String in ["blocking", "advisory"]:
		for raw: Variant in CodeIndexParser.dict_array(result, section):
			if not (raw is Dictionary):
				continue
			var finding: Dictionary = raw
			if CodeIndexParser.dict_string(finding, "rule") == rule:
				return CodeIndexParser.dict_string(finding, "where")
	return ""


func _review(fixture: String, strict: bool = false) -> Dictionary:
	return DiffReviewParser.review(fixture, {"strict": strict})


func _banned_fixture() -> String:
	return "\n".join([
		"diff --git a/Scenes/Thing.gd b/Scenes/Thing.gd",
		"index 1111111..2222222 100644",
		"--- a/Scenes/Thing.gd",
		"+++ b/Scenes/Thing.gd",
		"@@ -10,3 +10,5 @@ func thing():",
		" pass",
		"+\tget_tree().create_timer(1.0)",
		"+\tawait get_tree().process_frame",
		"",
	])


func _game_change_fixture(with_test: bool) -> String:
	var lines: Array[String] = [
		"diff --git a/Managers/GameManager.gd b/Managers/GameManager.gd",
		"--- a/Managers/GameManager.gd",
		"+++ b/Managers/GameManager.gd",
		"@@ -20,2 +20,3 @@ func go():",
		"\tpass",
		"+\tprint(\"changed\")",
	]
	if with_test:
		lines.append_array([
			"diff --git a/GDTest/GameManagerTest.gd b/GDTest/GameManagerTest.gd",
			"--- a/GDTest/GameManagerTest.gd",
			"+++ b/GDTest/GameManagerTest.gd",
			"@@ -5,1 +5,2 @@ func test_thing():",
			"\tpass",
			"+\tassert_bool(true).is_true()",
		])
	return "\n".join(lines)


func _api_fixture(document: bool) -> String:
	var lines: Array[String] = [
		"diff --git a/Scenes/Thing.gd b/Scenes/Thing.gd",
		"--- a/Scenes/Thing.gd",
		"+++ b/Scenes/Thing.gd",
		"@@ -30,1 +30,3 @@",
		" func before() -> void:",
	]
	if document:
		lines.append("+## Does the thing.")
	lines.append("+func do_thing() -> void:")
	lines.append("+\tpass")
	return "\n".join(lines)


func _renamed_signature_fixture() -> String:
	return "\n".join([
		"diff --git a/Scenes/Thing.gd b/Scenes/Thing.gd",
		"--- a/Scenes/Thing.gd",
		"+++ b/Scenes/Thing.gd",
		"@@ -30,3 +30,3 @@",
		" ## Does the thing.",
		"-func do_thing(size: int) -> void:",
		"-\treturn size",
		"+func do_thing(amount: int) -> void:",
		"+\treturn amount",
	])


func _core_fixture() -> String:
	return "\n".join([
		"diff --git a/Core/Thing.gd b/Core/Thing.gd",
		"--- a/Core/Thing.gd",
		"+++ b/Core/Thing.gd",
		"@@ -1,1 +1,2 @@",
		" extends RefCounted",
		"+extends Node",
		"",
		"diff --git a/GDTest/ThingTest.gd b/GDTest/ThingTest.gd",
		"--- a/GDTest/ThingTest.gd",
		"+++ b/GDTest/ThingTest.gd",
		"@@ -1,1 +1,2 @@",
		" pass",
		"+func _helper() -> void:",
		"",
	])


func test_parse_diff_reads_paths_counts_and_lines() -> void:
	var files: Array[Dictionary] = DiffReviewParser.parse_diff(_banned_fixture())
	assert_int(files.size()).is_equal(1)
	assert_str(CodeIndexParser.dict_string(files[0], "path")).is_equal("Scenes/Thing.gd")
	assert_int(CodeIndexParser.dict_int(files[0], "added")).is_equal(2)
	assert_int(CodeIndexParser.dict_int(files[0], "removed")).is_equal(0)
	assert_bool(CodeIndexParser.dict_bool(files[0], "is_new")).is_false()


func test_hunk_start_line_reads_the_new_file_side() -> void:
	assert_int(DiffReviewParser.hunk_start_line("@@ -10,3 +10,5 @@ func thing():")).is_equal(10)
	assert_int(DiffReviewParser.hunk_start_line("@@ -1 +7 @@")).is_equal(7)
	assert_int(DiffReviewParser.hunk_start_line("not a hunk")).is_equal(0)


func test_banned_patterns_are_reported_on_the_added_line() -> void:
	var result: Dictionary = _review(_banned_fixture())
	assert_bool(_rules(result).has("banned_pattern")).is_true()
	assert_str(_where(result, "banned_pattern")).is_equal("Scenes/Thing.gd:11")
	assert_int(DiffReviewParser.exit_code(result)).is_equal(0)


func test_a_changed_script_without_its_test_is_flagged() -> void:
	var flagged: Dictionary = _review(_game_change_fixture(false))
	assert_bool(_rules(flagged).has("untested_change")).is_true()
	var covered: Dictionary = _review(_game_change_fixture(true))
	assert_bool(_rules(covered).has("untested_change")).is_false()


func test_an_undocumented_public_function_is_flagged_only_without_a_doc_line() -> void:
	var flagged: Dictionary = _review(_api_fixture(false))
	assert_bool(_rules(flagged).has("undocumented_api")).is_true()
	assert_str(_where(flagged, "undocumented_api")).is_equal("Scenes/Thing.gd:31")
	var documented: Dictionary = _review(_api_fixture(true))
	assert_bool(_rules(documented).has("undocumented_api")).is_false()


## Renaming a parameter is not new API. The doc above the signature is still there, so the
## rule has to read the line that survives above the addition instead of the deleted line
## the diff happens to put there - otherwise a rename-only change reports one phantom
## undocumented function for every signature it touched.
func test_a_renamed_signature_is_not_a_new_undocumented_function() -> void:
	var result: Dictionary = _review(_renamed_signature_fixture())
	assert_bool(_rules(result).has("undocumented_api")).is_false()


func test_core_purity_is_advisory_until_strict() -> void:
	var advisory: Dictionary = _review(_core_fixture())
	assert_bool(_rules(advisory).has("core_purity")).is_true()
	assert_int(DiffReviewParser.exit_code(advisory)).is_equal(0)
	var strict: Dictionary = _review(_core_fixture(), true)
	assert_int(DiffReviewParser.blocking_count(strict)).is_equal(1)
	assert_int(DiffReviewParser.exit_code(strict)).is_equal(1)
	assert_bool(_rules(strict).has("core_purity")).is_true()


func test_a_todo_in_added_code_is_flagged() -> void:
	var fixture: String = "\n".join([
		"diff --git a/Scenes/Thing.gd b/Scenes/Thing.gd",
		"--- a/Scenes/Thing.gd",
		"+++ b/Scenes/Thing.gd",
		"@@ -1,1 +1,2 @@",
		" pass",
		"+# TODO: revisit this",
		"",
	])
	assert_bool(_rules(_review(fixture)).has("todo_added")).is_true()


## The marker naming the rule (and a docs page quoting it) is not a leftover TODO.
func test_a_quoted_marker_or_a_docs_line_is_not_a_todo() -> void:
	var quoted: String = "\n".join([
		"diff --git a/Tools/Thing.gd b/Tools/Thing.gd",
		"--- a/Tools/Thing.gd",
		"+++ b/Tools/Thing.gd",
		"@@ -1,1 +1,2 @@",
		" pass",
		"+\tconst MARKER: String = \"TODO\"",
		"",
	])
	assert_bool(_rules(_review(quoted)).has("todo_added")).is_false()
	var named_constant: String = "\n".join([
		"diff --git a/Tools/Thing.gd b/Tools/Thing.gd",
		"--- a/Tools/Thing.gd",
		"+++ b/Tools/Thing.gd",
		"@@ -1,1 +1,2 @@",
		" pass",
		"+\tconst MARKER_TODO: String = \"TODO\"",
		"",
	])
	assert_bool(_rules(_review(named_constant)).has("todo_added")).is_false()
	var prose: String = "\n".join([
		"diff --git a/Tools/Thing.gd b/Tools/Thing.gd",
		"--- a/Tools/Thing.gd",
		"+++ b/Tools/Thing.gd",
		"@@ -1,1 +1,2 @@",
		" pass",
		"+## This is not a leftover TODO, it is prose.",
		"",
	])
	assert_bool(_rules(_review(prose)).has("todo_added")).is_false()
	var docs: String = "\n".join([
		"diff --git a/Docs/map/Tools/Thing.md b/Docs/map/Tools/Thing.md",
		"--- a/Docs/map/Tools/Thing.md",
		"+++ b/Docs/map/Tools/Thing.md",
		"@@ -1,1 +1,2 @@",
		" # Thing",
		"+- `MARKER: String = TODO`",
		"",
	])
	assert_bool(_rules(_review(docs)).has("todo_added")).is_false()


func test_markdown_report_lists_the_findings() -> void:
	var report: String = DiffReviewFormatter.format_markdown(_review(_banned_fixture()))
	assert_bool(report.contains("### Second-pass review")).is_true()
	assert_bool(report.contains("banned_pattern")).is_true()
	assert_bool(report.contains("Scenes/Thing.gd:11")).is_true()


## A test that fakes a UI interaction - emitting the signal or calling the handler - never
## runs the engine's hit test, so it cannot see a backdrop over the button or a collapsed
## hit box. That is the gap the playtest runner exists to close, and this rule is the
## pointer to it.
func test_a_test_that_fakes_the_click_is_flagged() -> void:
	var bypass: String = "\n".join([
		"diff --git a/GDTest/ThingTest.gd b/GDTest/ThingTest.gd",
		"--- a/GDTest/ThingTest.gd",
		"+++ b/GDTest/ThingTest.gd",
		"@@ -1,1 +1,3 @@ func test_thing() -> void:",
		" pass",
		"+\tbutton.pressed.emit()",
		"+\tpopup._on_header_gui_input(event)",
		"",
	])
	var result: Dictionary = _review(bypass)
	assert_int(_rules(result).count("synthetic_ui_bypass")).is_equal(2)
	assert_str(_where(result, "synthetic_ui_bypass")).is_equal("GDTest/ThingTest.gd:2")


func test_a_widget_handling_its_own_gui_input_is_not_flagged() -> void:
	var shipped: String = "\n".join([
		"diff --git a/Scenes/HUD/Thing.gd b/Scenes/HUD/Thing.gd",
		"--- a/Scenes/HUD/Thing.gd",
		"+++ b/Scenes/HUD/Thing.gd",
		"@@ -1,1 +1,2 @@",
		" pass",
		"+\tfunc _gui_input(_event: InputEvent) -> void:",
		"",
	])
	assert_bool(_rules(_review(shipped)).has("synthetic_ui_bypass")).is_false()


func test_a_quoted_bypass_call_is_not_flagged() -> void:
	var quoted: String = "\n".join([
		"diff --git a/GDTest/ThingTest.gd b/GDTest/ThingTest.gd",
		"--- a/GDTest/ThingTest.gd",
		"+++ b/GDTest/ThingTest.gd",
		"@@ -1,1 +1,2 @@",
		" pass",
		"+\tvar text: String = \".pressed.emit()\"",
		"",
	])
	assert_bool(_rules(_review(quoted)).has("synthetic_ui_bypass")).is_false()


## A test fixture that *defines* the handler is writing the widget, not driving one: the
## rule is about a test faking an interaction, and a false positive here would teach the
## reader to skip the rule.
func test_a_fixture_defining_the_handler_is_not_flagged() -> void:
	var definition: String = "\n".join([
		"diff --git a/GDTest/ThingTest.gd b/GDTest/ThingTest.gd",
		"--- a/GDTest/ThingTest.gd",
		"+++ b/GDTest/ThingTest.gd",
		"@@ -1,1 +1,3 @@",
		" pass",
		"+\tfunc _gui_input(event: InputEvent) -> void:",
		"+\t\t_travelled += (event as InputEventMouseMotion).relative",
		"",
	])
	assert_bool(_rules(_review(definition)).has("synthetic_ui_bypass")).is_false()


func test_a_test_may_wait_for_a_layout_frame_but_shipped_code_may_not() -> void:
	var test_frame: String = "\n".join([
		"diff --git a/GDTest/ThingTest.gd b/GDTest/ThingTest.gd",
		"--- a/GDTest/ThingTest.gd",
		"+++ b/GDTest/ThingTest.gd",
		"@@ -1,1 +1,2 @@",
		" pass",
		"+\tawait get_tree().process_frame",
		"",
	])
	assert_bool(_rules(_review(test_frame)).has("banned_pattern")).is_false()
	var shipped_frame: String = "\n".join([
		"diff --git a/Scenes/Thing.gd b/Scenes/Thing.gd",
		"--- a/Scenes/Thing.gd",
		"+++ b/Scenes/Thing.gd",
		"@@ -1,1 +1,2 @@",
		" pass",
		"+\tawait get_tree().process_frame",
		"",
	])
	assert_bool(_rules(_review(shipped_frame)).has("banned_pattern")).is_true()
	var test_timer: String = "\n".join([
		"diff --git a/GDTest/ThingTest.gd b/GDTest/ThingTest.gd",
		"--- a/GDTest/ThingTest.gd",
		"+++ b/GDTest/ThingTest.gd",
		"@@ -1,1 +1,2 @@",
		" pass",
		"+\tget_tree().create_timer(1.0)",
		"",
	])
	assert_bool(_rules(_review(test_timer)).has("banned_pattern")).is_true()


func test_a_scene_change_asks_for_the_interaction_proof_too() -> void:
	var result: Dictionary = _review(_banned_fixture())
	var markdown: String = DiffReviewFormatter.format_markdown(result)
	assert_bool(markdown.contains("Visual proof: required")).is_true()
	assert_bool(markdown.contains("Interaction proof: required")).is_true()
	var text: String = DiffReviewFormatter.format_text(result)
	assert_bool(text.contains("interaction_proof: required")).is_true()


## A fixture that feeds the parser a banned-looking string is data, not a call.
func test_a_banned_pattern_inside_a_string_literal_is_not_flagged() -> void:
	var quoted: String = "\n".join([
		"diff --git a/GDTest/ThingTest.gd b/GDTest/ThingTest.gd",
		"--- a/GDTest/ThingTest.gd",
		"+++ b/GDTest/ThingTest.gd",
		"@@ -1,1 +1,2 @@",
		" pass",
		"+\tvar line: String = \"create_timer(1.0)\"",
		"",
	])
	assert_bool(_rules(_review(quoted)).has("banned_pattern")).is_false()
	var unquoted: String = "\n".join([
		"diff --git a/GDTest/ThingTest.gd b/GDTest/ThingTest.gd",
		"--- a/GDTest/ThingTest.gd",
		"+++ b/GDTest/ThingTest.gd",
		"@@ -1,1 +1,2 @@",
		" pass",
		"+\tvar factor: float = create_timer(1.0)",
		"",
	])
	assert_bool(_rules(_review(unquoted)).has("banned_pattern")).is_true()


## Documentation mentions the ban on purpose; only GDScript can call the API.
func test_a_banned_pattern_documented_in_markdown_is_not_flagged() -> void:
	var docs: String = "\n".join([
		"diff --git a/AGENTS.md b/AGENTS.md",
		"--- a/AGENTS.md",
		"+++ b/AGENTS.md",
		"@@ -1,1 +1,2 @@",
		" # Rules",
		"+- Never use `create_timer()` to sequence anything.",
		"",
	])
	assert_bool(_rules(_review(docs)).has("banned_pattern")).is_false()


## GDScript has no private tests, so a suite's method names are not "new API surface".
func test_test_suite_methods_are_not_treated_as_public_api() -> void:
	var fixture: String = "\n".join([
		"diff --git a/GDTest/ThingTest.gd b/GDTest/ThingTest.gd",
		"--- a/GDTest/ThingTest.gd",
		"+++ b/GDTest/ThingTest.gd",
		"@@ -10,1 +10,2 @@",
		" pass",
		"+func test_something() -> void:",
		"",
	])
	assert_bool(_rules(_review(fixture)).has("undocumented_api")).is_false()


func _trunk_fixture() -> String:
	return "\n".join([
		"diff --git a/Core/GameState.gd b/Core/GameState.gd",
		"--- a/Core/GameState.gd",
		"+++ b/Core/GameState.gd",
		"@@ -1,1 +1,2 @@",
		" extends RefCounted",
		"+\tvar extra: int = 1",
		"",
	])


func _leaf_fixture() -> String:
	return "\n".join([
		"diff --git a/Scenes/HUD/HudTooltip.gd b/Scenes/HUD/HudTooltip.gd",
		"--- a/Scenes/HUD/HudTooltip.gd",
		"+++ b/Scenes/HUD/HudTooltip.gd",
		"@@ -1,1 +1,2 @@",
		" pass",
		"+\tvar extra: int = 1",
		"",
	])


func _tooling_fixture() -> String:
	return "\n".join([
		"diff --git a/Tools/Thing.gd b/Tools/Thing.gd",
		"--- a/Tools/Thing.gd",
		"+++ b/Tools/Thing.gd",
		"@@ -1,1 +1,2 @@",
		" pass",
		"+\tvar extra: int = 1",
		"",
		"diff --git a/Docs/map/Tools/Thing.md b/Docs/map/Tools/Thing.md",
		"--- a/Docs/map/Tools/Thing.md",
		"+++ b/Docs/map/Tools/Thing.md",
		"@@ -1,1 +1,2 @@",
		" # Thing",
		"+line",
		"",
	])


func _feature_fixture(with_canary: bool) -> String:
	var lines: Array[String] = [
		"diff --git a/Data/json/features.json b/Data/json/features.json",
		"--- a/Data/json/features.json",
		"+++ b/Data/json/features.json",
		"@@ -1,1 +1,7 @@",
		" {",
		"+\t\"flags\": {\"my_experiment\": {",
		"+\t\t\"enabled\": true,",
		"+\t\t\"rollout_percent\": 25,",
	]
	if with_canary:
		lines.append("+\t\t\"canary\": \"a quarter of the runs, on purpose\",")
	lines.append_array([
		"+\t\t\"description\": \"what is being tried\"",
		"+\t}}",
		" }",
		"",
	])
	return "\n".join(lines)


func _test_fixture(with_assert: bool) -> String:
	var lines: Array[String] = [
		"diff --git a/GDTest/ThingTest.gd b/GDTest/ThingTest.gd",
		"--- a/GDTest/ThingTest.gd",
		"+++ b/GDTest/ThingTest.gd",
		"@@ -1,1 +1,3 @@",
		" pass",
		"+func test_thing() -> void:",
	]
	lines.append("+\tassert_bool(true).is_true()" if with_assert else "+\tpass")
	return "\n".join(lines)


func test_review_tier_covers_folders_files_and_measured_fan_in() -> void:
	assert_str(DiffReviewParser.review_tier("Core/GameState.gd")).is_equal("trunk")
	assert_str(DiffReviewParser.review_tier("Managers/GameManager.gd")).is_equal("trunk")
	assert_str(DiffReviewParser.review_tier(".github/workflows/x.yml")).is_equal("trunk")
	assert_str(DiffReviewParser.review_tier("project.godot")).is_equal("trunk")
	assert_str(DiffReviewParser.review_tier("Scenes/HUD/HudTooltip.gd")).is_equal("leaf")
	assert_str(DiffReviewParser.review_tier(".github/PULL_REQUEST_TEMPLATE.md")).is_equal("leaf")
	var measured: PackedStringArray = PackedStringArray(["Scenes/Cards/CardUI.gd"])
	assert_str(DiffReviewParser.review_tier("Scenes/Cards/CardUI.gd", measured)).is_equal("trunk")
	assert_str(DiffReviewParser.review_tier("Scenes/Cards/HandBar.gd", measured)).is_equal("leaf")


func _bulk_fixture(path_value: String, count: int) -> String:
	var lines: Array[String] = [
		"diff --git a/%s b/%s" % [path_value, path_value],
		"--- a/%s" % path_value,
		"+++ b/%s" % path_value,
		"@@ -1,1 +1,%d @@" % (count + 1),
		" pass",
	]
	for index: int in range(count):
		lines.append("+line %d" % index)
	return "\n".join(lines)


func test_oversize_counts_source_churn_but_not_regenerated_docs() -> void:
	var docs: Dictionary = _review(_bulk_fixture("Docs/map/Tools/Thing.md", 500))
	assert_bool(_rules(docs).has("oversize_diff")).is_false()
	var source: Dictionary = _review(_bulk_fixture("Scenes/HUD/HudTooltip.gd", 500))
	assert_bool(_rules(source).has("oversize_diff")).is_true()


func test_oversize_hard_ceiling_is_advisory_until_strict() -> void:
	var advisory: Dictionary = _review(_bulk_fixture("Scenes/HUD/HudTooltip.gd", DiffReviewParser.MAX_CHANGED_LINES_HARD + 1))
	assert_bool(_rules(advisory).has("oversize_diff_hard")).is_true()
	assert_int(DiffReviewParser.exit_code(advisory)).is_equal(0)
	var ceiling: Dictionary = _review(_bulk_fixture("Scenes/HUD/HudTooltip.gd", DiffReviewParser.MAX_CHANGED_LINES_HARD), true)
	assert_bool(_rules(ceiling).has("oversize_diff_hard")).is_false()
	assert_int(DiffReviewParser.exit_code(ceiling)).is_equal(0)
	var over: Dictionary = _review(_bulk_fixture("Scenes/HUD/HudTooltip.gd", DiffReviewParser.MAX_CHANGED_LINES_HARD + 1), true)
	assert_bool(_rules(over).has("oversize_diff_hard")).is_true()
	assert_int(DiffReviewParser.blocking_count(over)).is_equal(1)
	assert_int(DiffReviewParser.exit_code(over)).is_equal(1)


func test_a_docs_mention_of_the_flag_registry_is_not_a_feature_gate() -> void:
	var docs: String = "\n".join([
		"diff --git a/Docs/map/Tools/Thing.md b/Docs/map/Tools/Thing.md",
		"--- a/Docs/map/Tools/Thing.md",
		"+++ b/Docs/map/Tools/Thing.md",
		"@@ -1,1 +1,2 @@",
		" # Thing",
		"+- add an entry to Data/json/features.json",
		"",
	])
	assert_bool(CodeIndexParser.dict_bool(_review(docs), "feature_gated")).is_false()
	var gate_call: String = "\n".join([
		"diff --git a/Scenes/HUD/HudTooltip.gd b/Scenes/HUD/HudTooltip.gd",
		"--- a/Scenes/HUD/HudTooltip.gd",
		"+++ b/Scenes/HUD/HudTooltip.gd",
		"@@ -1,1 +1,2 @@",
		" pass",
		"+\tif FeatureFlags.is_active(state.flags, \"my_experiment\"):",
		"",
	])
	assert_bool(CodeIndexParser.dict_bool(_review(gate_call), "feature_gated")).is_true()
	var quoted: String = "\n".join([
		"diff --git a/Tools/Thing.gd b/Tools/Thing.gd",
		"--- a/Tools/Thing.gd",
		"+++ b/Tools/Thing.gd",
		"@@ -1,1 +1,2 @@",
		" pass",
		"+\tconst MARKER: String = \"FeatureFlags.is_active\"",
		"",
	])
	assert_bool(CodeIndexParser.dict_bool(_review(quoted), "feature_gated")).is_false()
	assert_bool(CodeIndexParser.dict_bool(_review(gate_call.replace("Scenes/HUD/HudTooltip.gd", "GDTest/ThingTest.gd")), "feature_gated")).is_false()


func test_fan_in_from_map_reads_the_used_by_line() -> void:
	var page: String = "# `Core/GameState.gd`\n\nUsed by: A.gd, B.gd, C.gd\nLoads: —\n"
	assert_int(DiffReviewParser.fan_in_from_map(page)).is_equal(3)
	assert_int(DiffReviewParser.fan_in_from_map("Used by: —\n")).is_equal(0)
	assert_int(DiffReviewParser.fan_in_from_map("# nothing here\n")).is_equal(0)


func test_blast_radius_follows_the_trunk_rule() -> void:
	assert_str(CodeIndexParser.dict_string(_review(_trunk_fixture()), "blast_radius")).is_equal("high")
	assert_str(CodeIndexParser.dict_string(_review(_leaf_fixture()), "blast_radius")).is_equal("medium")
	assert_str(CodeIndexParser.dict_string(_review(_tooling_fixture()), "blast_radius")).is_equal("low")


func test_markdown_report_leads_with_the_blast_radius() -> void:
	var report: String = DiffReviewFormatter.format_markdown(_review(_trunk_fixture()))
	assert_bool(report.contains("Blast radius: HIGH")).is_true()
	assert_bool(report.contains("Core/GameState.gd")).is_true()


## A blank line between arrange and act must not be read as the end of the test: every
## suite here writes it that way, and the rule is blocking under --strict.
func test_a_blank_line_inside_a_new_test_does_not_hide_its_assertion() -> void:
	var fixture: String = "\n".join([
		"diff --git a/GDTest/ThingTest.gd b/GDTest/ThingTest.gd",
		"--- a/GDTest/ThingTest.gd",
		"+++ b/GDTest/ThingTest.gd",
		"@@ -1,1 +1,5 @@",
		" pass",
		"+func test_thing() -> void:",
		"+\tvar value: int = 1",
		"+",
		"+\tassert_int(value).is_equal(1)",
		"",
	])
	var result: Dictionary = _review(fixture, true)
	assert_bool(_rules(result).has("assertionless_test")).is_false()
	assert_int(DiffReviewParser.blocking_count(result)).is_equal(0)


## A test rewritten in place keeps the assertion its new body adds, even though the body the
## diff shows mixes unchanged and removed lines: the rule walks the body's lines, including the
## ones the hunk kept, so it finds the assertion the rewrite actually wrote.
func test_a_rewritten_test_keeps_the_assertion_its_new_body_adds() -> void:
	var fixture: String = "\n".join([
		"diff --git a/GDTest/ThingTest.gd b/GDTest/ThingTest.gd",
		"--- a/GDTest/ThingTest.gd",
		"+++ b/GDTest/ThingTest.gd",
		"@@ -10,4 +10,4 @@",
		" pass",
		"-func test_thing() -> void:",
		"+func test_the_same_thing() -> void:",
		" \tvar value: int = 1",
		"-\tassert_int(value).is_equal(0)",
		"+\tassert_int(value).is_equal(1)",
		"",
	])
	var result: Dictionary = _review(fixture, true)
	assert_bool(_rules(result).has("assertionless_test")).is_false()
	assert_int(DiffReviewParser.blocking_count(result)).is_equal(0)


## The other half of the same walk: a test rewritten without an assertion is still flagged, even
## though the hunk above it still carries the assertion it deleted - removed text must not count.
func test_a_rewrite_that_drops_its_assertion_is_flagged() -> void:
	var fixture: String = "\n".join([
		"diff --git a/GDTest/ThingTest.gd b/GDTest/ThingTest.gd",
		"--- a/GDTest/ThingTest.gd",
		"+++ b/GDTest/ThingTest.gd",
		"@@ -1,3 +1,4 @@",
		" pass",
		"-func test_thing() -> void:",
		"-\tassert_int(value).is_equal(0)",
		"+func test_the_renamed_thing() -> void:",
		"+\tvar value: int = 1",
		"",
	])
	var result: Dictionary = _review(fixture, true)
	assert_bool(_rules(result).has("assertionless_test")).is_true()


## A wrapped signature keeps the body open until the `:` closes it.
func test_a_wrapped_test_signature_still_finds_its_assertion() -> void:
	var fixture: String = "\n".join([
		"diff --git a/GDTest/ThingTest.gd b/GDTest/ThingTest.gd",
		"--- a/GDTest/ThingTest.gd",
		"+++ b/GDTest/ThingTest.gd",
		"@@ -1,1 +1,6 @@",
		" pass",
		"+func test_thing(",
		"+\tvalue: int",
		"+) -> void:",
		"+\tassert_int(value).is_equal(1)",
		"",
	])
	assert_bool(_rules(_review(fixture, true)).has("assertionless_test")).is_false()


## A test whose only mention of the word is a comment still cannot fail.
func test_a_comment_mentioning_assert_does_not_count_as_an_assertion() -> void:
	var fixture: String = "\n".join([
		"diff --git a/GDTest/ThingTest.gd b/GDTest/ThingTest.gd",
		"--- a/GDTest/ThingTest.gd",
		"+++ b/GDTest/ThingTest.gd",
		"@@ -1,1 +1,3 @@",
		" pass",
		"+func test_thing() -> void:",
		"+\t# nothing to assert here",
		"",
	])
	assert_bool(_rules(_review(fixture)).has("assertionless_test")).is_true()


## Two tests added back to back: the first one's empty body must not borrow the
## second one's assertion.
func test_an_empty_test_does_not_borrow_the_next_tests_assertion() -> void:
	var fixture: String = "\n".join([
		"diff --git a/GDTest/ThingTest.gd b/GDTest/ThingTest.gd",
		"--- a/GDTest/ThingTest.gd",
		"+++ b/GDTest/ThingTest.gd",
		"@@ -1,1 +1,5 @@",
		" pass",
		"+func test_first() -> void:",
		"+	pass",
		"+func test_second() -> void:",
		"+\tassert_bool(true).is_true()",
		"",
	])
	var result: Dictionary = _review(fixture)
	var flagged: PackedStringArray = PackedStringArray()
	for raw: Variant in CodeIndexParser.dict_array(result, "advisory"):
		if CodeIndexParser.dict_string(_finding_of(raw), "rule") == "assertionless_test":
			flagged.append(CodeIndexParser.dict_string(_finding_of(raw), "where"))
	assert_array(flagged).contains_exactly(["GDTest/ThingTest.gd:2"])


func _finding_of(raw: Variant) -> Dictionary:
	if raw is Dictionary:
		var finding: Dictionary = raw
		return finding
	return {}


func test_adversarial_section_names_the_deep_context_and_the_invariants() -> void:
	var section: String = DiffReviewFormatter.adversarial_section(_review(_trunk_fixture()))
	assert_bool(section.contains("Adversarial review (context-isolated)")).is_true()
	assert_bool(section.contains("Core/GameState.gd")).is_true()
	assert_bool(section.contains("feature flag OFF")).is_true()
	var leaf: String = DiffReviewFormatter.adversarial_section(_review(_tooling_fixture()))
	assert_bool(leaf.contains("leaf-only change")).is_true()


## The brief hands a fresh reviewer the repo's rules and its vocabulary, not only the
## invariants, and names both axes: a scope-creep or vocabulary miss is a fit failure the
## invariant list alone cannot catch.
func test_the_adversarial_brief_points_at_the_glossary_and_the_two_axes() -> void:
	var section: String = DiffReviewFormatter.adversarial_section(_review(_trunk_fixture()))
	assert_bool(section.contains("GLOSSARY.md")).is_true()
	assert_bool(section.contains(".agents/standards/review.md")).is_true()
	assert_bool(section.contains("Standards")).is_true()
	assert_bool(section.contains("Spec")).is_true()
	var questions: String = "\n".join(DiffReviewFormatter.ADVERSARIAL_QUESTIONS)
	assert_bool(questions.contains("scope creep")).is_true()
	assert_bool(questions.contains("GLOSSARY.md")).is_true()


## The brief is collapsed in the pull-request comment so the report stays a screenful.
func test_a_collapsible_adversarial_brief_is_wrapped_in_details() -> void:
	var section: String = DiffReviewFormatter.adversarial_section(_review(_trunk_fixture()), true)
	assert_bool(section.begins_with("<details>")).is_true()
	assert_bool(section.ends_with("</details>")).is_true()


## Only what ships decides the fan-in: otherwise adding unit tests to an isolated leaf
## widget would promote it to trunk and demand a line-by-line read of a HUD tooltip.
func test_fan_in_counts_runtime_dependents_only() -> void:
	var page: String = "Used by: Scenes/Cards/HandBar.gd, GDTest/CardUITest.gd, Tools/check_navigation.gd\n"
	assert_int(DiffReviewParser.fan_in_from_map(page)).is_equal(1)
	assert_bool(DiffReviewParser.is_non_shipped("GDTest/ThingTest.gd")).is_true()
	assert_bool(DiffReviewParser.is_non_shipped("Tools/review_diff.gd")).is_true()
	assert_bool(DiffReviewParser.is_non_shipped("Scenes/Cards/CardUI.gd")).is_false()


## A flagged change that touches scenes or shaders needs the rendered snapshot: the
## headless gates rasterise nothing.
func test_a_scene_or_shader_change_asks_for_visual_proof() -> void:
	assert_bool(DiffReviewFormatter.needs_ui_proof(PackedStringArray(["Scenes/HUD/HudTooltip.gd"]))).is_true()
	assert_bool(DiffReviewFormatter.needs_ui_proof(PackedStringArray(["Shaders/FakeCard3D.gdshader"]))).is_true()
	assert_bool(DiffReviewFormatter.needs_ui_proof(PackedStringArray(["Core/GameState.gd"]))).is_false()
	var report: String = DiffReviewFormatter.format_markdown(_review(_leaf_fixture()))
	assert_bool(report.contains("Visual proof: required")).is_true()


## A report longer than the cap is cut with a footer, not dumped: the reviewer exists to
## lower review cost.
func test_the_report_caps_its_finding_list() -> void:
	var findings: Array[Dictionary] = []
	for index: int in range(DiffReviewFormatter.MAX_REPORTED_FINDINGS + 3):
		findings.append({"rule": "todo_added", "where": "a.gd:%d" % index, "detail": "x"})
	var report: String = DiffReviewFormatter.format_markdown({
		"stats": {"file_count": 1, "added": 1, "removed": 0},
		"blocking": [],
		"advisory": findings,
		"blast_radius": DiffReviewParser.RADIUS_LOW,
		"trunk_paths": PackedStringArray(),
		"feature_gated": false,
		"changed_paths": PackedStringArray(["Tools/a.gd"]),
	})
	assert_bool(report.contains("and 3 more finding(s) hidden")).is_true()
	assert_bool(report.contains("a.gd:0")).is_true()
	assert_bool(report.contains("a.gd:%d" % DiffReviewFormatter.MAX_REPORTED_FINDINGS)).is_false()


## A note-to-self that names a flag is prose: only a real read counts as a gate.
func test_a_comment_naming_the_flag_api_is_not_a_feature_gate() -> void:
	var fixture: String = "\n".join([
		"diff --git a/Scenes/HUD/HudTooltip.gd b/Scenes/HUD/HudTooltip.gd",
		"--- a/Scenes/HUD/HudTooltip.gd",
		"+++ b/Scenes/HUD/HudTooltip.gd",
		"@@ -1,1 +1,2 @@",
		" pass",
		"+\t# TODO: gate this on FeatureFlags.is_active later",
		"",
	])
	assert_bool(CodeIndexParser.dict_bool(_review(fixture), "feature_gated")).is_false()


## Documenting a ban in a comment is not a call to the banned API.
func test_a_banned_pattern_in_a_comment_is_not_flagged() -> void:
	var fixture: String = "\n".join([
		"diff --git a/Scenes/HUD/HudTooltip.gd b/Scenes/HUD/HudTooltip.gd",
		"--- a/Scenes/HUD/HudTooltip.gd",
		"+++ b/Scenes/HUD/HudTooltip.gd",
		"@@ -1,1 +1,2 @@",
		" pass",
		"+\t# never use create_timer() to sequence this",
		"",
	])
	assert_bool(_rules(_review(fixture)).has("banned_pattern")).is_false()


## Each flag is judged on its own entry, so a declared canary beside an undeclared one
## neither explains for it nor hides behind it - and a reason already sitting on an
## unchanged (context) line still counts, which is what makes a graduation read as one.
func test_a_staged_rollout_is_judged_on_its_own_entry() -> void:
	var one_declared: String = "\n".join([
		"diff --git a/Data/json/features.json b/Data/json/features.json",
		"--- a/Data/json/features.json",
		"+++ b/Data/json/features.json",
		"@@ -1,1 +1,4 @@",
		" {",
		"+\t\"a\": {\"enabled\": true, \"rollout_percent\": 25, \"canary\": \"why\", \"description\": \"x\"},",
		"+\t\"b\": {\"enabled\": true, \"rollout_percent\": 25, \"description\": \"y\"}",
		" }",
		"",
	])
	assert_bool(_rules(_review(one_declared)).has("unstaged_rollout")).is_true()
	var both_declared: String = "\n".join([
		"diff --git a/Data/json/features.json b/Data/json/features.json",
		"--- a/Data/json/features.json",
		"+++ b/Data/json/features.json",
		"@@ -1,1 +1,4 @@",
		" {",
		"+\t\"a\": {\"enabled\": true, \"rollout_percent\": 25, \"canary\": \"why\", \"description\": \"x\"},",
		"+\t\"b\": {\"enabled\": true, \"rollout_percent\": 25, \"canary\": \"why\", \"description\": \"y\"}",
		" }",
		"",
	])
	assert_bool(_rules(_review(both_declared)).has("unstaged_rollout")).is_false()
	var declared_on_a_context_line: String = "\n".join([
		"diff --git a/Data/json/features.json b/Data/json/features.json",
		"--- a/Data/json/features.json",
		"+++ b/Data/json/features.json",
		"@@ -1,4 +1,4 @@",
		" \t\"flags\": {\"my_experiment\": {",
		"-\t\t\"enabled\": false,",
		"+\t\t\"enabled\": true,",
		" \t\t\"rollout_percent\": 25,",
		" \t\t\"canary\": \"a quarter of the runs, on purpose\",",
		" }",
		"",
	])
	assert_bool(_rules(_review(declared_on_a_context_line)).has("unstaged_rollout")).is_false()


func test_a_feature_gated_change_is_reported_and_an_undeclared_rollout_is_flagged() -> void:
	var bare: Dictionary = _review(_feature_fixture(false))
	assert_bool(CodeIndexParser.dict_bool(bare, "feature_gated")).is_true()
	assert_bool(_rules(bare).has("unstaged_rollout")).is_true()
	var declared: Dictionary = _review(_feature_fixture(true))
	assert_bool(CodeIndexParser.dict_bool(declared, "feature_gated")).is_true()
	assert_bool(_rules(declared).has("unstaged_rollout")).is_false()


func test_a_new_test_without_an_assertion_is_flagged_and_promoted_by_strict() -> void:
	var advisory: Dictionary = _review(_test_fixture(false))
	assert_bool(_rules(advisory).has("assertionless_test")).is_true()
	assert_int(DiffReviewParser.exit_code(advisory)).is_equal(0)
	var strict: Dictionary = _review(_test_fixture(false), true)
	assert_int(DiffReviewParser.blocking_count(strict)).is_equal(1)
	assert_bool(_rules(strict).has("assertionless_test")).is_true()
	var covered: Dictionary = _review(_test_fixture(true))
	assert_bool(_rules(covered).has("assertionless_test")).is_false()


func _vendored_fixture(with_project_edit: bool) -> String:
	var lines: Array[String] = [
		"diff --git a/addons/thing/plugin.gd b/addons/thing/plugin.gd",
		"--- /dev/null",
		"+++ b/addons/thing/plugin.gd",
		"@@ -0,0 +1,3 @@",
		"+# TODO: revisit this",
		"+func do_thing():",
		"+\tget_tree().create_timer(1.0)",
	]
	if with_project_edit:
		lines.append_array([
			"diff --git a/Scenes/HUD/HudTooltip.gd b/Scenes/HUD/HudTooltip.gd",
			"--- a/Scenes/HUD/HudTooltip.gd",
			"+++ b/Scenes/HUD/HudTooltip.gd",
			"@@ -1,1 +1,2 @@",
			" pass",
			"+func undocumented() -> void:",
		])
	return "\n".join(lines)


## Third-party code is judged by its upstream tag: the compile, lint, index and
## architecture gates all skip `addons/`, so the review must not fail a pre-push run over a
## vendor tree's style, nor ask for a per-file test of somebody else's API.
func test_vendored_code_is_not_reviewed_as_project_code() -> void:
	var result: Dictionary = _review(_vendored_fixture(false), true)
	assert_int(DiffReviewParser.blocking_count(result)).is_equal(0)
	assert_bool(_rules(result).is_empty()).is_true()
	assert_bool(CodeIndexParser.dict_string_array(result, "changed_paths").has("addons/thing/plugin.gd")).is_true()


## Skipping the vendor tree must not swallow the project's own line beside it.
func test_a_project_edit_beside_a_vendored_tree_is_still_reviewed() -> void:
	var result: Dictionary = _review(_vendored_fixture(true))
	assert_bool(_rules(result).has("undocumented_api")).is_true()
	assert_str(_where(result, "undocumented_api")).is_equal("Scenes/HUD/HudTooltip.gd:2")


## A vendored file is not game code, and a 500-line import is not a diff to split.
func test_vendored_files_have_their_own_area_and_no_oversize() -> void:
	var counts: Dictionary = _review(_vendored_fixture(false)).get("stats")
	assert_int(CodeIndexParser.dict_int(counts, DiffReviewParser.AREA_VENDORED, -1)).is_equal(1)
	assert_int(CodeIndexParser.dict_int(counts, "game", -1)).is_equal(0)
	assert_bool(_rules(_review(_bulk_fixture("addons/thing/big.gd", 500))).has("oversize_diff")).is_false()
