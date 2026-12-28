class_name DiffReviewOwnerSummaryTest
extends GdUnitTestSuite
## Fixture tests for the plain-English owner check Tools/DiffReviewFormatter.gd puts at the
## top of every review report. A solo owner who does not read code needs three answers
## before merging: is this safe, can it be undone, and did a test get weakened. The
## fixtures are inline unified diffs like DiffReviewTest.gd, so the suite never depends
## on the shape of the current branch.

func _review(fixture: String, strict: bool = false) -> Dictionary:
	return DiffReviewParser.review(fixture, {"strict": strict})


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


func _deploy_fixture() -> String:
	return "\n".join([
		"diff --git a/.github/workflows/deploy_server.yml b/.github/workflows/deploy_server.yml",
		"--- a/.github/workflows/deploy_server.yml",
		"+++ b/.github/workflows/deploy_server.yml",
		"@@ -1,1 +1,2 @@",
		" name: deploy",
		"+  run: supabase db push",
		"",
	])


func _weakened_test_fixture() -> String:
	return "\n".join([
		"diff --git a/GDTest/ThingTest.gd b/GDTest/ThingTest.gd",
		"--- a/GDTest/ThingTest.gd",
		"+++ b/GDTest/ThingTest.gd",
		"@@ -10,3 +10,2 @@",
		" func test_thing() -> void:",
		" \tvar value: int = 1",
		"-\tassert_int(value).is_equal(3)",
		"",
	])


func _fake_click_fixture() -> String:
	return "\n".join([
		"diff --git a/GDTest/ThingTest.gd b/GDTest/ThingTest.gd",
		"--- a/GDTest/ThingTest.gd",
		"+++ b/GDTest/ThingTest.gd",
		"@@ -1,1 +1,2 @@ func test_thing() -> void:",
		" pass",
		"+\tbutton.pressed.emit()",
		"",
	])


func _gate_fixture() -> String:
	return "\n".join([
		"diff --git a/Tools/ruff.toml b/Tools/ruff.toml",
		"--- a/Tools/ruff.toml",
		"+++ b/Tools/ruff.toml",
		"@@ -1,1 +1,2 @@",
		" target-version = \"py39\"",
		"+max-complexity = 39",
		"",
	])


func _workflow_fixture() -> String:
	return "\n".join([
		"diff --git a/.github/workflows/validate_game_data.yml b/.github/workflows/validate_game_data.yml",
		"--- a/.github/workflows/validate_game_data.yml",
		"+++ b/.github/workflows/validate_game_data.yml",
		"@@ -1,1 +1,2 @@",
		" name: validate",
		"+  timeout-minutes: 5",
		"",
	])


func _arch_lint_fixture() -> String:
	return "\n".join([
		"diff --git a/Tools/arch_lint.py b/Tools/arch_lint.py",
		"--- a/Tools/arch_lint.py",
		"+++ b/Tools/arch_lint.py",
		"@@ -1,1 +1,2 @@",
		" PASS",
		"+    problems = []",
		"",
	])


func _exists(path_value: String) -> bool:
	if FileAccess.file_exists(path_value):
		return true
	return DirAccess.open(path_value) != null


func test_a_trunk_change_asks_for_a_fresh_ai_review() -> void:
	var report: String = DiffReviewFormatter.format_markdown(_review(_trunk_fixture()))
	assert_bool(report.contains("FRESH AI REVIEW REQUIRED")).is_true()
	assert_bool(report.contains("`git revert`")).is_true()


func test_a_leaf_screen_change_says_to_play_it_yourself() -> void:
	var result: Dictionary = _review(_leaf_fixture())
	var report: String = DiffReviewFormatter.format_markdown(result)
	assert_bool(report.contains("LEAF CHANGE")).is_true()
	assert_bool(report.contains("run the game")).is_true()
	var text: String = DiffReviewFormatter.format_text(result)
	assert_bool(text.contains("solo_verdict: LEAF CHANGE")).is_true()


func test_a_one_way_door_stops_before_merge() -> void:
	var result: Dictionary = _review(_deploy_fixture())
	var report: String = DiffReviewFormatter.format_markdown(result)
	assert_bool(report.contains("STOP — irreversible")).is_true()
	assert_bool(report.contains("not a simple revert")).is_true()


