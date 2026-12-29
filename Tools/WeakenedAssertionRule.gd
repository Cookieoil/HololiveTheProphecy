class_name WeakenedAssertionRule
extends RefCounted
## Assertion-strength rule behind Tools/review_diff.gd: a relaxed `GDTest/` matcher is the
## RT-14 shape even when production code changed - a deletion is explained by a production
## edit, but replacing a value check with `is_not_null` never is.
##
## Pure - parsed files in, findings out - so the rule is unit-testable against inline diff
## fixtures, and Tools/DiffReviewParser.gd stays inside the anti-slop file-size ceiling.
## The rule is structural: it reports a weaker replacement or a net loss of assertions.
## Whether a re-shaped assertion is still the right one stays the reviewer's judgement.

#region Constants
const TEST_DIR: String = "GDTest/"
const SCRIPT_SUFFIX: String = ".gd"
const RULE: String = "weakened_assertion"
## Markers that identify an assertion call on one line (`assert_int(x)`, `assert(x)`).
const ASSERT_MARKERS: Array[String] = ["assert_", "assert("]
## Matchers that only prove a value exists, not that it is the one the spec names.
## `is_equal(3)` becoming `is_not_null` is the exact shape this rule exists to catch.
const WEAKER_MATCHERS: Array[String] = [".is_not_null(", ".is_not_empty("]
## Paths the `GDTest/` suites exercise: a change there explains a test update, so the rule
## stays silent. `Tools/` counts because GDTest/ pins the offline tools too.
const CODE_UNDER_TEST_PREFIXES: Array[String] = [
	"Core/", "Managers/", "Scenes/", "Skills/", "Shaders/", "Data/", "Server/", "supabase/", "Tools/",
]
const CODE_UNDER_TEST_FILES: Array[String] = ["project.godot"]
const SHADER_SUFFIXES: Array[String] = [".gdshader", ".gdshaderinc"]
## Characters that make `assert_` the tail of a longer identifier (`_assert_value`).
const IDENTIFIER_CHARS: String = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_"
#endregion

#region Public Methods
## Findings for a parsed diff: `weakened_assertion` on a `GDTest/` file whose diff removes
## an assertion or relaxes it to a weaker matcher while no changed path is code under test.
static func findings(files: Array[Dictionary]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var code_changed: bool = _changes_code_under_test(files)
	for file: Dictionary in files:
		var path_value: String = CodeIndexParser.dict_string(file, "path")
		if not path_value.begins_with(TEST_DIR) or not path_value.ends_with(SCRIPT_SUFFIX):
			continue
		result.append_array(_file_findings(path_value, CodeIndexParser.dict_array(file, "entries"), code_changed))
	return result
#endregion

#region Private Methods
static func _changes_code_under_test(files: Array[Dictionary]) -> bool:
	for file: Dictionary in files:
		if _is_code_under_test(CodeIndexParser.dict_string(file, "path")):
			return true
	return false


static func _is_code_under_test(path_value: String) -> bool:
	if CODE_UNDER_TEST_FILES.has(path_value):
		return true
	for prefix: String in CODE_UNDER_TEST_PREFIXES:
		if path_value.begins_with(prefix):
			return true
	for suffix: String in SHADER_SUFFIXES:
		if path_value.ends_with(suffix):
			return true
	return false


static func _file_findings(path_value: String, entries: Array, code_changed: bool) -> Array[Dictionary]:
	var findings: Array[Dictionary] = []
	var block: Array[Dictionary] = []
	for raw: Variant in entries:
		var entry: Dictionary = _dict(raw)
		var kind: String = CodeIndexParser.dict_string(entry, "kind")
		if kind != "added" and kind != "removed":
			findings.append_array(_flush_block(path_value, block, code_changed))
			block = []
			continue
		if kind == "added" and _starts_new_hunk(block, CodeIndexParser.dict_int(entry, "line")):
			findings.append_array(_flush_block(path_value, block, code_changed))
			block = []
		block.append(entry)
	findings.append_array(_flush_block(path_value, block, code_changed))
	return findings


static func _flush_block(path_value: String, block: Array[Dictionary], code_changed: bool) -> Array[Dictionary]:
	if block.is_empty():
		return []
	return _block_findings(path_value, block, code_changed)


static func _starts_new_hunk(block: Array[Dictionary], line: int) -> bool:
	var last_added: int = 0
	for entry: Dictionary in block:
		if CodeIndexParser.dict_string(entry, "kind") == "added":
			last_added = CodeIndexParser.dict_int(entry, "line")
	if last_added <= 0:
		return false
	return line != last_added + 1


static func _block_findings(path_value: String, block: Array[Dictionary], code_changed: bool) -> Array[Dictionary]:
	var removed: Array[String] = []
	var added: Array[Dictionary] = []
	for entry: Dictionary in block:
		var text: String = CodeIndexParser.line_without_literals(CodeIndexParser.dict_string(entry, "text"))
		if not _calls_assert(text):
			continue
		if CodeIndexParser.dict_string(entry, "kind") == "removed":
			removed.append(text)
		else:
			added.append({"text": text, "line": CodeIndexParser.dict_int(entry, "line")})
	if removed.is_empty():
		return []
	var relaxed: Array[Dictionary] = _relaxed_findings(path_value, removed, added)
	if not relaxed.is_empty():
		return relaxed
	if added.size() < removed.size() and not code_changed:
		var lost: int = removed.size() - added.size()
		var line: int = 0 if added.is_empty() else CodeIndexParser.dict_int(added[0], "line")
		return [_finding(path_value, line,
			"%d assertion line(s) removed with no code-under-test change; fix the code or keep the assertion" % lost)]
	return []


static func _relaxed_findings(path_value: String, removed: Array[String], added: Array[Dictionary]) -> Array[Dictionary]:
	var removed_strong: int = 0
	for text: String in removed:
		if not _is_weak(text):
			removed_strong += 1
	var added_strong: int = 0
	for entry: Dictionary in added:
		if not _is_weak(CodeIndexParser.dict_string(entry, "text")):
			added_strong += 1
	if added_strong >= removed_strong:
		return []
	var findings: Array[Dictionary] = []
	for entry: Dictionary in added:
		if not _is_weak(CodeIndexParser.dict_string(entry, "text")):
			continue
		findings.append(_finding(path_value, CodeIndexParser.dict_int(entry, "line"),
			"assertion relaxed to a weaker matcher; fix the code or keep the value assertion"))
	return findings


static func _calls_assert(text: String) -> bool:
	var stripped: String = text.strip_edges()
	if stripped.begins_with("func ") or stripped.begins_with("static func "):
		return false
	for marker: String in ASSERT_MARKERS:
		var start: int = text.find(marker)
		while start >= 0:
			if start == 0 or not IDENTIFIER_CHARS.contains(text[start - 1]):
				return true
			start = text.find(marker, start + 1)
	return false


static func _is_weak(text: String) -> bool:
	for matcher: String in WEAKER_MATCHERS:
		if text.contains(matcher):
			return true
	return false


static func _finding(path_value: String, line: int, detail: String) -> Dictionary:
	var where: String = path_value if line <= 0 else "%s:%d" % [path_value, line]
	return {
		"severity": "advisory",
		"rule": RULE,
		"path": path_value,
		"line": line,
		"where": where,
		"detail": detail,
	}


static func _dict(raw: Variant) -> Dictionary:
	if raw is Dictionary:
		var value: Dictionary = raw
		return value
	return {}
#endregion
