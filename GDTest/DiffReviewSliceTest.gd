class_name DiffReviewSliceTest
extends GdUnitTestSuite
## Fixture tests for the shallow-slicing rule behind Tools/review_diff.gd
## (`shallow_slice`): a brand-new `*Helper`/`*Binding` file, or a new script whose public
## methods are mostly one-line pass-throughs, moves a line count instead of owning a
## responsibility - the REDO `.agents/standards/review.md` names.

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


func _new_file_fixture(path_value: String, body: Array[String]) -> String:
	var lines: Array[String] = [
		"diff --git a/%s b/%s" % [path_value, path_value],
		"new file mode 100644",
		"--- /dev/null",
		"+++ b/%s" % path_value,
		"@@ -0,0 +1,%d @@" % body.size(),
	]
	for entry: String in body:
		lines.append("+" + entry)
	lines.append("")
	return "\n".join(lines)


func _passthrough_body(count: int) -> Array[String]:
	var body: Array[String] = ["extends RefCounted", ""]
	var names: Array[String] = ["size", "is_empty", "draw_one", "peek"]
	for index: int in range(count):
		body.append("func %s() -> int:" % names[index])
		body.append("\treturn _deck.%s()" % names[index])
		body.append("")
	return body


func test_a_new_helper_file_is_flagged_as_a_shallow_slice() -> void:
	var fixture: String = _new_file_fixture("Core/DeckHelper.gd", [
		"extends RefCounted",
		"",
		"func clamp_draw(count: int) -> int:",
		"\treturn count",
	])
	var result: Dictionary = _review(fixture)
	assert_bool(_rules(result).has("shallow_slice")).is_true()
	assert_str(_where(result, "shallow_slice")).is_equal("Core/DeckHelper.gd")


func test_a_new_binding_file_is_flagged_as_a_shallow_slice() -> void:
	var fixture: String = _new_file_fixture("Scenes/HUD/HudBinding.gd", [
		"extends RefCounted",
		"",
		"func wire() -> void:",
		"\tpass",
	])
	assert_bool(_rules(_review(fixture)).has("shallow_slice")).is_true()


func test_a_new_script_of_passthrough_methods_is_flagged() -> void:
	var fixture: String = _new_file_fixture("Core/Deck.gd", _passthrough_body(4))
	var result: Dictionary = _review(fixture)
	assert_bool(_rules(result).has("shallow_slice_layer")).is_true()
	assert_str(_where(result, "shallow_slice_layer")).is_equal("Core/Deck.gd")


func _blocking_rules(result: Dictionary) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for raw: Variant in CodeIndexParser.dict_array(result, "blocking"):
		if not (raw is Dictionary):
			continue
		var finding: Dictionary = raw
		names.append(CodeIndexParser.dict_string(finding, "rule"))
	return names


func test_a_passthrough_script_blocks_under_strict() -> void:
	var fixture: String = _new_file_fixture("Core/Deck.gd", _passthrough_body(4))
	var result: Dictionary = DiffReviewParser.review(fixture, {"strict": true})
	assert_bool(_blocking_rules(result).has("shallow_slice_layer")).is_true()


func test_a_helper_name_is_not_blocking_under_strict() -> void:
	var fixture: String = _new_file_fixture("Core/DeckHelper.gd", [
		"extends RefCounted",
		"",
		"func clamp_draw(count: int) -> int:",
		"\treturn count",
	])
	var result: Dictionary = DiffReviewParser.review(fixture, {"strict": true})
	assert_bool(_blocking_rules(result).has("shallow_slice")).is_false()
	assert_bool(_rules(result).has("shallow_slice")).is_true()


func test_a_helper_of_passthroughs_is_blocked_under_strict() -> void:
	var fixture: String = _new_file_fixture("Core/DeckHelper.gd", _passthrough_body(4))
	var result: Dictionary = DiffReviewParser.review(fixture, {"strict": true})
	assert_bool(_blocking_rules(result).has("shallow_slice_layer")).is_true()
	assert_bool(_rules(result).has("shallow_slice")).is_true()


