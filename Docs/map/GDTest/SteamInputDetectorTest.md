<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/SteamInputDetectorTest.gd` — `class_name SteamInputDetectorTest` extends `GdUnitTestSuite`

`140` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the Steam Input rules (Core/Input/SteamInputDetector.gd) with hand-built probe data, so every layer is proven without a pad, a Steam client or a GodotStea…

Constants:
- L14 `XBOX_GUID: String = "030000005e0400008e02000014010000"`
- L15 `VALVE_GUID: String = "03000000de2800000211000000000000"`

Public API:
- L48-52 `test_nothing_attached_leaves_in_game_remapping_available() -> void`
- L55-64 `test_the_steam_api_with_a_connected_pad_wins() -> void`
- L67-73 `test_an_uninitialised_client_cannot_open_the_configurator() -> void`
- L76-78 `test_a_running_client_with_no_pad_is_not_steam_input() -> void`
- L81-90 `test_big_picture_and_steam_deck_count_as_steam_input() -> void`
- L93-101 `test_a_virtual_pad_environment_entry_is_enough() -> void`
- L104-115 `test_a_virtual_pad_name_or_valve_guid_is_recognised() -> void`
- L118-126 `test_an_ordinary_pad_is_left_alone() -> void`
- L129-133 `test_an_override_forces_either_answer_for_tooling() -> void`
- L136-139 `test_a_build_without_godotsteam_has_no_singleton() -> void`

Private:
- L18-26 `_probe`
- L29-33 `_probe_with`
- L36-37 `_detect`
- L40-45 `_flag`

Uses: SteamInputDetector
Used by: —
Loads: —

