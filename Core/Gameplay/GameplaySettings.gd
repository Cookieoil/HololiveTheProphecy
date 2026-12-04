class_name GameplaySettings
extends RefCounted
## The player's gameplay preferences, starting with Battle Speed: the record behind the
## speed gauge on the General page.
##
## Pure on purpose, like LanguageSettings and AccessibilitySettings: plain values in and
## plain Dictionaries out, so the schema, the save/load round-trip and the fallback for a
## hand-edited file are unit testable headlessly. Scenes/BattleScene/GeneralOptionBinding.gd
## owns it and applies it, and Core/Gameplay/BattleSpeedProfile.gd is the static mirror the
## animators read.
##
## The record is its own file rather than a field on LanguageSettings because the two
## answer different questions: the language record is what the interface reads in, and this
## one is how fast the battle plays. A player who resets one must not silently reset the
## other, and Cancel on the General page has to roll back only the half that moved.
##
## Speed is a short list of stops rather than a free number. A slider would promise a
## precision the pacing does not have - 1.1x and 1.15x animate the same to the eye - and the
## page would have to draw a value nobody can name; five stops are what the eye can tell
## apart, and 1.0 is the shipped pace, so "off" and "the pace it was authored at" are the
## same stop instead of a second switch the player also has to get right.

#region Constants
const SCHEMA_VERSION: int = 2
const FILE_NAME: String = "gameplay_settings.json"
const DEFAULT_PATH: String = "user://" + FILE_NAME
## The speeds a player can pick, slowest first. All exact binary fractions, so a stored
## value and a shipped stop compare equal without an epsilon and no stop drifts through JSON.
const SPEEDS: Array[float] = [1.0, 1.25, 1.5, 1.75, 2.0]
## The shipped pace: every animation and hold at the length it was authored.
const DEFAULT_SPEED: float = 1.0
## The multiplication sign the gauge's labels end on. U+00D7 rather than the letter `x`,
## because it is the glyph every other surface on this screen would use for a multiplier.
const TIMES_SIGN: String = "×"
#endregion

#region Public Variables
## Where the record is saved. Injectable so tooling never overwrites a real answer.
var storage_path: String = DEFAULT_PATH
## Battle Speed: combat animations and the waits between them divide by this. Always one of
## SPEEDS; DEFAULT_SPEED is the shipped pacing.
var battle_speed: float = DEFAULT_SPEED
#endregion

#region Lifecycle Methods
func _init(path: String = DEFAULT_PATH) -> void:
	storage_path = path
	restore_defaults()
#endregion


#region Public Methods
## Puts every preference back where it shipped.
func restore_defaults() -> void:
	battle_speed = DEFAULT_SPEED


## A plain snapshot for the Cancel rollback and for the JSON file.
func to_dict() -> Dictionary:
	return {"battle_speed": battle_speed}


## Restores a snapshot. Only a shipped stop survives, so a hand-edited file cannot leave the
## gauge with no stop lit and the battle at a pace nobody chose.
func apply_dict(snapshot: Dictionary) -> void:
	battle_speed = _read_speed(snapshot)


## The single writer's entry point: take a stop off the gauge. A value between two stops
## snaps to the nearer one rather than being refused, because the gauge can only draw stops.
func set_battle_speed(speed: float) -> void:
	battle_speed = snap(speed)


## Which stop the gauge should light.
func speed_index() -> int:
	return index_of(battle_speed)


## True when the record asks for the shipped pacing.
func is_shipped_pace() -> bool:
	return is_equal_approx(battle_speed, DEFAULT_SPEED)


## The stop nearest `speed`, or the shipped one when the number is off the scale entirely.
static func snap(speed: float) -> float:
	var exact: int = index_of(speed)
	if exact >= 0:
		return SPEEDS[exact]
	var best: float = DEFAULT_SPEED
	for stop: float in SPEEDS:
		if absf(stop - speed) < absf(best - speed):
			best = stop
	return best


## The index of a stop in SPEEDS, or -1 when the number is not one of them.
static func index_of(speed: float) -> int:
	for index: int in range(SPEEDS.size()):
		if is_equal_approx(SPEEDS[index], speed):
			return index
	return -1


## The stop at an index, and the shipped one for an index off either end.
static func speed_at(index: int) -> float:
	if index < 0 or index >= SPEEDS.size():
		return DEFAULT_SPEED
	return SPEEDS[index]


## What the gauge writes on a stop: `1×`, `1.25×`, `1.5×`, `1.75×`, `2×`.
##
## Derived from the number rather than kept in a parallel list of strings, because two lists
## that have to stay the same length drift the moment a stop is added to one of them.
static func label_for(speed: float) -> String:
	var stop: float = snap(speed)
	if is_equal_approx(stop, roundf(stop)):
		return str(int(roundf(stop))) + TIMES_SIGN
	var text: String = String.num(stop, 2)
	return text.rstrip("0").rstrip(".") + TIMES_SIGN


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
func _read_speed(snapshot: Dictionary) -> float:
	var raw: Variant = snapshot.get("battle_speed")
	if raw is float or raw is int:
		var number: float = raw
		if index_of(number) >= 0:
			return number
		return DEFAULT_SPEED
	return _legacy_speed(snapshot)


# A file written while the option was a switch says `fast_mode` and means the fastest stop
# it could reach, because that is exactly what the switch played. Reading it keeps a player
# who had already turned the pace up at the pace they chose, and lets them dial it back with
# the gauge instead of discovering their setting was quietly thrown away.
func _legacy_speed(snapshot: Dictionary) -> float:
	var raw: Variant = snapshot.get("fast_mode")
	if raw is bool:
		var was_fast: bool = raw
		if was_fast:
			return SPEEDS[SPEEDS.size() - 1]
	return DEFAULT_SPEED
#endregion