func test_a_new_script_with_real_bodies_is_not_flagged() -> void:
	var fixture: String = _new_file_fixture("Core/Deck.gd", [
		"extends RefCounted",
		"",
		"func clamp_draw(count: int, deck_size: int) -> int:",
		"\tif count < 0:",
		"\t\treturn 0",
		"\tif count > deck_size:",
		"\t\treturn deck_size",
		"\treturn count",
	])
	assert_bool(_rules(_review(fixture)).has("shallow_slice")).is_false()


func test_three_passthrough_methods_stay_under_the_ratio_floor() -> void:
	var fixture: String = _new_file_fixture("Core/Deck.gd", _passthrough_body(3))
	assert_bool(_rules(_review(fixture)).has("shallow_slice")).is_false()


func test_a_mixed_script_below_the_ratio_is_not_flagged() -> void:
	var fixture: String = _new_file_fixture("Core/Deck.gd", [
		"extends RefCounted",
		"",
		"func size() -> int:",
		"\treturn _deck.size()",
		"",
		"func is_empty() -> bool:",
		"\treturn _deck.is_empty()",
		"",
		"func clamp_draw(count: int) -> int:",
		"\tif count < 0:",
		"\t\treturn 0",
		"\treturn count",
		"",
		"func describe() -> String:",
		"\tvar count: int = _deck.size()",
		"\treturn str(count)",
	])
	assert_bool(_rules(_review(fixture)).has("shallow_slice")).is_false()


func test_a_test_file_named_helper_is_out_of_scope() -> void:
	var fixture: String = _new_file_fixture("GDTest/DeckHelper.gd", [
		"extends RefCounted",
		"",
		"func test_thing() -> void:",
		"\tpass",
	])
	assert_bool(_rules(_review(fixture)).has("shallow_slice")).is_false()


func test_a_wrapped_signature_passthrough_still_counts() -> void:
	var fixture: String = _new_file_fixture("Core/Deck.gd", [
		"extends RefCounted",
		"",
		"func size(",
		"\tdeck: Array,",
		") -> int:",
		"\treturn _deck.size()",
		"",
		"func is_empty(",
		"\tdeck: Array,",
		") -> bool:",
		"\treturn _deck.is_empty()",
		"",
		"func draw_one(",
		"\tdeck: Array,",
		") -> int:",
		"\treturn _deck.draw_one()",
		"",
		"func peek(",
		"\tdeck: Array,",
		") -> int:",
		"\treturn _deck.peek()",
	])
	assert_bool(_rules(_review(fixture)).has("shallow_slice_layer")).is_true()


func test_editing_an_existing_helper_is_not_a_new_slice() -> void:
	var fixture: String = "\n".join([
		"diff --git a/Core/DeckHelper.gd b/Core/DeckHelper.gd",
		"--- a/Core/DeckHelper.gd",
		"+++ b/Core/DeckHelper.gd",
		"@@ -1,2 +1,3 @@",
		" extends RefCounted",
		"+var count: int = 1",
		"",
	])
	assert_bool(_rules(_review(fixture)).has("shallow_slice")).is_false()


func test_inline_body_passthroughs_are_counted() -> void:
	var fixture: String = _new_file_fixture("Core/Deck.gd", [
		"extends RefCounted",
		"",
		"func size() -> int: return _deck.size()",
		"",
		"func is_empty() -> bool: return _deck.is_empty()",
		"",
		"func draw_one() -> int: return _deck.draw_one()",
		"",
		"func peek() -> int: return _deck.peek()",
	])
	var result: Dictionary = _review(fixture)
	assert_bool(_rules(result).has("shallow_slice_layer")).is_true()
	assert_str(_where(result, "shallow_slice_layer")).is_equal("Core/Deck.gd")
