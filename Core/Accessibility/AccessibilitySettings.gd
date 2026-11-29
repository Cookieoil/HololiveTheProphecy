class_name AccessibilitySettings
extends RefCounted
## The player's accessibility preferences: colour-blind correction, UI scale,
## reduced motion and reduced screen flashes.
##
## Pure on purpose, like GraphicsSettings: nothing here touches a shader, a viewport
## or a theme. Scenes/BattleScene/DisplayOptionBinding.gd applies the record, and
## Scenes/HUD/ColorblindOverlay.gd draws the correction it asks for.

#region Constants
const SCHEMA_VERSION: int = 1
const DEFAULT_PATH: String = "user://accessibility_settings.json"

const COLORBLIND_OFF: String = "off"
const COLORBLIND_PROTANOPIA: String = "protanopia"
const COLORBLIND_DEUTERANOPIA: String = "deuteranopia"
const COLORBLIND_TRITANOPIA: String = "tritanopia"
const ALL_COLORBLIND_MODES: Array[String] = [
	COLORBLIND_OFF,
	COLORBLIND_PROTANOPIA,
	COLORBLIND_DEUTERANOPIA,
	COLORBLIND_TRITANOPIA,
]
const COLORBLIND_TITLES: Dictionary = {
	COLORBLIND_OFF: "Off",
	COLORBLIND_PROTANOPIA: "Protanopia",
	COLORBLIND_DEUTERANOPIA: "Deuteranopia",
	COLORBLIND_TRITANOPIA: "Tritanopia",
}

## Shader mode indices, in the order the fragment shader's branch reads them.
const SHADER_OFF: int = 0
const SHADER_PROTANOPIA: int = 1
const SHADER_DEUTERANOPIA: int = 2
const SHADER_TRITANOPIA: int = 3

## UI scales offered by the stepper, as percentages of the shipped layout.
const SCALE_CHOICES: Array[int] = [100, 115, 130, 150]
const MIN_INTENSITY: float = 0.0
const MAX_INTENSITY: float = 1.0

const DEFAULT_COLORBLIND_MODE: String = COLORBLIND_OFF
const DEFAULT_INTENSITY: float = 1.0
const DEFAULT_SCALE: int = 100
const DEFAULT_REDUCED_MOTION: bool = false
const DEFAULT_REDUCE_FLASHES: bool = false
const DEFAULT_HIGH_CONTRAST_TEXT: bool = false
#endregion

#region Public Variables
## Where the record is saved. Injectable so tooling never overwrites a real answer.
var storage_path: String = DEFAULT_PATH
## "off", "protanopia", "deuteranopia" or "tritanopia".
var colorblind_mode: String = DEFAULT_COLORBLIND_MODE
## How strongly the correction is mixed in. 0.0 leaves the frame untouched, 1.0 is
## the full daltonisation, so a partial deficiency can dial the amount down.
var colorblind_intensity: float = DEFAULT_INTENSITY
## UI text and control scale, as a percentage of the shipped layout.
var ui_scale_percent: int = DEFAULT_SCALE
## Skips the card-deal and merge glides for players who find the motion uncomfortable.
var reduced_motion: bool = DEFAULT_REDUCED_MOTION
## Suppresses the bright hit and auto-select flashes for photosensitive players.
var reduce_flashes: bool = DEFAULT_REDUCE_FLASHES
## Draws the battle log in a high-contrast colour for low-vision players.
var high_contrast_text: bool = DEFAULT_HIGH_CONTRAST_TEXT
#endregion

#region Lifecycle Methods
func _init(path: String = DEFAULT_PATH) -> void:
	storage_path = path
	restore_defaults()
#endregion


#region Public Methods
## A detached copy, so a preview can be edited and thrown away without touching the
## record the scene is holding.
func copy() -> AccessibilitySettings:
	var other: AccessibilitySettings = AccessibilitySettings.new(storage_path)
	other.apply_dict(to_dict())
	return other


## Puts every option back where it shipped.
func restore_defaults() -> void:
	colorblind_mode = DEFAULT_COLORBLIND_MODE
	colorblind_intensity = DEFAULT_INTENSITY
	ui_scale_percent = DEFAULT_SCALE
	reduced_motion = DEFAULT_REDUCED_MOTION
	reduce_flashes = DEFAULT_REDUCE_FLASHES
	high_contrast_text = DEFAULT_HIGH_CONTRAST_TEXT


