class_name DiffReviewScopeTest
extends GdUnitTestSuite
## Fixture tests for which paths the review rules may read a declaration out of: a GDScript
## rule that fires on a Python test's fixture string reports API surface nobody added, and
## `--strict` then blocks the pull request over a quoted sample.

func _rules(result: Dictionary) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for section: String in ["blocking", "advisory"]:
		for raw: Variant in CodeIndexParser.dict_array(result, section):
			if not (raw is Dictionary):
				continue
			var finding: Dictionary = raw
			names.append(CodeIndexParser.dict_string(finding, "rule"))
	return names


## A `.py` fixture carries GDScript-shaped text in a string literal, so only a `.gd` path can
## declare new API surface.
func test_a_non_gdscript_file_cannot_declare_undocumented_api() -> void:
	var fixture: String = "\n".join([
		"diff --git a/Tools/clone_check_test.py b/Tools/clone_check_test.py",
		"--- a/Tools/clone_check_test.py",
		"+++ b/Tools/clone_check_test.py",
		"@@ -10,1 +10,2 @@",
		" BLOCK = 1",
		"+func run() -> void:",
		"",
	])
	var result: Dictionary = DiffReviewParser.review(fixture, {"strict": false})
	assert_bool(_rules(result).has("undocumented_api")).is_false()
