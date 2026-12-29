class_name DiffReviewAssertionTest
extends GdUnitTestSuite
## Fixture tests for the assertion-strength rule behind Tools/review_diff.gd
## (`weakened_assertion`): a test-only diff that deletes an assertion or relaxes it to a
## weaker matcher while no code under test changed - the RT-14 shape.
##
## Split out of GDTest/DiffReviewTest.gd, which is already at the repository's 900-line
## file ceiling; the rule lives in Tools/WeakenedAssertionRule.gd so the parser stays under it.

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


func _test_file_fixture(body: Array[String]) -> String:
	var lines: Array[String] = [
		"diff --git a/GDTest/ThingTest.gd b/GDTest/ThingTest.gd",
		"--- a/GDTest/ThingTest.gd",
		"+++ b/GDTest/ThingTest.gd",
	]
	lines.append_array(body)
	lines.append("")
	return "\n".join(lines)


func _relax_body() -> Array[String]:
	return [
		"@@ -10,3 +10,3 @@",
		" func test_thing() -> void:",
		" \tvar value: int = 1",
		"-\tassert_int(value).is_equal(3)",
		"+\tassert_int(value).is_not_null()",
	]


func test_relaxing_a_value_assertion_to_not_null_is_flagged() -> void:
	var result: Dictionary = _review(_test_file_fixture(_relax_body()))
	assert_bool(_rules(result).has("weakened_assertion")).is_true()
	assert_str(_where(result, "weakened_assertion")).is_equal("GDTest/ThingTest.gd:12")


func test_deleting_an_assertion_with_no_production_change_is_flagged() -> void:
	var fixture: String = _test_file_fixture([
		"@@ -10,3 +10,2 @@",
		" func test_thing() -> void:",
		" \tvar value: int = 1",
		"-\tassert_int(value).is_equal(3)",
	])
	var result: Dictionary = _review(fixture)
	assert_bool(_rules(result).has("weakened_assertion")).is_true()
	assert_str(_where(result, "weakened_assertion")).is_equal("GDTest/ThingTest.gd")


func _changed_code_fixture(
	path_value: String, declaration: String, before: String, after: String, test_body: Array[String]
) -> String:
	var lines: Array[String] = [
		"diff --git a/%s b/%s" % [path_value, path_value],
		"--- a/%s" % path_value,
		"+++ b/%s" % path_value,
		"@@ -1,2 +1,2 @@",
		declaration,
		"-\t%s" % before,
		"+\t%s" % after,
		"diff --git a/GDTest/ThingTest.gd b/GDTest/ThingTest.gd",
		"--- a/GDTest/ThingTest.gd",
		"+++ b/GDTest/ThingTest.gd",
	]
	lines.append_array(test_body)
	lines.append("")
	return "\n".join(lines)


func _relaxed_fixture(path_value: String, declaration: String) -> String:
	return _changed_code_fixture(path_value, declaration, "return 3", "return 6", [
		"@@ -10,3 +10,3 @@",
		" func test_thing() -> void:",
		" \tvar value: int = 1",
		"-\tassert_int(value).is_equal(3)",
		"+\tassert_int(value).is_not_null()",
	])


func test_a_production_change_does_not_hide_a_relaxed_matcher() -> void:
	var fixture: String = _relaxed_fixture("Core/Thing.gd", " func value() -> int:")
	assert_bool(_rules(_review(fixture)).has("weakened_assertion")).is_true()


func test_a_production_change_explains_a_deleted_assertion() -> void:
	var fixture: String = _changed_code_fixture("Core/Thing.gd", " func value() -> int:",
		"return 3", "return 6", [
		"@@ -10,3 +10,2 @@",
		" func test_thing() -> void:",
		" \tvar value: int = 1",
		"-\tassert_int(value).is_equal(3)",
	])
	assert_bool(_rules(_review(fixture)).has("weakened_assertion")).is_false()


func test_tightening_an_assertion_is_not_flagged() -> void:
	var fixture: String = _test_file_fixture([
		"@@ -10,3 +10,3 @@",
		" func test_thing() -> void:",
		" \tvar value: int = 1",
		"-\tassert_int(value).is_not_null()",
		"+\tassert_int(value).is_equal(3)",
	])
	assert_bool(_rules(_review(fixture)).has("weakened_assertion")).is_false()


func test_non_assertion_or_quoted_mentions_are_not_counted() -> void:
	var value_change: String = _test_file_fixture([
		"@@ -10,2 +10,2 @@",
		" func test_thing() -> void:",
		"-\tvar value: int = 1",
		"+\tvar value: int = 2",
	])
	assert_bool(_rules(_review(value_change)).has("weakened_assertion")).is_false()
	var quoted: String = _test_file_fixture([
		"@@ -10,3 +10,3 @@",
		" func test_thing() -> void:",
		"-\tvar message: String = \"assert_int(value).is_equal(3)\"",
		"+\tvar message: String = \"assert_int(value).is_not_null()\"",
	])
	assert_bool(_rules(_review(quoted)).has("weakened_assertion")).is_false()


