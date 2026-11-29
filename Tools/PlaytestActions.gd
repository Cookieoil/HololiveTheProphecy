class_name PlaytestActions
extends RefCounted
## Pure parser for a playtest action script: a list of things a player would do, which
## Tools/PlaytestRunner.gd then performs with real input events.
##
## Two forms are accepted. JSON is the exact one (an array of objects), and the line form
## exists because it is what gets typed at a terminal:
##
##   click #SettingsButton
##   hover #WaveStat
##   drag #Card0 -> #Ally0
##   key F1
##   wait 30
##   shot settings_open.png
##   assert_clickable #EndTurnButton
##   assert_blocked #EndTurnButton
##   dump
##
## Validation is deliberately strict: an unknown action or an unknown key is an error, not
## something to ignore. A silently dropped step would report a green run for a script that
## never ran, which is worse than no script at all.

#region Constants
## Every action a script may use, in the order the help text lists them.
const ACTIONS: PackedStringArray = [
	"click", "hover", "drag", "key", "wait", "shot", "assert_clickable",
	"assert_blocked", "dump",
]
## The keys a step object may carry. Anything else is a typo that would read as "unset",
## so it fails the parse instead.
const STEP_KEYS: PackedStringArray = [
	"action", "target", "from", "to", "key", "frames", "file",
]
## Actions that need a `target`.
const TARGET_ACTIONS: PackedStringArray = ["click", "hover", "assert_clickable", "assert_blocked"]
const DRAG_ARROW: String = "->"
const PNG_SUFFIX: String = ".png"
#endregion

#region Public Methods
## Parses an action script. Returns `{ok, steps, error}`: `steps` is only meaningful when
## `ok` is true, and `error` names the offending line or key.
static func parse(text: String) -> Dictionary:
	var trimmed: String = text.strip_edges()
	if trimmed.is_empty():
		return _fail("the action script is empty")
	if trimmed.begins_with("["):
		return _parse_json(trimmed)
	return _parse_lines(trimmed)


## True when `parse()` accepted the script.
static func ok(parsed: Dictionary) -> bool:
	return parsed.get("ok", false) == true


## Why the script was rejected, in one line.
static func error_of(parsed: Dictionary) -> String:
	var raw: Variant = parsed.get("error", "")
	if raw == null:
		return ""
	return str(raw)


## The parsed steps, as typed dictionaries. Empty when `ok()` is false.
static func steps_of(parsed: Dictionary) -> Array[Dictionary]:
	var raw: Variant = parsed.get("steps", [])
	if not raw is Array:
		return []
	var value: Array = raw
	var steps: Array[Dictionary] = []
	for item: Variant in value:
		if item is Dictionary:
			var step: Dictionary = item
			steps.append(step)
	return steps


## An integer step field, coerced the way JSON needs (every JSON number parses as float).
static func int_of(step: Dictionary, key: String) -> int:
	var value: Variant = step.get(key, 0)
	if value is int:
		var int_value: int = value
		return int_value
	if value is float:
		var float_value: float = value
		return int(float_value)
	if value is String:
		var text: String = value
		return text.to_int() if text.is_valid_int() else 0
	return 0


## The whole supported grammar as one line, for `--help` and for the error a bad action
## gets.
static func usage() -> String:
	return "actions: " + ", ".join(ACTIONS)


## Validates one step. Returns an empty string when the step is usable, otherwise the
## reason, which the caller attaches to the line or step number.
static func validate(step: Dictionary) -> String:
	var action: String = _text(step, "action")
	if action.is_empty():
		return "a step needs an 'action'"
	if not action in ACTIONS:
		return "unknown action '%s' (%s)" % [action, usage()]
	for raw_key: Variant in step.keys():
		var key: String = str(raw_key)
		if not key in STEP_KEYS:
			return "unknown key '%s' on a %s step" % [key, action]
	if action in TARGET_ACTIONS and _text(step, "target").is_empty():
		return "%s needs a 'target'" % action
	if action == "drag" and (_text(step, "from").is_empty() or _text(step, "to").is_empty()):
		return "drag needs both 'from' and 'to'"
	if action == "key" and _text(step, "key").is_empty():
		return "key needs a 'key' name"
	if action == "wait" and int_of(step, "frames") <= 0:
		return "wait needs a positive 'frames'"
	if action == "shot" and not _text(step, "file").ends_with(PNG_SUFFIX):
		return "shot needs a 'file' ending in %s" % PNG_SUFFIX
	return ""
#endregion

#region Private Methods
static func _fail(message: String) -> Dictionary:
	return {"ok": false, "steps": [], "error": message}


static func _parse_json(text: String) -> Dictionary:
	var json: JSON = JSON.new()
	var err: Error = json.parse(text)
	if err != OK:
		return _fail("the JSON action script did not parse: %s (line %d)" % [
			json.get_error_message(), json.get_error_line()
		])
	var parsed: Variant = json.data
	if not parsed is Array:
		return _fail("the JSON action script must be an array of steps")
	var raw_steps: Array = parsed
	var steps: Array[Dictionary] = []
	for index: int in raw_steps.size():
		var raw: Variant = raw_steps[index]
		if not raw is Dictionary:
			return _fail("step %d is not an object" % (index + 1))
		var step: Dictionary = raw
		var error: String = validate(step)
		if not error.is_empty():
			return _fail("step %d: %s" % [index + 1, error])
		steps.append(step)
	if steps.is_empty():
		return _fail("the action script has no steps")
	return {"ok": true, "steps": steps, "error": ""}


static func _parse_lines(text: String) -> Dictionary:
	var lines: PackedStringArray = text.split("\n")
	var steps: Array[Dictionary] = []
	for index: int in lines.size():
		var line: String = lines[index].strip_edges()
		if line.is_empty():
			continue
		var step: Dictionary = _parse_line(line)
		var error: String = _text(step, "error") if step.has("error") else validate(step)
		if not error.is_empty():
			return _fail("line %d: %s" % [index + 1, error])
		steps.append(step)
	if steps.is_empty():
		return _fail("the action script has no steps")
	return {"ok": true, "steps": steps, "error": ""}


static func _parse_line(line: String) -> Dictionary:
	var words: PackedStringArray = line.split(" ", false)
	if words.is_empty():
		return {"error": "the line is empty"}
	var action: String = words[0]
	if not action in ACTIONS:
		return {"error": "unknown action '%s' (%s)" % [action, usage()]}
	if action == "dump":
		return {"action": action}
	if words.size() < 2:
		return {"error": "%s needs an argument" % action}
	if action == "drag":
		return _parse_drag(words)
	if action == "key":
		return {"action": action, "key": _word(words, 1)}
	if action == "wait":
		return {"action": action, "frames": _word(words, 1).to_int()}
	if action == "shot":
		return {"action": action, "file": _word(words, 1)}
	return {"action": action, "target": _word(words, 1)}


static func _parse_drag(words: PackedStringArray) -> Dictionary:
	var arrow: int = words.find(DRAG_ARROW)
	if arrow != 2 or words.size() < 4:
		return {"error": "drag needs the form 'drag <from> %s <to>'" % DRAG_ARROW}
	return {"action": "drag", "from": words[1], "to": words[3]}


static func _word(words: PackedStringArray, index: int) -> String:
	return words[index] if index < words.size() else ""


static func _text(step: Dictionary, key: String) -> String:
	var raw: Variant = step.get(key, "")
	if raw == null:
		return ""
	return str(raw).strip_edges()
#endregion
