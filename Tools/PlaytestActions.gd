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
##   drag_by field:DebugMenuPopup:header 240,-120
##   click field:SettingsPopup:graphics_view.fullscreen_check
##   scrub slider:Music 0.75
##   tab DebugMenuPopup:Units
##   click keycap:end_turn
##   click quickcast:card_1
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
	"click", "hover", "drag", "drag_by", "scrub", "tab", "key", "wait", "shot",
	"assert_clickable", "assert_blocked", "record", "dump",
]
## The keys a step object may carry. Anything else is a typo that would read as "unset",
## so it fails the parse instead.
const STEP_KEYS: PackedStringArray = [
	"action", "target", "from", "to", "key", "frames", "file", "delta", "value",
	"name", "stride", "watch",
]
## Frames between two captured PNGs of a `record` step when the step names no stride.
const RECORD_DEFAULT_STRIDE: int = 3
## Longest `record` name: it becomes one directory under the output tree.
const RECORD_MAX_NAME: int = 40
const RECORD_NAME_EXTRA: String = "._-"
## Actions that need a `target`.
const TARGET_ACTIONS: PackedStringArray = [
	"click", "hover", "assert_clickable", "assert_blocked", "tab", "scrub",
]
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


## How far a gesture moves: `"dx,dy"` in the line form, or `{"x": dx, "y": dy}` in JSON.
static func delta_of(step: Dictionary) -> Vector2:
	var value: Variant = step.get("delta", "")
	if value is Dictionary:
		var pair: Dictionary = value
		return Vector2(_number(pair.get("x", 0.0)), _number(pair.get("y", 0.0)))
	var parts: PackedStringArray = str(value).split(",", false)
	if parts.size() != 2:
		return Vector2.ZERO
	return Vector2(parts[0].to_float(), parts[1].to_float())


## How far along its track a scrub goes: `"0.75"` in the line form, a number in JSON. The
## value is normalised, so a script says "about three quarters" rather than naming pixels.
static func ratio_of(step: Dictionary) -> float:
	return _number(step.get("value", 0.0))


## The folder a `record` step writes its frames and trace into.
static func record_name_of(step: Dictionary) -> String:
	return _text(step, "name")


## Frames between two captured PNGs. Every frame is still sampled into the trace, so a stride
## of 3 keeps every pop while spending a third of the images on a 90-frame window.
static func record_stride_of(step: Dictionary) -> int:
	if not step.has("stride"):
		return RECORD_DEFAULT_STRIDE
	return int_of(step, "stride")


## What a `record` step follows: the same player-facing shorthands a gesture takes (`card:0`,
## `enemy:1`), so a trace names the thing the player saw rather than a node path. `watch=a,b`
## in the line form, a list of strings in JSON.
static func watch_of(step: Dictionary) -> PackedStringArray:
	return _text_list(step.get("watch"))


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
	return _missing_field(action, step)


# What the action still needs to run: its required fields, or "" when it has them all.
static func _missing_field(action: String, step: Dictionary) -> String:
	if action in TARGET_ACTIONS and _text(step, "target").is_empty():
		return "%s needs a 'target'" % action
	if action == "drag" and (_text(step, "from").is_empty() or _text(step, "to").is_empty()):
		return "drag needs both 'from' and 'to'"
	if action == "drag_by" and _text(step, "target").is_empty():
		return "drag_by needs a 'target'"
	if action == "drag_by" and not _has_delta(step):
		return "drag_by needs a 'delta' like 40,-30"
	if action == "scrub" and not _has_ratio(step):
		return "scrub needs a 'value' between 0 and 1, like 0.75"
	if action == "tab" and not _text(step, "target").contains(":"):
		return "tab needs a 'target' like DebugMenuPopup:Units"
	if action == "key" and _text(step, "key").is_empty():
		return "key needs a 'key' name"
	if action == "wait" and int_of(step, "frames") <= 0:
		return "wait needs a positive 'frames'"
	if action == "shot" and not _text(step, "file").ends_with(PNG_SUFFIX):
		return "shot needs a 'file' ending in %s" % PNG_SUFFIX
	if action == "record":
		return _record_error(step)
	return ""


# A record names a directory, so a name that is not one path segment would write outside the
# capture tree - and `..` is the spelling that makes that a silent escape rather than a typo.
static func _record_error(step: Dictionary) -> String:
	var name: String = record_name_of(step)
	if name.is_empty():
		return "record needs a 'name' for its output folder"
	if not _is_safe_name(name):
		return "record name '%s' must be letters, digits, dot, dash or underscore, and start with a letter or digit" % name
	if int_of(step, "frames") <= 0:
		return "record needs a positive 'frames' count"
	if step.has("stride") and int_of(step, "stride") <= 0:
		return "record stride must be a positive frame count"
	var watched: PackedStringArray = watch_of(step)
	if step.has("watch") and watched.is_empty():
		return "record 'watch' names at least one target"
	return ""


