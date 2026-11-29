class_name AudioSettings
extends RefCounted
## The player's mixer settings, plus the maths that turns them into decibels.
##
## Pure logic on purpose: nothing here touches AudioServer, so the volume curve,
## the mute rules and the persistence can all be unit-tested headlessly.
## Managers/AudioManager.gd is the only thing that pushes these values into the
## engine.
##
## The record lives in a tiny JSON file under user:// (never res://), so a mix
## survives a restart. `storage_path` is injectable, so a test or the UI snapshot
## runner can point one instance at a throwaway file without touching the
## developer's real answer.

#region Constants
const SCHEMA_VERSION: int = 1
const DEFAULT_PATH: String = "user://audio_settings.json"

const BUS_MASTER: String = "Master"
const BUS_MUSIC: String = "Music"
const BUS_SFX: String = "SFX"
const BUS_VOICE: String = "Voice"
const BUS_UI: String = "UI"
## Mixer order, top of the tree first. The settings tab and the AudioServer both
## walk this list, so a new channel is one entry here plus a bus in the layout.
const ALL_BUSES: Array[String] = [BUS_MASTER, BUS_MUSIC, BUS_SFX, BUS_VOICE, BUS_UI]
## Slider label per bus, as the options window shows it.
const BUS_TITLES: Dictionary = {
	BUS_MASTER: "Master Volume",
	BUS_MUSIC: "Music Volume",
	BUS_SFX: "Sound FX Volume",
	BUS_VOICE: "Voice Volume",
	BUS_UI: "UI Volume",
}
## Where each slider starts, normalised. Music sits under the effects and the
## voices, so a battle's hits stay on top of the soundtrack.
const DEFAULT_VOLUMES: Dictionary = {
	BUS_MASTER: 1.0,
	BUS_MUSIC: 0.75,
	BUS_SFX: 0.8,
	BUS_VOICE: 0.85,
	BUS_UI: 0.75,
}
## A silent bus is muted rather than turned down: `linear_to_db(0.0)` is -inf,
## which the AudioServer rejects, so the floor is a finite value.
const SILENT_DB: float = -80.0
const MIN_AUDIBLE: float = 0.0001
const PERCENT_MAX: int = 100
#endregion

#region Public Variables
## Where this record reads and writes. Every method defaults to it, so a caller
## can point one instance at a throwaway file without passing the path around.
var storage_path: String = DEFAULT_PATH
## Global kill switch: silence every channel without losing the slider positions.
var mute_all: bool = false
## Silence the game while another window has focus.
var mute_when_unfocused: bool = false
#endregion

#region Private Variables
var _volumes: Dictionary = {}
var _mutes: Dictionary = {}
#endregion

#region Lifecycle Methods
func _init(path: String = DEFAULT_PATH) -> void:
	storage_path = path
	restore_defaults()
	load_from_path(storage_path)
#endregion

#region Public Methods
## Turns a slider position into the decibels the AudioServer wants.
##
## `linear_to_db` is the engine's own perceptual curve (20 * log10), so half the
## travel is -6 dB rather than the -3 dB a naive amplitude scale would give. The
## floor is finite because -inf is not a legal bus volume.
static func linear_to_bus_db(linear: float) -> float:
	var clamped: float = clampf(linear, 0.0, 1.0)
	if clamped <= MIN_AUDIBLE:
		return SILENT_DB
	return linear_to_db(clamped)


## Normalised volume of one bus, 0.0 to 1.0.
func get_volume(bus: String) -> float:
	return clampf(_to_float(_volumes.get(bus), _default_volume(bus)), 0.0, 1.0)


## Sets one bus by normalised volume.
func set_volume(bus: String, linear: float) -> void:
	if not ALL_BUSES.has(bus):
		return
	_volumes[bus] = clampf(linear, 0.0, 1.0)


## Slider position of one bus, 0 to 100.
func get_volume_percent(bus: String) -> int:
	var scaled: float = get_volume(bus) * float(PERCENT_MAX)
	return clampi(int(roundf(scaled)), 0, PERCENT_MAX)


## Sets one bus from a slider position.
func set_volume_percent(bus: String, percent: int) -> void:
	var clamped: int = clampi(percent, 0, PERCENT_MAX)
	set_volume(bus, float(clamped) / float(PERCENT_MAX))


