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
## cache afterwards without standing a whole database up.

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


## Replaces the cache with `defs`, so a suite can drive a fixture without a file on disk.
static func set_defs(defs: Dictionary) -> void:
	_defs = defs.duplicate(true)
	_loaded = true


## Drops the cache, so the next read re-reads `statuses.json`.
static func reset() -> void:
	_defs.clear()
	_loaded = false


## Every problem a `statuses.json` bundle has, so a malformed entry is a data error rather
## than a silent no-op at round end.
static func validate(defs: Dictionary) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	for raw_id: Variant in defs.keys():
		var status_id: String = str(raw_id)
		var context: String = "statuses.json: '%s'" % status_id
		var raw_def: Variant = defs[raw_id]
		if not (raw_def is Dictionary):
			problems.append("%s: definition must be an object" % context)
			continue
		var def: Dictionary = raw_def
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
			continue
		var tick_scale: String = str(def.get("tick_scale", TICK_SCALE_FLAT))
		if not TICK_SCALES.has(tick_scale):
			problems.append("%s: 'tick_scale' '%s' is not one of %s" % [
				context, tick_scale, ", ".join(TICK_SCALES)
			])
		if tick_kind == TICK_NONE:
			continue
		var amount: Variant = def.get("tick_amount", null)
		if _as_int(amount) <= 0:
			problems.append("%s: 'tick_amount' must be a positive whole number" % context)
	return problems
#endregion

#region Private Methods
static func _as_int(value: Variant) -> int:
	if value is int:
		var int_value: int = value
		return int_value
	if value is float:
		var float_value: float = value
		return int(float_value)
	return 0


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_defs = _read_statuses()


static func _read_statuses() -> Dictionary:
	if not FileAccess.file_exists(STATUSES_PATH):
		return {}
	var file: FileAccess = FileAccess.open(STATUSES_PATH, FileAccess.READ)
	if file == null:
		return {}
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return {}
	var data: Dictionary = parsed
	return data
#endregion
