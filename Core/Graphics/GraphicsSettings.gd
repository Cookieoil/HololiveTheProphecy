class_name GraphicsSettings
extends RefCounted
## The player's display preferences: fullscreen, monitor, resolution, aspect
## ratio, window resizing, VSync, frame cap and MSAA.
##
## Pure on purpose, like AudioSettings: nothing here touches a DisplayServer or a
## Viewport, so the resolution table, the stepper maths and the JSON round-trip are
## all unit-testable headlessly. Scenes/BattleScene/DisplayOptionBinding.gd is the
## only place that turns a record into engine calls.
##
## The record persists to a small JSON file under user://. The storage path is
## injectable so a test or a tooling runner can point one instance at a throwaway
## file instead of the player's real answer.

#region Constants
const SCHEMA_VERSION: int = 1
const DEFAULT_PATH: String = "user://graphics_settings.json"

const ASPECT_WIDE: String = "16:9"
const ASPECT_WIDE_10: String = "16:10"
const ASPECT_CINEMA: String = "21:9"
const ASPECT_CLASSIC: String = "4:3"
const ASPECT_FREE: String = "Unconstrained"
const ALL_ASPECTS: Array[String] = [
	ASPECT_WIDE, ASPECT_WIDE_10, ASPECT_CINEMA, ASPECT_CLASSIC, ASPECT_FREE
]

const VSYNC_OFF: String = "off"
const VSYNC_ON: String = "enabled"
const VSYNC_ADAPTIVE: String = "adaptive"
const VSYNC_MAILBOX: String = "mailbox"
const ALL_VSYNC: Array[String] = [VSYNC_OFF, VSYNC_ON, VSYNC_ADAPTIVE, VSYNC_MAILBOX]
const VSYNC_TITLES: Dictionary = {
	VSYNC_OFF: "Off",
	VSYNC_ON: "On",
	VSYNC_ADAPTIVE: "Adaptive",
	VSYNC_MAILBOX: "Mailbox",
}

const MSAA_OFF: String = "off"
const MSAA_2X: String = "2x"
const MSAA_4X: String = "4x"
const MSAA_8X: String = "8x"
const ALL_MSAA: Array[String] = [MSAA_OFF, MSAA_2X, MSAA_4X, MSAA_8X]
const MSAA_TITLES: Dictionary = {
	MSAA_OFF: "Off",
	MSAA_2X: "2x",
	MSAA_4X: "4x",
	MSAA_8X: "8x",
}

## Frame caps the stepper offers. 0 means "let the driver decide".
const FPS_CHOICES: Array[int] = [30, 60, 120, 144, 240, 0]
const FPS_UNLIMITED: int = 0

## The fields that describe the window and the monitor rather than the way they are drawn.
## Only these four can leave a player looking at a black screen, an off-screen window or one
## too small to read, which is why a change to one of them has to be confirmed.
const DISPLAY_MODE_KEYS: Array[String] = [
	"fullscreen", "display_index", "resolution", "aspect_ratio"
]

const DEFAULT_FULLSCREEN: bool = false
## The saved index that means "whichever monitor the OS calls primary". A desktop enumerates
## its monitors in no useful order - the panel at index 0 is often the one plugged in last -
## so the shipped default names the primary instead of guessing at a number.
const DISPLAY_INDEX_PRIMARY: int = -1
const DEFAULT_DISPLAY_INDEX: int = DISPLAY_INDEX_PRIMARY
const DEFAULT_RESOLUTION: Vector2i = Vector2i(1280, 720)
const DEFAULT_ASPECT: String = ASPECT_WIDE
const DEFAULT_WINDOW_RESIZING: bool = true
const DEFAULT_VSYNC: String = VSYNC_ON
const DEFAULT_FPS_LIMIT: int = FPS_UNLIMITED
const DEFAULT_MSAA: String = MSAA_OFF
#endregion

#region Public Variables
## Where the record is saved. Injectable so tooling never overwrites a real answer.
var storage_path: String = DEFAULT_PATH
var fullscreen: bool = DEFAULT_FULLSCREEN
var display_index: int = DEFAULT_DISPLAY_INDEX
var resolution: Vector2i = DEFAULT_RESOLUTION
var aspect_ratio: String = DEFAULT_ASPECT
var window_resizing: bool = DEFAULT_WINDOW_RESIZING
var vsync_mode: String = DEFAULT_VSYNC
var fps_limit: int = DEFAULT_FPS_LIMIT
var msaa: String = MSAA_OFF
#endregion

#region Lifecycle Methods
func _init(path: String = DEFAULT_PATH) -> void:
	storage_path = path
	restore_defaults()
#endregion


