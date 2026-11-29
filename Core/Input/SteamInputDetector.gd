class_name SteamInputDetector
extends RefCounted
## Answers one question: does Steam Input own this player's controller layout?
##
## Steam Input hides the real pad behind a virtual gamepad and translates every
## button itself, so an in-game remap screen would fight it - the player rebinds a
## button, Steam maps something else on top, and neither page tells the truth. The
## options window locks its controller remapping when this reports active and points
## the player at Steam's own Controller Configurator instead.
##
## Three probes, cheapest first, and each one is optional - a build without
## GodotSteam simply falls through to the next:
##   1. the `Steam` singleton (GodotSteam, module or the addons/godotsteam
##      GDExtension), the only source that can also open the configurator;
##   2. Steam's own environment variables, which the client sets for a launched game;
##   3. the connected pad's name or vendor id - a virtual Steam pad says so itself.
##
## Detection fails towards *off*: a guess must never take remapping away from a
## player whose Steam client is merely running in the background. `detect_from_probe`
## is the pure half, so every rule above is unit-tested without a pad or a client.

#region Constants
const SOURCE_NONE: String = ""
const SOURCE_SINGLETON: String = "steam_singleton"
const SOURCE_ENVIRONMENT: String = "environment"
const SOURCE_JOYPAD: String = "joypad"

## Environment variables a Steam-launched game can see. `SteamTenfoot` is Big
## Picture and `SteamDeck` is the Deck's gaming mode: both mean Steam Input is the
## layer between the pad and the game.
const ENV_TENFOOT: String = "SteamTenfoot"
const ENV_DECK: String = "SteamDeck"
const ENV_VIRTUAL_PAD: String = "SteamVirtualGamepadInfo"
const ENV_SDL_CONFIG: String = "SDL_GAMECONTROLLERCONFIG"
const ENV_PROBED: Array[String] = [ENV_TENFOOT, ENV_DECK, ENV_VIRTUAL_PAD, ENV_SDL_CONFIG]

## How Steam Input's virtual pad introduces itself, matched case-insensitively.
const JOYPAD_NAME_MARKERS: Array[String] = [
	"steam virtual", "steam deck", "steam controller", "steam input",
]
## Valve's vendor id `0x28de`, little-endian in the GUID Godot reports, so an Xbox
## pad (`045e`) and a virtual Steam pad can never be confused for one another.
const VALVE_VENDOR_HEX: String = "de28"
const GUID_VENDOR_OFFSET: int = 8
const GUID_VENDOR_LENGTH: int = 4

## Dictionary keys of a status, shared so the view never invents its own names.
const KEY_ACTIVE: String = "active"
const KEY_SOURCE: String = "source"
const KEY_REASON: String = "reason"
const KEY_CAN_OPEN: String = "can_open_configurator"
const KEY_SINGLETON: String = "singleton"

const REASON_SINGLETON: String = "Steam Input is driving your controller."
const REASON_ENVIRONMENT: String = "Steam Input is active (Steam launched this game)."
const REASON_JOYPAD: String = "A Steam virtual controller is connected."
const REASON_NONE: String = "No Steam Input detected - remap the controller here."
#endregion

#region Static Variables
# True once the Steam API has been initialised for this process. Every Steam Input
# call below is gated on it: the singletons register before `steamInitEx` runs, and
# asking an uninitialised Steamworks for its controllers is not a query, it is an
# assertion.
static var _steam_ready: bool = false
#endregion

#region Public Methods
## The live answer for this machine. Never throws and never blocks: a missing Steam
## API or an unreadable pad simply makes that probe report nothing.
static func detect() -> Dictionary:
	return detect_from_probe(probe())


## The status for this machine with the player's own override applied: -1 keeps the
## detection, 0 forces in-game remapping, 1 forces the Steam lock. A tooling seam,
## so a snapshot or a playtest can photograph both halves of the page.
static func detect_with_override(override: int) -> Dictionary:
	var status: Dictionary = detect()
	if override == 0:
		status[KEY_ACTIVE] = false
		status[KEY_SOURCE] = SOURCE_NONE
		status[KEY_REASON] = REASON_NONE
	elif override == 1:
		# Forced on as the strongest case, so the page under test is the one a player
		# on a Steam Input pad actually sees - not a weaker variant of it.
		status[KEY_ACTIVE] = true
		status[KEY_SOURCE] = SOURCE_SINGLETON
		status[KEY_REASON] = REASON_SINGLETON
	return status