static func _is_safe_name(name: String) -> bool:
	if name.is_empty() or name.length() > RECORD_MAX_NAME:
		return false
	if not _is_name_char(name.substr(0, 1)):
		return false
	if name.substr(0, 1) in RECORD_NAME_EXTRA:
		return false
	for index: int in range(1, name.length()):
		if not _is_name_char(name.substr(index, 1)):
			return false
	return true


static func _is_name_char(character: String) -> bool:
	if character.length() != 1:
		return false
	var code: int = character.unicode_at(0)
	var digit: bool = code >= 0x30 and code <= 0x39
	var upper: bool = code >= 0x41 and code <= 0x5A
	var lower: bool = code >= 0x61 and code <= 0x7A
	return digit or upper or lower or character in RECORD_NAME_EXTRA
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
	if action == "record":
		return _parse_record(words)
	if action == "drag_by":
		return _parse_pair(action, "delta", words)
	if action == "scrub":
		return _parse_pair(action, "value", words)
	if action == "key":
		return {"action": action, "key": _word(words, 1)}
	if action == "wait":
		return {"action": action, "frames": _word(words, 1).to_int()}
	if action == "shot":
		return {"action": action, "file": _word(words, 1)}
	return {"action": action, "target": _word(words, 1)}


# An action shaped `<action> <target> <number>`: a panel dragged by a delta, a slider
# scrubbed to a ratio.
static func _parse_pair(action: String, field: String, words: PackedStringArray) -> Dictionary:
	var step: Dictionary = {"action": action, "target": _word(words, 1), field: _word(words, 2)}
	if words.size() > 3:
		step["error"] = "%s takes a target and a %s" % [action, field]
	return step


static func _has_delta(step: Dictionary) -> bool:
	var value: Variant = step.get("delta", "")
	if value is Dictionary:
		return true
	var parts: PackedStringArray = str(value).strip_edges().split(",", false)
	return parts.size() == 2 and parts[0].is_valid_float() and parts[1].is_valid_float()


# Present *and* a number: a ratio of 0.0 is a real instruction (scrub to the left end), so
# an absent value and a zero must not read the same.
static func _has_ratio(step: Dictionary) -> bool:
	if not step.has("value"):
		return false
	return str(step.get("value", "")).strip_edges().is_valid_float()


static func _number(value: Variant) -> float:
	if value is int:
		var int_value: int = value
		return float(int_value)
	if value is float:
		var float_value: float = value
		return float_value
	return str(value).to_float()


static func _parse_drag(words: PackedStringArray) -> Dictionary:
	var arrow: int = words.find(DRAG_ARROW)
	if arrow != 2 or words.size() < 4:
		return {"error": "drag needs the form 'drag <from> %s <to>'" % DRAG_ARROW}
	return {"action": "drag", "from": words[1], "to": words[3]}


# `record <name> <frames> [stride=N] [watch=a,b]`: the two positionals come first and the
# `key=value` tokens may follow in any order, so a script reads left to right the way the
# command it mirrors would.
static func _parse_record(words: PackedStringArray) -> Dictionary:
	var step: Dictionary = {"action": "record"}
	var positional: int = 0
	for index: int in range(1, words.size()):
		var word: String = words[index]
		if word.contains("="):
			var pair: PackedStringArray = word.split("=", true, 1)
			if not pair[0] in ["stride", "watch"]:
				return {"error": "record does not take '%s' (only stride= and watch=)" % pair[0]}
			step[pair[0]] = pair[1] if pair.size() > 1 else ""
			continue
		if positional == 0:
			step["name"] = word
		elif positional == 1:
			step["frames"] = word.to_int()
		else:
			return {"error": "record takes a name, a frame count, stride= and watch="}
		positional += 1
	return step


static func _word(words: PackedStringArray, index: int) -> String:
	return words[index] if index < words.size() else ""


static func _text(step: Dictionary, key: String) -> String:
	var raw: Variant = step.get(key, "")
	if raw == null:
		return ""
	return str(raw).strip_edges()


# One target list either way it is spelled: JSON sends an array, the line form a
# comma-joined word, and both must yield the same names in the same order.
static func _text_list(value: Variant) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	# `str(null)` is the literal `<null>`, which would read as one target named after a bug.
	if value == null:
		return names
	if value is Array:
		var items: Array = value
		for item: Variant in items:
			var item_text: String = str(item).strip_edges()
			if not item_text.is_empty():
				names.append(item_text)
		return names
	for part: String in str(value).split(",", false):
		var text: String = part.strip_edges()
		if not text.is_empty():
			names.append(text)
	return names
#endregion