func test_a_weakened_assertion_blocks_and_names_itself() -> void:
	var result: Dictionary = _review(_weakened_test_fixture(), true)
	var report: String = DiffReviewFormatter.format_markdown(result)
	assert_bool(report.contains("FIX BEFORE MERGE")).is_true()
	assert_bool(report.contains("a test was weakened")).is_true()


func test_a_feature_gated_change_names_the_kill_switch() -> void:
	var report: String = DiffReviewFormatter.format_markdown({
		"stats": {"file_count": 1, "added": 1, "removed": 0},
		"blocking": [],
		"advisory": [],
		"blast_radius": DiffReviewParser.RADIUS_MEDIUM,
		"trunk_paths": PackedStringArray(),
		"feature_gated": true,
		"changed_paths": PackedStringArray(["Data/json/features.json"]),
	})
	assert_bool(report.contains("flip the staged flag")).is_true()


func test_a_faked_ui_click_blocks_under_strict_and_says_so() -> void:
	var result: Dictionary = _review(_fake_click_fixture(), true)
	assert_int(DiffReviewParser.exit_code(result)).is_equal(1)
	var report: String = DiffReviewFormatter.format_markdown(result)
	assert_bool(report.contains("FIX BEFORE MERGE")).is_true()
	assert_bool(report.contains("fakes a click")).is_true()
	assert_bool(report.contains("do not merge until fixed")).is_true()


func test_a_safety_gate_change_asks_for_a_fresh_review() -> void:
	var result: Dictionary = _review(_gate_fixture())
	var report: String = DiffReviewFormatter.format_markdown(result)
	assert_bool(report.contains("GATE CHANGE")).is_true()
	assert_bool(report.contains("Safety gates changed: yes")).is_true()
	var text: String = DiffReviewFormatter.format_text(result)
	assert_bool(text.contains("solo_gates: changed")).is_true()


func test_a_ci_workflow_edit_counts_as_a_safety_gate_change() -> void:
	var result: Dictionary = _review(_workflow_fixture())
	var report: String = DiffReviewFormatter.format_markdown(result)
	assert_bool(report.contains("Safety gates changed: yes")).is_true()
	assert_bool(report.contains("FRESH AI REVIEW REQUIRED")).is_true()


func test_gate_scripts_the_runbook_names_count_as_safety_gates() -> void:
	var result: Dictionary = _review(_arch_lint_fixture())
	var report: String = DiffReviewFormatter.format_markdown(result)
	assert_bool(report.contains("GATE CHANGE")).is_true()
	assert_bool(report.contains("Safety gates changed: yes")).is_true()


func test_an_ordinary_leaf_change_does_not_claim_a_gate_change() -> void:
	var result: Dictionary = _review(_leaf_fixture())
	var report: String = DiffReviewFormatter.format_markdown(result)
	assert_bool(report.contains("Safety gates changed: no")).is_true()
	var text: String = DiffReviewFormatter.format_text(result)
	assert_bool(text.contains("solo_gates: unchanged")).is_true()


func test_an_empty_report_still_gets_a_verdict() -> void:
	var report: String = DiffReviewFormatter.format_markdown({
		"stats": {"file_count": 0, "added": 0, "removed": 0},
		"blocking": [],
		"advisory": [],
		"blast_radius": DiffReviewParser.RADIUS_LOW,
		"trunk_paths": PackedStringArray(),
		"feature_gated": false,
		"changed_paths": PackedStringArray(),
	})
	assert_bool(report.contains("LOW RISK")).is_true()


func test_every_listed_safety_gate_resolves_to_a_real_path() -> void:
	for gate_path: String in DiffReviewFormatter.SAFETY_GATE_FILES:
		assert_bool(_exists("res://" + gate_path)).override_failure_message(
			"%s is listed as a safety gate but no such file exists, so a rename has" % gate_path
			+ " dropped a gate out of the owner callout."
		).is_true()
	for prefix: String in DiffReviewFormatter.SAFETY_GATE_PREFIXES:
		assert_bool(_exists("res://" + prefix)).override_failure_message(
			"%s is listed as a safety-gate prefix but is not a directory in this tree." % prefix
		).is_true()