## A plain snapshot for the Cancel rollback and for the JSON file.
func to_dict() -> Dictionary:
	return {
		"colorblind_mode": colorblind_mode,
		"colorblind_intensity": colorblind_intensity,
		"ui_scale_percent": ui_scale_percent,
		"reduced_motion": reduced_motion,
		"reduce_flashes": reduce_flashes,
		"high_contrast_text": high_contrast_text,
	}


## Restores a snapshot. A missing or malformed key keeps the current value.
func apply_dict(snapshot: Dictionary) -> void:
	colorblind_mode = _read_mode(snapshot.get("colorblind_mode"), colorblind_mode)
	colorblind_intensity = clampf(
		_read_float(snapshot.get("colorblind_intensity"), colorblind_intensity),
		MIN_INTENSITY,
		MAX_INTENSITY
	)
	ui_scale_percent = _read_scale(snapshot.get("ui_scale_percent"), ui_scale_percent)
	reduced_motion = _read_bool(snapshot.get("reduced_motion"), reduced_motion)
	reduce_flashes = _read_bool(snapshot.get("reduce_flashes"), reduce_flashes)
	high_contrast_text = _read_bool(snapshot.get("high_contrast_text"), high_contrast_text)


## True when a correction should be drawn at all.
func colorblind_enabled() -> bool:
	return colorblind_mode != COLORBLIND_OFF and colorblind_intensity > MIN_INTENSITY


## The index the overlay's shader reads: 0 off, 1 protanopia, 2 deuteranopia,
## 3 tritanopia.
func shader_mode() -> int:
	match colorblind_mode:
		COLORBLIND_PROTANOPIA:
			return SHADER_PROTANOPIA
		COLORBLIND_DEUTERANOPIA:
			return SHADER_DEUTERANOPIA
		COLORBLIND_TRITANOPIA:
			return SHADER_TRITANOPIA
		_:
			return SHADER_OFF


## The colour-blind label the stepper shows.
func colorblind_title() -> String:
	var raw: Variant = COLORBLIND_TITLES.get(colorblind_mode)
	if raw is String:
		var title: String = raw
		return title
	return colorblind_mode


## The UI-scale label the stepper shows.
func scale_title() -> String:
	return "%d%%" % ui_scale_percent


## The scale multiplier the window applies, e.g. 1.15 for 115%.
func scale_factor() -> float:
	return float(ui_scale_percent) / 100.0


## The colour-blind stepper's left/right move. Wraps, so the player can never walk
## off the end of the list.
func cycle_colorblind(direction: int) -> void:
	var index: int = ALL_COLORBLIND_MODES.find(colorblind_mode)
	if index < 0:
		index = 0
	colorblind_mode = ALL_COLORBLIND_MODES[wrapi(index + direction, 0, ALL_COLORBLIND_MODES.size())]


## The UI-scale stepper's left/right move.
func cycle_scale(direction: int) -> void:
	var index: int = SCALE_CHOICES.find(ui_scale_percent)
	if index < 0:
		index = 0
	ui_scale_percent = SCALE_CHOICES[wrapi(index + direction, 0, SCALE_CHOICES.size())]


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
func _read_mode(raw: Variant, fallback: String) -> String:
	if raw is String:
		var mode: String = raw
		if ALL_COLORBLIND_MODES.has(mode):
			return mode
	return fallback


func _read_scale(raw: Variant, fallback: int) -> int:
	var value: int = _read_int(raw, fallback)
	if SCALE_CHOICES.has(value):
		return value
	return fallback


func _read_bool(raw: Variant, fallback: bool) -> bool:
	if raw is bool:
		var value: bool = raw
		return value
	return fallback


func _read_int(raw: Variant, fallback: int) -> int:
	if raw is int:
		var value: int = raw
		return value
	if raw is float:
		var number: float = raw
		return int(roundf(number))
	return fallback


func _read_float(raw: Variant, fallback: float) -> float:
	if raw is float:
		var value: float = raw
		return value
	if raw is int:
		var whole: int = raw
		return float(whole)
	return fallback
#endregion
