class_name DiffReviewTautologyTest
extends GdUnitTestSuite
## Fixture tests for the presence-only test rule behind Tools/review_diff.gd
## (`trivial_new_assertion`): a newly added `GDTest/` test whose only assertions prove a
## value exists (`is_not_null`/`is_not_empty`) rather than naming the value the spec asked
## for - the tautological shape `weakened_assertion` cannot see.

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


func _review(fixture: String) -> Dictionary:
	return DiffReviewParser.review(fixture, {"strict": false})


func _test_file_fixture(body: Array[String]) -> String:
	var lines: Array[String] = [
		"diff --git a/GDTest/ThingTest.gd b/GDTest/ThingTest.gd",
		"--- a/GDTest/ThingTest.gd",
		"+++ b/GDTest/ThingTest.gd",
	]
	lines.append_array(body)
	lines.append("")
	return "\n".join(lines)


func test_a_new_test_asserting_only_presence_is_flagged() -> void:
	var fixture: String = _test_file_fixture([
		"@@ -10,2 +10,4 @@",
		"+func test_thing() -> void:",
		"+\tvar value: Variant = null",
		"+\tassert_object(value).is_not_null()",
	])
	var result: Dictionary = _review(fixture)
	assert_bool(_rules(result).has("trivial_new_assertion")).is_true()
	assert_str(_where(result, "trivial_new_assertion")).is_equal("GDTest/ThingTest.gd:10")


func test_a_new_test_with_a_value_assertion_is_not_flagged() -> void:
	var fixture: String = _test_file_fixture([
		"@@ -10,2 +10,4 @@",
		"+func test_thing() -> void:",
		"+\tvar value: int = 3",
		"+\tassert_int(value).is_equal(3)",
	])
	var result: Dictionary = _review(fixture)
	assert_bool(_rules(result).has("trivial_new_assertion")).is_false()


func test_a_new_test_with_one_weak_and_one_strong_assertion_is_not_flagged() -> void:
	var fixture: String = _test_file_fixture([
		"@@ -10,2 +10,5 @@",
		"+func test_thing() -> void:",
		"+\tvar value: int = 3",
		"+\tassert_object(value).is_not_null()",
		"+\tassert_int(value).is_equal(3)",
	])
	var result: Dictionary = _review(fixture)
	assert_bool(_rules(result).has("trivial_new_assertion")).is_false()


func test_a_new_test_with_no_assertion_stays_assertionless_not_trivial() -> void:
	var fixture: String = _test_file_fixture([
		"@@ -10,2 +10,4 @@",
		"+func test_thing() -> void:",
		"+\tvar value: int = 3",
		"+\tvalue += 1",
	])
	var result: Dictionary = _review(fixture)
	assert_bool(_rules(result).has("assertionless_test")).is_true()
	assert_bool(_rules(result).has("trivial_new_assertion")).is_false()


func test_an_edited_body_inside_an_existing_test_is_not_a_new_test() -> void:
	var fixture: String = _test_file_fixture([
		"@@ -10,4 +10,4 @@",
		" func test_thing() -> void:",
		" \tvar value: Variant = null",
		"-\tassert_object(value).is_not_null()",
		"+\tassert_object(value).is_not_empty()",
	])
	var result: Dictionary = _review(fixture)
	assert_bool(_rules(result).has("trivial_new_assertion")).is_false()


func test_a_renamed_test_does_not_borrow_its_context_assertions() -> void:
	var fixture: String = _test_file_fixture([
		"@@ -10,3 +10,3 @@",
		"-func test_old_name() -> void:",
		"+func test_new_name() -> void:",
		" \tvar value: Variant = null",
		" \tassert_object(value).is_not_null()",
	])
	var result: Dictionary = _review(fixture)
	assert_bool(_rules(result).has("trivial_new_assertion")).is_false()


func test_a_quoted_assertion_mention_does_not_count_as_a_strong_assertion() -> void:
	var fixture: String = _test_file_fixture([
		"@@ -10,2 +10,5 @@",
		"+func test_thing() -> void:",
		"+\tvar value: Variant = null",
		"+\tvar note: String = \"assert_int(value).is_equal(3)\"",
		"+\tassert_object(value).is_not_null()",
	])
	var result: Dictionary = _review(fixture)
	assert_bool(_rules(result).has("trivial_new_assertion")).is_true()


func test_a_weak_assertion_in_a_non_test_file_is_out_of_scope() -> void:
	var fixture: String = "\n".join([
		"diff --git a/Core/Thing.gd b/Core/Thing.gd",
		"--- a/Core/Thing.gd",
		"+++ b/Core/Thing.gd",
		"@@ -10,2 +10,4 @@",
		"+func probe(value: Variant) -> void:",
		"+\tassert_object(value).is_not_null()",
		"",
	])
	var result: Dictionary = _review(fixture)
	assert_bool(_rules(result).has("trivial_new_assertion")).is_false()


func test_a_presence_matcher_chained_with_a_value_matcher_is_strong() -> void:
	var fixture: String = _test_file_fixture([
		"@@ -10,2 +10,4 @@",
		"+func test_thing() -> void:",
		"+\tvar name: String = \"Fireball\"",
		"+\tassert_str(name).is_not_empty().is_equal(\"Fireball\")",
	])
	var result: Dictionary = _review(fixture)
	assert_bool(_rules(result).has("trivial_new_assertion")).is_false()


func test_a_message_override_on_a_presence_assertion_stays_weak() -> void:
	var fixture: String = _test_file_fixture([
		"@@ -10,2 +10,4 @@",
		"+func test_thing() -> void:",
		"+\tvar value: Variant = null",
		"+\tassert_object(value).is_not_null().override_failure_message(\"missing\")",
	])
	var result: Dictionary = _review(fixture)
	assert_bool(_rules(result).has("trivial_new_assertion")).is_true()


func test_a_context_value_assertion_keeps_a_renamed_test_unflagged() -> void:
	var fixture: String = _test_file_fixture([
		"@@ -10,3 +10,4 @@",
		"-func test_old_name() -> void:",
		"+func test_new_name() -> void:",
		" \tvar value: int = 3",
		" \tassert_int(value).is_equal(3)",
		"+\tassert_object(value).is_not_null()",
	])
	var result: Dictionary = _review(fixture)
	assert_bool(_rules(result).has("trivial_new_assertion")).is_false()