## True when this bus is switched off by its own mute button.
func is_bus_muted(bus: String) -> bool:
	return _to_bool(_mutes.get(bus), false)


## Switches one bus off without moving its slider.
func set_bus_muted(bus: String, muted: bool) -> void:
	if not ALL_BUSES.has(bus):
		return
	_mutes[bus] = muted


## True when nothing should be heard on this bus right now: the bus is muted, the
## player switched all sound off, or the window is unfocused and they asked for
## that.
func is_effectively_muted(bus: String, app_focused: bool = true) -> bool:
	if mute_all:
		return true
	if mute_when_unfocused and not app_focused:
		return true
	return is_bus_muted(bus)


## The decibels the AudioServer should hold for this bus right now.
func effective_db(bus: String, app_focused: bool = true) -> float:
	if is_effectively_muted(bus, app_focused):
		return SILENT_DB
	return linear_to_bus_db(get_volume(bus))


## Puts every slider back where it shipped and clears both global switches.
func restore_defaults() -> void:
	_volumes = {}
	_mutes = {}
	for bus: String in ALL_BUSES:
		_volumes[bus] = _default_volume(bus)
		_mutes[bus] = false
	mute_all = false
	mute_when_unfocused = false


## A plain snapshot of every value, so a caller can hold it while the player
## experiments and put it back on Cancel.
func to_dict() -> Dictionary:
	var volumes: Dictionary = {}
	var mutes: Dictionary = {}
	for bus: String in ALL_BUSES:
		volumes[bus] = get_volume(bus)
		mutes[bus] = is_bus_muted(bus)
	return {
		"volumes": volumes,
		"mutes": mutes,
		"mute_all": mute_all,
		"mute_when_unfocused": mute_when_unfocused,
	}


## Restores a snapshot taken by `to_dict()`. Missing keys keep the current value,
## so a file written by an older build still loads.
func apply_dict(data: Dictionary) -> void:
	var volumes: Variant = data.get("volumes")
	if volumes is Dictionary:
		var volume_map: Dictionary = volumes
		for bus: String in ALL_BUSES:
			if volume_map.has(bus):
				set_volume(bus, _to_float(volume_map.get(bus), get_volume(bus)))
	var mutes: Variant = data.get("mutes")
	if mutes is Dictionary:
		var mute_map: Dictionary = mutes
		for bus: String in ALL_BUSES:
			if mute_map.has(bus):
				set_bus_muted(bus, _to_bool(mute_map.get(bus), is_bus_muted(bus)))
	if data.has("mute_all"):
		mute_all = _to_bool(data.get("mute_all"), mute_all)
	if data.has("mute_when_unfocused"):
		mute_when_unfocused = _to_bool(data.get("mute_when_unfocused"), mute_when_unfocused)


## Re-reads the record from disk. A missing or corrupt file leaves the current
## values alone, so a bad write can never silence the game.
func load_from_path(path: String = "") -> void:
	var target: String = path if not path.is_empty() else storage_path
	if not FileAccess.file_exists(target):
		return
	var file: FileAccess = FileAccess.open(target, FileAccess.READ)
	if file == null:
		return
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		return
	var data: Dictionary = parsed
	apply_dict(data)


## Writes the record to disk. Returns true when the file could be written.
func save_to_path(path: String = "") -> bool:
	var target: String = path if not path.is_empty() else storage_path
	var data: Dictionary = to_dict()
	data["schema_version"] = SCHEMA_VERSION
	var file: FileAccess = FileAccess.open(target, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	return true
#endregion


#region Private Methods
func _default_volume(bus: String) -> float:
	return _to_float(DEFAULT_VOLUMES.get(bus), 1.0)


func _to_float(raw: Variant, fallback: float) -> float:
	if raw is float:
		var float_value: float = raw
		return float_value
	if raw is int:
		var int_value: int = raw
		return float(int_value)
	if raw is bool:
		var bool_value: bool = raw
		return 1.0 if bool_value else 0.0
	return fallback


func _to_bool(raw: Variant, fallback: bool) -> bool:
	if raw is bool:
		var bool_value: bool = raw
		return bool_value
	if raw is int:
		var int_value: int = raw
		return int_value != 0
	if raw is float:
		var float_value: float = raw
		return not is_zero_approx(float_value)
	return fallback
#endregion
