class_name TrivialAssertionRule
extends RefCounted
## Presence-only test rule behind Tools/review_diff.gd: a newly added `GDTest/` test whose
## every assertion is `is_not_null` / `is_not_empty` proves a value exists, not that it is
## the one the spec names - the tautological half of RT-14 that `weakened_assertion` cannot
## see, because no existing assertion was relaxed.
##
## Pure - parsed files in, findings out - so the rule is unit-testable against inline diff
## fixtures. Advisory only: whether a re-shaped test still names the spec's value stays the
## reviewer's judgement.

#region Constants
const TEST_DIR: String = "GDTest/"
const SCRIPT_SUFFIX: String = ".gd"
const RULE: String = "trivial_new_assertion"
const TEST_PREFIX: String = "test_"
## Markers that identify an assertion call on one line (`assert_int(x)`, `assert(x)`).
const ASSERT_MARKERS: Array[String] = ["assert_", "assert("]
## Matchers that prove presence only; a test whose assertions are all these names no value.
const WEAK_MATCHERS: Array[String] = ["is_not_null", "is_not_empty"]
## Assertion methods that only attach a failure message, never a value check.
const MESSAGE_METHODS: Array[String] = ["override_failure_message", "append_failure_message"]
## Characters that make `assert_` the tail of a longer identifier (`_assert_value`).
const IDENTIFIER_CHARS: String = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_"
#endregion

#region Public Methods
## Findings for a parsed diff: `trivial_new_assertion` on every added `test_*` function whose
## added assertions are all weak matchers.
static func findings(files: Array[Dictionary]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for file: Dictionary in files:
		var path_value: String = CodeIndexParser.dict_string(file, "path")
		if not path_value.begins_with(TEST_DIR) or not path_value.ends_with(SCRIPT_SUFFIX):
			continue
		result.append_array(_file_findings(path_value, CodeIndexParser.dict_array(file, "entries")))
	return result
#endregion

#region Private Methods
static func _file_findings(path_value: String, entries: Array) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for index: int in range(entries.size()):
		var entry: Dictionary = _dict(entries[index])
		if CodeIndexParser.dict_string(entry, "kind") != "added":
			continue
		if not _declared_name(CodeIndexParser.dict_string(entry, "text")).begins_with(TEST_PREFIX):
			continue
		var status: Dictionary = _body_status(entries, index)
		if CodeIndexParser.dict_int(status, "weak") > 0 and CodeIndexParser.dict_int(status, "strong") == 0:
			result.append(_finding(path_value, CodeIndexParser.dict_int(entry, "line"),
				"new test asserts only presence (`is_not_null`/`is_not_empty`), not the value the spec names"))
	return result


static func _body_status(entries: Array, index: int) -> Dictionary:
	var status: Dictionary = {"weak": 0, "strong": 0}
	var in_signature: bool = true
	var cursor: int = index
	while cursor < entries.size():
		var entry: Dictionary = _dict(entries[cursor])
		var kind: String = CodeIndexParser.dict_string(entry, "kind")
		if kind == "removed":
			cursor += 1
			continue
		var text: String = CodeIndexParser.dict_string(entry, "text")
		if cursor > index and not _continues_body(text, in_signature):
			break
		if in_signature and CodeIndexParser.signature_complete(text):
			in_signature = false
		if _calls_assert(text):
			var weak: bool = _is_weak(text)
			if kind == "added":
				var key: String = "weak" if weak else "strong"
				status[key] = CodeIndexParser.dict_int(status, key) + 1
			elif not weak:
				status["strong"] = CodeIndexParser.dict_int(status, "strong") + 1
		cursor += 1
	return status


static func _continues_body(text: String, in_signature: bool) -> bool:
	if text.strip_edges().is_empty():
		return true
	if text.begins_with("\t") or text.begins_with(" "):
		return true
	return in_signature


static func _calls_assert(text: String) -> bool:
	var code: String = _strip_quoted(text).strip_edges()
	if code.begins_with("func ") or code.begins_with("static func ") or code.begins_with("#"):
		return false
	for marker: String in ASSERT_MARKERS:
		var start: int = code.find(marker)
		while start >= 0:
			if start == 0 or not IDENTIFIER_CHARS.contains(code[start - 1]):
				return true
			start = code.find(marker, start + 1)
	return false


static func _is_weak(text: String) -> bool:
	var matchers: Array[String] = _matcher_names(_assertion_tail(_strip_quoted(text)))
	if matchers.is_empty():
		return false
	for matcher: String in matchers:
		if not WEAK_MATCHERS.has(matcher):
			return false
	return true


static func _assertion_tail(code: String) -> String:
	for marker: String in ASSERT_MARKERS:
		var start: int = code.find(marker)
		while start >= 0:
			if start == 0 or not IDENTIFIER_CHARS.contains(code[start - 1]):
				var open_index: int = code.find("(", start)
				if open_index < 0:
					return ""
				return code.substr(_paren_close(code, open_index) + 1)
			start = code.find(marker, start + 1)
	return ""


static func _paren_close(code: String, open_index: int) -> int:
	var depth: int = 0
	for index: int in range(open_index, code.length()):
		var symbol: String = code[index]
		if symbol == "(":
			depth += 1
		elif symbol == ")":
			depth -= 1
			if depth == 0:
				return index
	return code.length() - 1


static func _matcher_names(tail: String) -> Array[String]:
	var names: Array[String] = []
	var index: int = 0
	while index < tail.length():
		if tail[index] != ".":
			index += 1
			continue
		var start: int = index + 1
		var end: int = start
		while end < tail.length() and IDENTIFIER_CHARS.contains(tail[end]):
			end += 1
		if end > start and end < tail.length() and tail[end] == "(":
			var matcher: String = tail.substr(start, end - start)
			if not MESSAGE_METHODS.has(matcher):
				names.append(matcher)
		index = end if end > start else index + 1
	return names


static func _strip_quoted(text: String) -> String:
	var out: String = ""
	var quote: String = ""
	var index: int = 0
	while index < text.length():
		var symbol: String = text[index]
		if quote.is_empty():
			if symbol == "\"" or symbol == "'":
				quote = symbol
			elif symbol == "#":
				break
			else:
				out += symbol
		elif symbol == "\\":
			index += 1
		elif symbol == quote:
			quote = ""
		index += 1
	return out


static func _declared_name(text: String) -> String:
	var rest: String = text
	if rest.begins_with("static func "):
		rest = rest.substr("static func ".length())
	elif rest.begins_with("func "):
		rest = rest.substr("func ".length())
	else:
		return ""
	var open_index: int = rest.find("(")
	if open_index < 0:
		return rest.strip_edges()
	return rest.substr(0, open_index).strip_edges()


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