func test_a_new_test_adding_assertions_is_not_flagged() -> void:
	var fixture: String = _test_file_fixture([
		"@@ -1,1 +1,4 @@",
		" pass",
		"+\tfunc test_added() -> void:",
		"+\t\tassert_int(1).is_equal(1)",
	])
	assert_bool(_rules(_review(fixture)).has("weakened_assertion")).is_false()


func test_weakened_assertion_is_advisory_until_strict() -> void:
	var advisory: Dictionary = _review(_test_file_fixture(_relax_body()))
	assert_int(DiffReviewParser.exit_code(advisory)).is_equal(0)
	var strict: Dictionary = _review(_test_file_fixture(_relax_body()), true)
	assert_int(DiffReviewParser.exit_code(strict)).is_equal(1)
	assert_bool(_rules(strict).has("weakened_assertion")).is_true()


func test_deleting_an_assertion_while_adding_a_test_elsewhere_is_flagged() -> void:
	var fixture: String = _test_file_fixture([
		"@@ -10,3 +10,2 @@",
		" func test_thing() -> void:",
		" \tvar value: int = 1",
		"-\tassert_int(value).is_equal(3)",
		"@@ -20,2 +19,4 @@",
		" func test_other() -> void:",
		"+\tassert_int(1).is_equal(1)",
		"+\tassert_int(2).is_equal(2)",
	])
	var result: Dictionary = _review(fixture)
	assert_bool(_rules(result).has("weakened_assertion")).is_true()
	assert_str(_where(result, "weakened_assertion")).is_equal("GDTest/ThingTest.gd")


func test_a_new_test_above_a_relaxed_assertion_does_not_hide_it() -> void:
	var fixture: String = _test_file_fixture([
		"@@ -1,4 +1,6 @@",
		" pass",
		"+\tfunc test_new() -> void:",
		"+\t\tassert_int(0).is_equal(0)",
		" func test_thing() -> void:",
		" \tvar value: int = 1",
		"-\tassert_int(value).is_equal(3)",
		"+\tassert_int(value).is_not_null()",
	])
	var result: Dictionary = _review(fixture)
	assert_bool(_rules(result).has("weakened_assertion")).is_true()
	assert_str(_where(result, "weakened_assertion")).is_equal("GDTest/ThingTest.gd:6")


func test_a_tools_change_does_not_hide_a_relaxed_matcher() -> void:
	var fixture: String = _relaxed_fixture("Tools/ThingRule.gd", " static func value() -> int:")
	assert_bool(_rules(_review(fixture)).has("weakened_assertion")).is_true()


func test_helper_declarations_and_calls_named_assert_are_not_counted() -> void:
	var declared: String = _test_file_fixture([
		"@@ -10,3 +10,2 @@",
		" func test_thing() -> void:",
		"-\tfunc assert_value(value: int) -> void:",
	])
	assert_bool(_rules(_review(declared)).has("weakened_assertion")).is_false()
	var called: String = _test_file_fixture([
		"@@ -10,3 +10,2 @@",
		" func test_thing() -> void:",
		"-\t\t_assert_value(value)",
	])
	assert_bool(_rules(_review(called)).has("weakened_assertion")).is_false()


func test_adding_a_guard_above_a_kept_assertion_is_not_flagged() -> void:
	var fixture: String = _test_file_fixture([
		"@@ -10,2 +10,3 @@",
		" func test_thing() -> void:",
		"-\tassert_int(value).is_equal(3)",
		"+\tassert_object(value).is_not_null()",
		"+\tassert_int(value).is_equal(3)",
	])
	assert_bool(_rules(_review(fixture)).has("weakened_assertion")).is_false()


func test_relaxing_one_of_two_assertions_in_a_block_is_flagged() -> void:
	var fixture: String = _test_file_fixture([
		"@@ -10,4 +10,4 @@",
		" func test_thing() -> void:",
		"-\tassert_int(value).is_equal(3)",
		"-\tassert_int(other).is_equal(5)",
		"+\tassert_int(value).is_not_null()",
		"+\tassert_int(other).is_equal(5)",
	])
	var result: Dictionary = _review(fixture)
	assert_bool(_rules(result).has("weakened_assertion")).is_true()
	assert_str(_where(result, "weakened_assertion")).is_equal("GDTest/ThingTest.gd:11")