#region Public Methods
## The windowed resolutions that fit one aspect ratio. The Graphics page renders
## this list, so a ratio and a resolution can never disagree.
static func resolutions_for(aspect: String) -> Array[Vector2i]:
	var presets: Array[Vector2i] = []
	match aspect:
		ASPECT_WIDE_10:
			presets.assign([Vector2i(1280, 800), Vector2i(1440, 900), Vector2i(1920, 1200)])
		ASPECT_CINEMA:
			presets.assign([Vector2i(2560, 1080), Vector2i(3440, 1440)])
		ASPECT_CLASSIC:
			presets.assign([Vector2i(1024, 768), Vector2i(1280, 960), Vector2i(1600, 1200)])
		ASPECT_FREE:
			presets.assign([Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)])
		_:
			presets.assign([Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)])
	return presets


## True when the two snapshots describe a different window or monitor rather than a
## different way of drawing the one that is already there. The four keys are exactly the
## ones that can leave a player unable to see or reach the window, so they are the ones a
## change has to confirm before it is kept (Scenes/HUD/DisplayRevertDialog.gd).
##
## `screens` is how many monitors the display reports. A record written on a two-monitor
## desktop can name a monitor that is no longer plugged in; the page clamps its dropdown to
## the monitors that exist, so comparing the saved index as-is would read as a monitor move
## and raise a countdown for an edit that never touched the monitor. Zero (the default) skips
## the clamp rather than treating every index as the first monitor.
##
## `primary_screen` is the monitor the OS calls primary, so the shipped default and the row
## that names the primary monitor compare as the same monitor rather than as a move.
static func is_display_mode_change(
	before: Dictionary, after: Dictionary, screens: int = 0, primary_screen: int = 0
) -> bool:
	for key: String in DISPLAY_MODE_KEYS:
		if _mode_value(before, key, screens, primary_screen) \
			!= _mode_value(after, key, screens, primary_screen):
			return true
	return false


## The monitor a saved index really means: a negative one names the monitor the OS calls
## primary. Static because "is this the same monitor?" is asked about two snapshots that no
## record owns.
static func resolve_display_index(saved: int, primary: int) -> int:
	return primary if saved < 0 else saved


## The index a dropdown row stores. Picking the row of the primary monitor records
## `DISPLAY_INDEX_PRIMARY` rather than that monitor's number, so the record keeps meaning
## "the primary" when the desktop is rearranged or a docked laptop changes which panel is
## primary - and picking it never reads as a monitor move.
static func stored_index(row: int, primary: int) -> int:
	return DISPLAY_INDEX_PRIMARY if row == primary else row


## The monitor this record really means. See `resolve_display_index()`.
func resolved_display_index(primary: int) -> int:
	return resolve_display_index(display_index, primary)


## A detached copy, so a preview can be edited and thrown away without touching the
## record the scene is holding.
func copy() -> GraphicsSettings:
	var other: GraphicsSettings = GraphicsSettings.new(storage_path)
	other.apply_dict(to_dict())
	return other


## Puts every option back where it shipped.
func restore_defaults() -> void:
	fullscreen = DEFAULT_FULLSCREEN
	display_index = DEFAULT_DISPLAY_INDEX
	resolution = DEFAULT_RESOLUTION
	aspect_ratio = DEFAULT_ASPECT
	window_resizing = DEFAULT_WINDOW_RESIZING
	vsync_mode = DEFAULT_VSYNC
	fps_limit = DEFAULT_FPS_LIMIT
	msaa = DEFAULT_MSAA


## A plain snapshot for the Cancel rollback and for the JSON file.
func to_dict() -> Dictionary:
	return {
		"fullscreen": fullscreen,
		"display_index": display_index,
		"resolution": [resolution.x, resolution.y],
		"aspect_ratio": aspect_ratio,
		"window_resizing": window_resizing,
		"vsync_mode": vsync_mode,
		"fps_limit": fps_limit,
		"msaa": msaa,
	}


## Restores a snapshot. A missing or malformed key keeps the current value, so a
## hand-edited or older file cannot break the window.
func apply_dict(snapshot: Dictionary) -> void:
	fullscreen = _read_bool(snapshot.get("fullscreen"), fullscreen)
	display_index = maxi(DISPLAY_INDEX_PRIMARY, _read_int(snapshot.get("display_index"), display_index))
	resolution = _read_resolution(snapshot.get("resolution"), resolution)
	aspect_ratio = _read_aspect(snapshot.get("aspect_ratio"), aspect_ratio)
	window_resizing = _read_bool(snapshot.get("window_resizing"), window_resizing)
	vsync_mode = _read_vsync(snapshot.get("vsync_mode"), vsync_mode)
	fps_limit = _read_fps(snapshot.get("fps_limit"), fps_limit)
	msaa = _read_msaa(snapshot.get("msaa"), msaa)


