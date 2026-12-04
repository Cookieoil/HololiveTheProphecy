class_name GameplaySettings
extends RefCounted
## The player's gameplay preferences, starting with Fast Mode: the record behind one
## switch on the General page.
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

#region Constants
const SCHEMA_VERSION: int = 1
const FILE_NAME: String = "gameplay_settings.json"
const DEFAULT_PATH: String = "user://" + FILE_NAME
#endregion

#region Public Variables
## Where the record is saved. Injectable so tooling never overwrites a real answer.
var storage_path: String = DEFAULT_PATH
## Fast Mode: combat animations and the waits between them play at
## BattleSpeedProfile.FAST_SCALE. Off is the shipped pacing.
var fast_mode: bool = false
#endregion

#region Lifecycle Methods
func _init(path: String = DEFAULT_PATH) -> void:
	storage_path = path
	restore_defaults()
#endregion


#region Public Methods
## Puts every preference back where it shipped.
func restore_defaults() -> void:
	fast_mode = false


## A plain snapshot for the Cancel rollback and for the JSON file.
func to_dict() -> Dictionary:
	return {"fast_mode": fast_mode}


## Restores a snapshot. Anything that is not a boolean reads as the shipped value, so a
## hand-edited file cannot leave the switch in a state the page cannot draw.
func apply_dict(snapshot: Dictionary) -> void:
	fast_mode = _read_bool(snapshot.get("fast_mode"), false)


## The single writer's entry point: flip the switch.
func set_fast_mode(enabled: bool) -> void:
	fast_mode = enabled


## True when the record asks for the shipped pacing rather than Fast Mode.
func is_shipped_pace() -> bool:
	return not fast_mode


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
func _read_bool(raw: Variant, fallback: bool) -> bool:
	if raw is bool:
		var value: bool = raw
		return value
	return fallback
#endregion