## True when `status` says Steam Input owns the layout.
static func is_active(status: Dictionary) -> bool:
	return _to_bool(status.get(KEY_ACTIVE), false)


## Starts the Steam API once, so the input calls below are legal. Returns true when
## this process has a usable Steam client behind it; false (with no side effect) when
## there is no GodotSteam build or no running client, which is the ordinary case for
## a developer running the project from the editor without Steam.
static func initialise_steam() -> bool:
	if _steam_ready:
		return true
	var singleton: Object = steam_singleton()
	if singleton == null or not singleton.has_method("steamInitEx"):
		return false
	var answered: Variant = singleton.call("steamInitEx", false, 0)
	_steam_ready = _init_succeeded(answered)
	return _steam_ready


## True once `initialise_steam()` has a live Steam client.
static func is_steam_ready() -> bool:
	return _steam_ready


## Every input the three probes read, as plain data. Split out from `detect()` so a
## test can hand the same shape in by hand instead of owning a controller.
static func probe() -> Dictionary:
	var environment: Dictionary = {}
	for name: String in ENV_PROBED:
		environment[name] = OS.get_environment(name)
	var names: PackedStringArray = PackedStringArray()
	var guids: PackedStringArray = PackedStringArray()
	for device: int in Input.get_connected_joypads():
		names.append(Input.get_joy_name(device))
		guids.append(Input.get_joy_guid(device))
	var singleton: Object = steam_singleton()
	var running: bool = _singleton_flag(singleton, "isSteamRunning")
	var controllers: int = _singleton_controller_count(singleton) if _steam_ready else 0
	return {
		"environment": environment,
		"joy_names": names,
		"joy_guids": guids,
		"has_singleton": singleton != null,
		"steam_running": running,
		"steam_ready": _steam_ready,
		"input_controllers": controllers,
	}


## The pure decision: probe data in, status out. Order matters - the Steam API is
## the strongest evidence and the only one that can open the configurator, so it is
## asked first; the environment and the pad name can only ever confirm it.
static func detect_from_probe(probe_data: Dictionary) -> Dictionary:
	var singleton: bool = _to_bool(probe_data.get("has_singleton"), false)
	var running: bool = _to_bool(probe_data.get("steam_running"), false)
	var ready: bool = _to_bool(probe_data.get("steam_ready"), false)
	var controllers: int = _to_int(probe_data.get("input_controllers"), 0)
	var pad: String = _joypad_marker(probe_data)
	# Only an initialised client can open the configurator; a pad it merely presents
	# still counts as Steam Input owning the layout.
	var can_open: bool = singleton and running and ready
	if singleton and running and (controllers > 0 or not pad.is_empty()):
		return _status(true, SOURCE_SINGLETON, REASON_SINGLETON, can_open, singleton)
	if not _environment_marker(probe_data).is_empty():
		return _status(true, SOURCE_ENVIRONMENT, REASON_ENVIRONMENT, can_open, singleton)
	if not pad.is_empty():
		return _status(true, SOURCE_JOYPAD, REASON_JOYPAD, can_open, singleton)
	return _status(false, SOURCE_NONE, REASON_NONE, can_open, singleton)


## The GodotSteam `Steam` singleton, or null when this build does not have it.
## Looked up by name on purpose: the project must compile and run with no
## GodotSteam installed at all, so no static type may name it.
static func steam_singleton() -> Object:
	if not Engine.has_singleton("Steam"):
		return null
	return Engine.get_singleton("Steam")


## Asks the Steam API to open its own Controller Configurator for the player's pad.
## Returns false when the API is absent or refused, so the page can fall back to
## telling the player to open the Steam overlay themselves.
static func open_configurator() -> bool:
	var singleton: Object = steam_singleton()
	if singleton == null or not _steam_ready:
		return false
	if not singleton.has_method("showBindingPanel"):
		return false
	var handle: int = _first_input_handle(singleton)
	if handle == 0:
		return false
	return _to_bool(singleton.call("showBindingPanel", handle), true)