## Picks an aspect ratio and moves the resolution into its list, so the two can
## never describe a window that does not exist.
func set_aspect(aspect: String) -> void:
	if not ALL_ASPECTS.has(aspect):
		return
	aspect_ratio = aspect
	var presets: Array[Vector2i] = resolutions_for(aspect)
	if presets.is_empty() or presets.has(resolution):
		return
	resolution = _nearest_resolution(presets, resolution)


## The VSync stepper's left/right move. Wraps, so a player can never walk off the end.
func cycle_vsync(direction: int) -> void:
	vsync_mode = _cycle_string(ALL_VSYNC, vsync_mode, direction)


## The frame-cap stepper's left/right move.
func cycle_fps(direction: int) -> void:
	fps_limit = _cycle_int(FPS_CHOICES, fps_limit, direction)


## The MSAA stepper's left/right move.
func cycle_msaa(direction: int) -> void:
	msaa = _cycle_string(ALL_MSAA, msaa, direction)


## The VSync label the stepper shows.
func vsync_title() -> String:
	return _title_for(VSYNC_TITLES, vsync_mode)


## The frame-cap label the stepper shows.
func fps_title() -> String:
	if fps_limit <= FPS_UNLIMITED:
		return "Unlimited"
	return str(fps_limit)


## The MSAA label the stepper shows.
func msaa_title() -> String:
	return _title_for(MSAA_TITLES, msaa)


## The resolution label the dropdown shows.
func resolution_title() -> String:
	return "%d x %d" % [resolution.x, resolution.y]


## Loads the record from disk. A missing or corrupt file leaves the defaults in
## place, so a first launch or a damaged save never blocks the game.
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
func _nearest_resolution(presets: Array[Vector2i], wanted: Vector2i) -> Vector2i:
	var best: Vector2i = presets[0]
	var best_gap: int = absi(best.x - wanted.x) + absi(best.y - wanted.y)
	for preset: Vector2i in presets:
		var gap: int = absi(preset.x - wanted.x) + absi(preset.y - wanted.y)
		if gap < best_gap:
			best = preset
			best_gap = gap
	return best


func _cycle_string(options: Array[String], current: String, direction: int) -> String:
	var index: int = options.find(current)
	if index < 0:
		index = 0
	return options[wrapi(index + direction, 0, options.size())]


func _cycle_int(options: Array[int], current: int, direction: int) -> int:
	var index: int = options.find(current)
	if index < 0:
		index = 0
	return options[wrapi(index + direction, 0, options.size())]


func _title_for(titles: Dictionary, key: String) -> String:
	var raw: Variant = titles.get(key)
	if raw is String:
		var title: String = raw
		return title
	return key


func _read_bool(raw: Variant, fallback: bool) -> bool:
	if raw is bool:
		var value: bool = raw
		return value
	return fallback


# The one reader that is static: whether a mode change needs confirming is a question about
# two snapshots, so it has to be answerable without a record.
static func _read_int(raw: Variant, fallback: int) -> int:
	if raw is int:
		var value: int = raw
		return value
	if raw is float:
		var number: float = raw
		return int(roundf(number))
	return fallback


# A monitor that no longer exists reads as the last one that does, and the shipped default
# reads as the primary monitor, so neither a screen unplugged since the record was written nor
# an untouched default can be mistaken for a mode change the player asked for.
static func _mode_value(
	snapshot: Dictionary, key: String, screens: int, primary_screen: int
) -> Variant:
	if key != "display_index":
		return snapshot.get(key)
	var saved: int = _read_int(snapshot.get(key), DEFAULT_DISPLAY_INDEX)
	var index: int = resolve_display_index(saved, primary_screen)
	if screens < 1:
		return index
	return clampi(index, 0, screens - 1)


func _read_resolution(raw: Variant, fallback: Vector2i) -> Vector2i:
	if raw is Array:
		var pair: Array = raw
		if pair.size() >= 2:
			var width: int = _read_int(pair[0], fallback.x)
			var height: int = _read_int(pair[1], fallback.y)
			if width > 0 and height > 0:
				return Vector2i(width, height)
	return fallback


func _read_aspect(raw: Variant, fallback: String) -> String:
	if raw is String:
		var aspect: String = raw
		if ALL_ASPECTS.has(aspect):
			return aspect
	return fallback


func _read_vsync(raw: Variant, fallback: String) -> String:
	if raw is String:
		var mode: String = raw
		if ALL_VSYNC.has(mode):
			return mode
	return fallback


func _read_fps(raw: Variant, fallback: int) -> int:
	var value: int = _read_int(raw, fallback)
	if FPS_CHOICES.has(value):
		return value
	return fallback


func _read_msaa(raw: Variant, fallback: String) -> String:
	if raw is String:
		var mode: String = raw
		if ALL_MSAA.has(mode):
			return mode
	return fallback
#endregion
