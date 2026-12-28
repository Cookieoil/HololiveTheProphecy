class_name StatusRegistry
extends RefCounted
## The mechanical definition of every status, read from res://Data/json/statuses.json.
##
## `statuses.json` is the single source of truth for what a status *does*: `is_debuff`,
## `count_mode`, `tick_kind`, `tick_scale` and `tick_amount`. The localized prose a player
## reads stays in `Skills/KeywordGlossary.gd`, so a `.po` regeneration cannot drop a rule.
## A status with no `tick_kind` only counts down; an id the file does not name ticks nothing.
##
## Loaded lazily and cached, so a headless test can `set_defs()` a fixture and `reset()` the
## cache afterwards without standing a whole database up. `DataLoader.load_database()` seeds it
## from the dictionary it stores on the database, so a reload cannot leave combat on older
## values, and a read that fails is pushed as an error instead of caching an empty table.

#region Constants
const STATUSES_PATH: String = "res://Data/json/statuses.json"
## The count modes a status definition may declare.
const COUNT_MODE_DURATION: String = "duration"
const COUNT_MODE_STACKS: String = "stacks"
const DEFAULT_COUNT_MODE: String = COUNT_MODE_STACKS
const COUNT_MODES: PackedStringArray = [COUNT_MODE_DURATION, COUNT_MODE_STACKS]
## What a status does at the end of a round. `none` only counts down.
const TICK_NONE: String = "none"
const TICK_HEAL: String = "heal"
const TICK_DAMAGE: String = "damage"
## How a tick's amount scales: once per round, or once per stack held.
const TICK_SCALE_FLAT: String = "flat"
const TICK_SCALE_PER_STACK: String = "per_stack"
## Every value `tick_kind` and `tick_scale` may take, so a test can hold the table to it.
const TICK_KINDS: PackedStringArray = [TICK_NONE, TICK_HEAL, TICK_DAMAGE]
const TICK_SCALES: PackedStringArray = [TICK_SCALE_FLAT, TICK_SCALE_PER_STACK]
## The keys this schema owns; a definition may also declare any `ModifierKeys.keys()` entry.
const SCHEMA_KEYS: PackedStringArray = [
	"is_debuff", "count_mode", "tick_kind", "tick_scale", "tick_amount",
]
#endregion

#region Private Variables
static var _defs: Dictionary = {}
static var _loaded: bool = false
#endregion

#region Public Methods
## Every status definition, keyed by status id.
static func all_defs() -> Dictionary:
	_ensure_loaded()
	return _defs


## The definition for one status id, or `{}` when the file does not name it.
static func get_def(status_id: String) -> Dictionary:
	_ensure_loaded()
	var raw: Variant = _defs.get(status_id, {})
	if raw is Dictionary:
		var def: Dictionary = raw
		return def
	return {}


## True when `statuses.json` names `status_id`.
static func has_status(status_id: String) -> bool:
	_ensure_loaded()
	return _defs.has(status_id)


## One integer field of a status definition, or `fallback` when it is absent or not a number.
static func get_def_int(status_id: String, key: String, fallback: int) -> int:
	var def: Dictionary = get_def(status_id)
	if not def.has(key):
		return fallback
	var raw: Variant = def[key]
	if raw is int:
		var value: int = raw
		return value
	if raw is float:
		var float_value: float = raw
		return int(float_value)
	return fallback


## One boolean field of a status definition, or `fallback` when it is absent or not a bool.
static func get_def_bool(status_id: String, key: String, fallback: bool) -> bool:
	var def: Dictionary = get_def(status_id)
	if not def.has(key):
		return fallback
	var raw: Variant = def[key]
	if raw is bool:
		var flag: bool = raw
		return flag
	return fallback


## One string field of a status definition, or `fallback` when it is absent.
static func get_def_string(status_id: String, key: String, fallback: String) -> String:
	var def: Dictionary = get_def(status_id)
	if not def.has(key):
		return fallback
	return str(def[key])


## Replaces the cache with `defs`, so a suite can drive a fixture without a file on disk and
## `DataLoader` can seed the registry from what it stored on the database.
static func set_defs(defs: Dictionary) -> void:
	_defs = defs.duplicate(true)
	_loaded = true