## True when `guid` belongs to Valve hardware: the vendor id of every Steam pad and
## of the virtual gamepad Steam Input creates for third-party ones.
static func is_valve_guid(guid: String) -> bool:
	if guid.length() < GUID_VENDOR_OFFSET + GUID_VENDOR_LENGTH:
		return false
	return guid.substr(GUID_VENDOR_OFFSET, GUID_VENDOR_LENGTH).to_lower() == VALVE_VENDOR_HEX
#endregion

#region Private Methods
static func _status(
	active: bool, source: String, reason: String, can_open: bool, has_singleton: bool
) -> Dictionary:
	return {
		KEY_ACTIVE: active,
		KEY_SOURCE: source,
		KEY_REASON: reason,
		KEY_CAN_OPEN: can_open,
		KEY_SINGLETON: has_singleton,
	}


static func _init_succeeded(answered: Variant) -> bool:
	if answered is Dictionary:
		var result: Dictionary = answered
		return _to_int(result.get("status"), 1) == 0
	return _to_bool(answered, false)


static func _environment_marker(probe_data: Dictionary) -> String:
	var raw: Variant = probe_data.get("environment")
	if not raw is Dictionary:
		return ""
	var environment: Dictionary = raw
	if _flag_value(environment.get(ENV_TENFOOT)) or _flag_value(environment.get(ENV_DECK)):
		return ENV_DECK
	if not _text_value(environment.get(ENV_VIRTUAL_PAD)).is_empty():
		return ENV_VIRTUAL_PAD
	if _contains_steam_pad(_text_value(environment.get(ENV_SDL_CONFIG))):
		return ENV_SDL_CONFIG
	return ""


static func _joypad_marker(probe_data: Dictionary) -> String:
	for name: String in _strings_of(probe_data.get("joy_names")):
		if _contains_steam_pad(name):
			return name
	for guid: String in _strings_of(probe_data.get("joy_guids")):
		if is_valve_guid(guid):
			return guid
	return ""


static func _contains_steam_pad(text: String) -> bool:
	var lowered: String = text.to_lower()
	for marker: String in JOYPAD_NAME_MARKERS:
		if lowered.contains(marker):
			return true
	return false


static func _first_input_handle(singleton: Object) -> int:
	if singleton == null or not singleton.has_method("getConnectedControllers"):
		return 0
	var raw: Variant = singleton.call("getConnectedControllers")
	if not raw is Array:
		return _to_int(raw, 0)
	var handles: Array = raw
	if handles.is_empty():
		return 0
	return _to_int(handles[0], 0)


static func _singleton_flag(singleton: Object, method: String) -> bool:
	if singleton == null or not singleton.has_method(method):
		return false
	return _to_bool(singleton.call(method), false)


static func _singleton_controller_count(singleton: Object) -> int:
	if singleton == null:
		return 0
	if singleton.has_method("getConnectedControllers"):
		var raw: Variant = singleton.call("getConnectedControllers")
		if raw is Array:
			var handles: Array = raw
			return handles.size()
		return _to_int(raw, 0)
	if singleton.has_method("getNumConnectedControllers"):
		return _to_int(singleton.call("getNumConnectedControllers"), 0)
	return 0


static func _strings_of(raw: Variant) -> PackedStringArray:
	if raw is PackedStringArray:
		var packed: PackedStringArray = raw
		return packed
	var found: PackedStringArray = PackedStringArray()
	if not raw is Array:
		return found
	var list: Array = raw
	for entry: Variant in list:
		found.append(_text_value(entry))
	return found


static func _text_value(raw: Variant) -> String:
	if raw is String:
		var text: String = raw
		return text.strip_edges()
	return ""


static func _flag_value(raw: Variant) -> bool:
	var text: String = _text_value(raw)
	return text == "1" or text.to_lower() == "true"


static func _to_bool(raw: Variant, fallback: bool) -> bool:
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


static func _to_int(raw: Variant, fallback: int) -> int:
	if raw is int:
		var int_value: int = raw
		return int_value
	if raw is float:
		var float_value: float = raw
		return int(float_value)
	return fallback
#endregion
