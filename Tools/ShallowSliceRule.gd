class_name ShallowSliceRule
extends RefCounted
## Shallow-slicing rule behind Tools/review_diff.gd: a brand-new `*Helper`/`*Binding`/
## `*Utils` file, or a new script whose public methods are mostly one-line pass-throughs,
## moves a line count instead of owning a responsibility - the shape
## `.agents/standards/review.md` calls a REDO.
##
## Pure - parsed files in, findings out - so the rule is unit-testable against inline diff
## fixtures. Advisory: the reviewer judges whether the interface actually shrank.

#region Constants
const RULE: String = "shallow_slice"
## The pass-through shape, which `--strict` promotes to blocking: it is a measured ratio, not a name.
const RULE_LAYER: String = "shallow_slice_layer"
const SCRIPT_SUFFIX: String = ".gd"
const GAME_PREFIXES: Array[String] = ["Core/", "Managers/", "Scenes/", "Skills/"]
## Basename suffixes that name a file for what it does to another file, not what it owns.
const SLICE_SUFFIXES: Array[String] = ["Helper", "Binding", "Utils", "Util", "Wrapper"]
## How many public methods a new script needs before a pass-through ratio is read.
const MIN_PUBLIC_METHODS: int = 4
const PASSTHROUGH_RATIO: float = 0.6
#endregion

#region Public Methods
## Findings for a parsed diff: `shallow_slice` on a new game script born as a helper or
## made mostly of one-line delegations.
static func findings(files: Array[Dictionary]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for file: Dictionary in files:
		var path_value: String = CodeIndexParser.dict_string(file, "path")
		if not _is_new_game_script(file, path_value):
			continue
		result.append_array(_file_findings(path_value, CodeIndexParser.dict_array(file, "entries")))
	return result
#endregion

#region Private Methods
static func _is_new_game_script(file: Dictionary, path_value: String) -> bool:
	if not CodeIndexParser.dict_bool(file, "is_new") or not path_value.ends_with(SCRIPT_SUFFIX):
		return false
	for prefix: String in GAME_PREFIXES:
		if path_value.begins_with(prefix):
			return true
	return false


static func _file_findings(path_value: String, entries: Array) -> Array[Dictionary]:
	var stem: String = path_value.get_file().get_basename()
	var found: Array[Dictionary] = []
	for suffix: String in SLICE_SUFFIXES:
		if stem.ends_with(suffix):
			found.append(_finding(path_value, RULE,
				"new `%s` file: a file born as a helper is usually a shallow slice - extract a domain owner or reuse the existing one" % suffix))
			break
	var counts: Dictionary = _passthrough_counts(entries)
	var public_count: int = CodeIndexParser.dict_int(counts, "public")
	if public_count < MIN_PUBLIC_METHODS:
		return found
	var ratio: float = float(CodeIndexParser.dict_int(counts, "passthrough")) / float(public_count)
	if ratio >= PASSTHROUGH_RATIO:
		found.append(_finding(path_value, RULE_LAYER,
			"new script's public methods are %d%% one-line pass-throughs - an indirection layer that owns no behaviour" % roundi(ratio * 100.0)))
	return found


static func _passthrough_counts(entries: Array) -> Dictionary:
	var counts: Dictionary = {"public": 0, "passthrough": 0}
	var index: int = 0
	while index < entries.size():
		var entry: Dictionary = _dict(entries[index])
		var declared: String = ""
		if CodeIndexParser.dict_string(entry, "kind") == "added":
			declared = _declared_name(CodeIndexParser.dict_string(entry, "text"))
		if declared.is_empty():
			index += 1
			continue
		var signature: String = CodeIndexParser.dict_string(entry, "text")
		index += 1
		while index < entries.size() and not _signature_complete(signature):
			signature += " " + CodeIndexParser.dict_string(_dict(entries[index]), "text")
			index += 1
		var body: Array[String] = []
		var inline_body: String = _inline_body(signature)
		if not inline_body.is_empty():
			body.append(inline_body)
		while index < entries.size():
			var next_text: String = CodeIndexParser.dict_string(_dict(entries[index]), "text")
			if not _is_body_line(next_text):
				break
			var code_line: String = _code_text(next_text)
			if not code_line.is_empty():
				body.append(code_line)
			index += 1
		if declared.begins_with("_"):
			continue
		counts["public"] = CodeIndexParser.dict_int(counts, "public") + 1
		if _is_passthrough(body):
			counts["passthrough"] = CodeIndexParser.dict_int(counts, "passthrough") + 1
	return counts


static func _signature_complete(signature: String) -> bool:
	if CodeIndexParser.signature_complete(signature):
		return true
	return not _inline_body(signature).is_empty()


static func _inline_body(signature: String) -> String:
	var end: int = _header_end(signature)
	if end < 0:
		return ""
	return _code_text(signature.substr(end + 1))


static func _header_end(signature: String) -> int:
	var depth: int = 0
	var quote: String = ""
	for index: int in range(signature.length()):
		var symbol: String = signature[index]
		if not quote.is_empty():
			if symbol == quote:
				quote = ""
			continue
		if symbol == "\"" or symbol == "'":
			quote = symbol
			continue
		if symbol == "#":
			return -1
		if symbol == "(" or symbol == "[" or symbol == "{":
			depth += 1
		elif symbol == ")" or symbol == "]" or symbol == "}":
			depth -= 1
		elif symbol == ":" and depth == 0:
			return index
	return -1


static func _is_body_line(text: String) -> bool:
	if text.strip_edges().is_empty():
		return true
	return text.begins_with("\t") or text.begins_with(" ")


static func _is_passthrough(body: Array[String]) -> bool:
	if body.size() != 1:
		return false
	var text: String = body[0].strip_edges()
	if text.begins_with("return "):
		text = text.substr("return ".length()).strip_edges()
	if not text.ends_with(")"):
		return false
	var open_index: int = text.find("(")
	if open_index <= 0 or text.find("(", open_index + 1) >= 0:
		return false
	var callee: String = text.substr(0, open_index).strip_edges()
	return not callee.is_empty() and not callee.contains(" ") and not callee.contains("[")


static func _code_text(text: String) -> String:
	var quote: String = ""
	var index: int = 0
	while index < text.length():
		var symbol: String = text[index]
		if symbol == quote:
			quote = ""
		elif quote.is_empty() and (symbol == "\"" or symbol == "'"):
			quote = symbol
		elif quote.is_empty() and symbol == "#":
			return text.substr(0, index).strip_edges()
		index += 1
	return text.strip_edges()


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


static func _finding(path_value: String, rule: String, detail: String) -> Dictionary:
	return {
		"severity": "advisory",
		"rule": rule,
		"path": path_value,
		"line": 0,
		"where": path_value,
		"detail": detail,
	}


static func _dict(raw: Variant) -> Dictionary:
	if raw is Dictionary:
		var value: Dictionary = raw
		return value
	return {}
#endregion
