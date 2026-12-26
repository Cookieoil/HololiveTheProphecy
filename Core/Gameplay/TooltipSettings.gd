class_name TooltipSettings
extends RefCounted
## The player's tooltip comfort preferences: how long a pointer rests before a hover slab
## opens, and whether the interface keeps only the tooltips that carry hidden state.
##
## Pure on purpose, like GameplaySettings and AccessibilitySettings: plain values in and
## plain Dictionaries out, so the schema, the save/load round-trip and the fallback for a
## hand-edited file are unit testable headlessly. Scenes/BattleScene/GeneralOptionBinding.gd
## owns it and applies it, and Core/Gameplay/TooltipProfile.gd is the static mirror the
## overlay reads.
##
## The delay is a short list of stops rather than a free number. A slider would promise a
## precision the setting does not have - 0.3 s and 0.33 s feel the same to the eye - and the
## page would have to draw a value nobody can name. Zero is a shipped stop so a player who
## wants the old instant slab keeps it, and it is the first stop rather than a second switch
## because "off" and "the way it shipped" are the same choice.

#region Constants
const SCHEMA_VERSION: int = 1
const FILE_NAME: String = "tooltip_settings.json"
const DEFAULT_PATH: String = "user://" + FILE_NAME
## The delays a player can pick, shortest first: instant, normal, relaxed. Normal and Relaxed
## sit on the desktop-tooltip interval (400-500 ms, 800 ms) rather than a shorter one: a third
## of a second still fires on the pause a pointer takes on the way somewhere else.
const DELAYS: Array[float] = [0.0, 0.45, 0.85]
## The shipped delay: long enough that sweeping the pointer across the HUD never flashes a
## slab, short enough that resting on an icon still answers before the pointer moves on.
const DEFAULT_DELAY: float = 0.45
## Shipped minimal mode: off, so the reduced set is opt-in rather than forced.
const DEFAULT_MINIMAL: bool = false
## What the gauge writes on a stop, in the order of DELAYS.
const DELAY_LABELS: Array[String] = ["Instant", "Normal", "Relaxed"]
#endregion

#region Public Variables
## Where the record is saved. Injectable so tooling never overwrites a real answer.
var storage_path: String = DEFAULT_PATH
## How long the pointer rests on a control before its hover slab opens. Always one of DELAYS.
var hover_delay_sec: float = DEFAULT_DELAY
## True when non-essential hover hints stay shut and only tooltips carrying hidden state -
## a status definition, a recipe, a disabled reason - still open.
var minimal: bool = DEFAULT_MINIMAL
#endregion

#region Lifecycle Methods
func _init(path: String = DEFAULT_PATH) -> void:
	storage_path = path
	restore_defaults()
#endregion


#region Public Methods
## Puts every preference back where it shipped.
func restore_defaults() -> void:
	hover_delay_sec = DEFAULT_DELAY
	minimal = DEFAULT_MINIMAL


## A plain snapshot for the Cancel rollback and for the JSON file.
func to_dict() -> Dictionary:
	return {"hover_delay_sec": hover_delay_sec, "minimal": minimal}


## Restores a snapshot. Only a shipped stop survives, so a hand-edited file cannot leave the
## page with no stop lit and a delay nobody chose.
func apply_dict(snapshot: Dictionary) -> void:
	hover_delay_sec = _read_delay(snapshot)
	minimal = _read_bool(snapshot, "minimal", DEFAULT_MINIMAL)


## The single writer's entry point: take a stop off the gauge. A value between two stops
## snaps to the nearer one rather than being refused, because the gauge can only draw stops.
func set_hover_delay(sec: float) -> void:
	hover_delay_sec = snap_delay(sec)


## Turns minimal mode on or off.
func set_minimal(value: bool) -> void:
	minimal = value


## Which stop the gauge should light.
func delay_index() -> int:
	return index_of(hover_delay_sec)


## True when the record asks for the shipped comfort.
func is_shipped() -> bool:
	return index_of(hover_delay_sec) == index_of(DEFAULT_DELAY) and minimal == DEFAULT_MINIMAL


## The stop nearest `sec`, or the shipped one when the number is off the scale entirely.
static func snap_delay(sec: float) -> float:
	var exact: int = index_of(sec)
	if exact >= 0:
		return DELAYS[exact]
	var best: float = DEFAULT_DELAY
	for stop: float in DELAYS:
		if absf(stop - sec) < absf(best - sec):
			best = stop
	return best


## The index of a stop in DELAYS, or -1 when the number is not one of them.
static func index_of(sec: float) -> int:
	for index: int in range(DELAYS.size()):
		if is_equal_approx(DELAYS[index], sec):
			return index
	return -1


## The stop at an index, and the shipped one for an index off either end.
static func delay_at(index: int) -> float:
	if index < 0 or index >= DELAYS.size():
		return DEFAULT_DELAY
	return DELAYS[index]


## What the gauge writes on a stop. Derived from the index rather than kept in a parallel
## list of strings, because two lists that have to stay the same length drift the moment a
## stop is added to one of them.
static func label_for(sec: float) -> String:
	var index: int = index_of(snap_delay(sec))
	if index < 0:
		index = index_of(DEFAULT_DELAY)
	return DELAY_LABELS[index]


## Loads the record from disk. A missing or corrupt file leaves the defaults in place.
func load_from_path(path: String = "") -> void:
	var target: String = path if not path.is_empty() else storage_path
	if not FileAccess.file_exists(target):
		return
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(target))
	if raw is Dictionary:
		var snapshot: Dictionary = raw
		apply_dict(snapshot)


## Saves the record. Returns false when the file cannot be written.
func save_to_path(path: String = "") -> bool:
	var target: String = path if not path.is_empty() else storage_path
	var file: FileAccess = FileAccess.open(target, FileAccess.WRITE)
	if file == null:
		return false
	var payload: Dictionary = to_dict()
	payload["schema_version"] = SCHEMA_VERSION
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return true
#endregion


#region Private Methods
func _read_delay(snapshot: Dictionary) -> float:
	var raw: Variant = snapshot.get("hover_delay_sec")
	if raw is float or raw is int:
		var number: float = raw
		if index_of(number) >= 0:
			return number
		return snap_delay(number)
	return DEFAULT_DELAY


func _read_bool(snapshot: Dictionary, key: String, fallback: bool) -> bool:
	var raw: Variant = snapshot.get(key)
	if raw is bool:
		var value: bool = raw
		return value
	if raw is int:
		var number: int = raw
		return number != 0
	if raw is float:
		var decimal: float = raw
		return not is_zero_approx(decimal)
	return fallback
#endregion
