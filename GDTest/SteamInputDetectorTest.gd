class_name SteamInputDetectorTest
extends GdUnitTestSuite
## Locks the Steam Input rules (Core/Input/SteamInputDetector.gd) with hand-built
## probe data, so every layer is proven without a pad, a Steam client or a GodotSteam
## build:
##   - the Steam singleton wins when it reports a pad, and a running client with no
##     pad proves nothing
##   - Big Picture, Steam Deck and a virtual-pad environment variable each count as
##     Steam Input being active
##   - a virtual pad's name and Valve's vendor id are read out of a GUID
##   - an ordinary Xbox pad is left alone, because taking remapping away from a
##     player whose Steam client merely runs would be worse than not detecting it

const XBOX_GUID: String = "030000005e0400008e02000014010000"
const VALVE_GUID: String = "03000000de2800000211000000000000"


func _probe() -> Dictionary:
	return {
		"environment": {},
		"joy_names": PackedStringArray(),
		"joy_guids": PackedStringArray(),
		"has_singleton": false,
		"steam_running": false,
		"input_controllers": 0,
	}


func _probe_with(overrides: Dictionary) -> Dictionary:
	var probe: Dictionary = _probe()
	for key: Variant in overrides.keys():
		probe[key] = overrides[key]
	return probe


func _detect(overrides: Dictionary) -> Dictionary:
	return SteamInputDetector.detect_from_probe(_probe_with(overrides))


func _flag(status: Dictionary, key: String) -> bool:
	var raw: Variant = status.get(key)
	if raw is bool:
		var value: bool = raw
		return value
	return false


func test_nothing_attached_leaves_in_game_remapping_available() -> void:
	var status: Dictionary = SteamInputDetector.detect_from_probe(_probe())
	assert_bool(SteamInputDetector.is_active(status)).is_false()
	assert_str(str(status[SteamInputDetector.KEY_SOURCE])).is_equal(SteamInputDetector.SOURCE_NONE)
	assert_bool(_flag(status, SteamInputDetector.KEY_CAN_OPEN)).is_false()


func test_the_steam_api_with_a_connected_pad_wins() -> void:
	var status: Dictionary = _detect({
		"has_singleton": true, "steam_running": true, "steam_ready": true,
		"input_controllers": 1,
	})
	assert_bool(SteamInputDetector.is_active(status)).is_true()
	assert_str(str(status[SteamInputDetector.KEY_SOURCE])).is_equal(
		SteamInputDetector.SOURCE_SINGLETON
	)
	assert_bool(_flag(status, SteamInputDetector.KEY_CAN_OPEN)).is_true()


func test_an_uninitialised_client_cannot_open_the_configurator() -> void:
	var status: Dictionary = _detect({
		"has_singleton": true, "steam_running": true,
		"joy_names": PackedStringArray(["Steam Virtual Gamepad"]),
	})
	assert_bool(SteamInputDetector.is_active(status)).is_true()
	assert_bool(_flag(status, SteamInputDetector.KEY_CAN_OPEN)).is_false()


func test_a_running_client_with_no_pad_is_not_steam_input() -> void:
	var status: Dictionary = _detect({"has_singleton": true, "steam_running": true})
	assert_bool(SteamInputDetector.is_active(status)).is_false()


func test_big_picture_and_steam_deck_count_as_steam_input() -> void:
	var big_picture: Dictionary = _detect({
		"environment": {SteamInputDetector.ENV_TENFOOT: "1"},
	})
	assert_bool(SteamInputDetector.is_active(big_picture)).is_true()
	assert_str(str(big_picture[SteamInputDetector.KEY_SOURCE])).is_equal(
		SteamInputDetector.SOURCE_ENVIRONMENT
	)
	var deck: Dictionary = _detect({"environment": {SteamInputDetector.ENV_DECK: "1"}})
	assert_bool(SteamInputDetector.is_active(deck)).is_true()


func test_a_virtual_pad_environment_entry_is_enough() -> void:
	var named: Dictionary = _detect({
		"environment": {SteamInputDetector.ENV_VIRTUAL_PAD: "Steam Virtual Gamepad"},
	})
	assert_bool(SteamInputDetector.is_active(named)).is_true()
	var sdl: Dictionary = _detect({
		"environment": {SteamInputDetector.ENV_SDL_CONFIG: "0000,Steam Virtual Gamepad,a:b0,"},
	})
	assert_bool(SteamInputDetector.is_active(sdl)).is_true()


func test_a_virtual_pad_name_or_valve_guid_is_recognised() -> void:
	var by_name: Dictionary = _detect({
		"joy_names": PackedStringArray(["Steam Virtual Gamepad"]),
	})
	assert_bool(SteamInputDetector.is_active(by_name)).is_true()
	assert_str(str(by_name[SteamInputDetector.KEY_SOURCE])).is_equal(
		SteamInputDetector.SOURCE_JOYPAD
	)
	var by_guid: Dictionary = _detect({
		"joy_guids": PackedStringArray([XBOX_GUID, VALVE_GUID]),
	})
	assert_bool(SteamInputDetector.is_active(by_guid)).is_true()


func test_an_ordinary_pad_is_left_alone() -> void:
	var status: Dictionary = _detect({
		"joy_names": PackedStringArray(["XInput Gamepad"]),
		"joy_guids": PackedStringArray([XBOX_GUID]),
	})
	assert_bool(SteamInputDetector.is_active(status)).is_false()
	assert_bool(SteamInputDetector.is_valve_guid(XBOX_GUID)).is_false()
	assert_bool(SteamInputDetector.is_valve_guid(VALVE_GUID)).is_true()
	assert_bool(SteamInputDetector.is_valve_guid("too-short")).is_false()


func test_an_override_forces_either_answer_for_tooling() -> void:
	var forced_off: Dictionary = SteamInputDetector.detect_with_override(0)
	assert_bool(SteamInputDetector.is_active(forced_off)).is_false()
	var forced_on: Dictionary = SteamInputDetector.detect_with_override(1)
	assert_bool(SteamInputDetector.is_active(forced_on)).is_true()


func test_a_build_without_godotsteam_has_no_singleton() -> void:
	var singleton_present: bool = Engine.has_singleton("Steam")
	assert_bool(SteamInputDetector.steam_singleton() != null).is_equal(singleton_present)
	assert_bool(SteamInputDetector.open_configurator()).is_false()