## Reads `path` and caches its definitions, so the shipped file and a fixture share one reader.
## Returns false - leaving the cache untouched - when the file cannot be read or defines no
## statuses, with the reason pushed as an error instead of reading as "every status ticks nothing".
static func load_from(path: String) -> bool:
	var loaded: Variant = _read_file(path)
	if loaded == null:
		return false
	var defs: Dictionary = loaded
	if defs.is_empty():
		push_error("[StatusRegistry] %s defines no statuses" % path)
		return false
	_defs = defs
	_loaded = true
	return true


## Drops the cache, so the next read re-reads `statuses.json`. The dictionary is replaced, not
## cleared: `all_defs()` hands it out, and a caller holding it keeps its snapshot.
static func reset() -> void:
	_defs = {}
	_loaded = false


## Every problem a `statuses.json` bundle has, so a malformed entry is a data error rather
## than a silent no-op at round end.
static func validate(defs: Dictionary) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	var allowed_keys: PackedStringArray = _allowed_keys()
	for raw_id: Variant in defs.keys():
		var status_id: String = str(raw_id)
		var context: String = "statuses.json: '%s'" % status_id
		if status_id != _normalize_id(status_id):
			problems.append("%s: id must be lowercase and trimmed, the form Unit looks it up in" % context)
		var raw_def: Variant = defs[raw_id]
		if not (raw_def is Dictionary):
			problems.append("%s: definition must be an object" % context)
			continue
		var def: Dictionary = raw_def
		problems.append_array(_unknown_key_problems(context, def, allowed_keys))
		problems.append_array(_definition_problems(context, def))
	return problems
#endregion

#region Private Methods
# SYNC: the same rule Unit._normalize_status_id() applies to every lookup id.
static func _normalize_id(status_id: String) -> String:
	return status_id.strip_edges().to_lower()


static func _unknown_key_problems(context: String, def: Dictionary, allowed_keys: PackedStringArray) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	for raw_key: Variant in def.keys():
		var key: String = str(raw_key)
		if not allowed_keys.has(key):
			problems.append("%s: unknown key '%s' (typo?)" % [context, key])
	return problems


static func _definition_problems(context: String, def: Dictionary) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	if not (def.get("is_debuff", null) is bool):
		problems.append("%s: 'is_debuff' must be a bool" % context)
	var count_mode: String = str(def.get("count_mode", ""))
	if not COUNT_MODES.has(count_mode):
		problems.append("%s: 'count_mode' must be one of %s (found '%s')" % [
			context, ", ".join(COUNT_MODES), count_mode
		])
	var tick_kind: String = str(def.get("tick_kind", TICK_NONE))
	if not TICK_KINDS.has(tick_kind):
		problems.append("%s: 'tick_kind' '%s' is not one of %s" % [
			context, tick_kind, ", ".join(TICK_KINDS)
		])
		return problems
	var tick_scale: String = str(def.get("tick_scale", TICK_SCALE_FLAT))
	if not TICK_SCALES.has(tick_scale):
		problems.append("%s: 'tick_scale' '%s' is not one of %s" % [
			context, tick_scale, ", ".join(TICK_SCALES)
		])
	if tick_kind == TICK_NONE:
		if def.has("tick_scale") or def.has("tick_amount"):
			problems.append("%s: declares 'tick_scale'/'tick_amount' with tick_kind '%s'" % [
				context, TICK_NONE
			])
		return problems
	if _positive_whole(def.get("tick_amount", null)) <= 0:
		problems.append("%s: 'tick_amount' must be a positive whole number" % context)
	return problems


# RULE: a fractional tick_amount (2.5) is a data error, not the floor int(float) would apply.
static func _positive_whole(value: Variant) -> int:
	if value is int:
		var int_value: int = value
		return int_value if int_value > 0 else 0
	if value is float:
		var float_value: float = value
		if float_value != floorf(float_value):
			return 0
		var whole: int = int(float_value)
		return whole if whole > 0 else 0
	return 0


static func _allowed_keys() -> PackedStringArray:
	var keys: PackedStringArray = SCHEMA_KEYS.duplicate()
	for key: String in ModifierKeys.keys():
		if not keys.has(key):
			keys.append(key)
	return keys


static func _ensure_loaded() -> void:
	if _loaded:
		return
	load_from(STATUSES_PATH)


# ERR: a failed read pushes the path and reason and returns null; never an empty table.
static func _read_file(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		push_error("[StatusRegistry] missing data file: %s" % path)
		return null
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("[StatusRegistry] cannot open %s (error %d)" % [path, FileAccess.get_open_error()])
		return null
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		push_error("[StatusRegistry] %s does not contain a JSON object at its root" % path)
		return null
	var data: Dictionary = parsed
	return data
#endregion
