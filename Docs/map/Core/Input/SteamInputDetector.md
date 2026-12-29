<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Input/SteamInputDetector.gd` — `class_name SteamInputDetector` extends `RefCounted`

`304` lines · [back to the map](../../../CODEBASE_MAP.md)

> Answers one question: does Steam Input own this player's controller layout? Steam Input hides the real pad behind a virtual gamepad and translates every button…

Sections: Constants · Static Variables · Public Methods · Private Methods

Constants:
- L23 `SOURCE_NONE: String = ""`
- L24 `SOURCE_SINGLETON: String = "steam_singleton"`
- L25 `SOURCE_ENVIRONMENT: String = "environment"`
- L26 `SOURCE_JOYPAD: String = "joypad"`
- L31 `ENV_TENFOOT: String = "SteamTenfoot"` — Environment variables a Steam-launched game can see. `SteamTenfoot` is Big Picture and `SteamDeck` is the Deck's gaming mode: both mean Steam Input is the layer…
- L32 `ENV_DECK: String = "SteamDeck"`
- L33 `ENV_VIRTUAL_PAD: String = "SteamVirtualGamepadInfo"`
- L34 `ENV_SDL_CONFIG: String = "SDL_GAMECONTROLLERCONFIG"`
- L35 `ENV_PROBED: Array[String]`
- L38 `JOYPAD_NAME_MARKERS: Array[String] = [` — How Steam Input's virtual pad introduces itself, matched case-insensitively.
- L43 `VALVE_VENDOR_HEX: String = "de28"` — Valve's vendor id `0x28de`, little-endian in the GUID Godot reports, so an Xbox pad (`045e`) and a virtual Steam pad can never be confused for one another.
- L44 `GUID_VENDOR_OFFSET: int = 8`
- L45 `GUID_VENDOR_LENGTH: int = 4`
- L48 `KEY_ACTIVE: String = "active"` — Dictionary keys of a status, shared so the view never invents its own names.
- L49 `KEY_SOURCE: String = "source"`
- L50 `KEY_REASON: String = "reason"`
- L51 `KEY_CAN_OPEN: String = "can_open_configurator"`
- L52 `KEY_SINGLETON: String = "singleton"`
- L54 `REASON_SINGLETON: String`
- L55 `REASON_ENVIRONMENT: String`
- L56 `REASON_JOYPAD: String`
- L57 `REASON_NONE: String`

State:
- L61 `_steam_ready: bool = false`

Public API:
- L67-68 `static detect() -> Dictionary` — The live answer for this machine. Never throws and never blocks: a missing Steam API or an unreadable pad simply makes that probe report nothing.
- L74-84 `static detect_with_override(override: int) -> Dictionary` — The status for this machine with the player's own override applied: -1 keeps the detection, 0 forces in-game remapping, 1 forces the Steam lock. A tooling seam,…
- L88-89 `static is_active(status: Dictionary) -> bool` — True when `status` says Steam Input owns the layout.
- L96-104 `static initialise_steam() -> bool` — Starts the Steam API once, so the input calls below are legal. Returns true when this process has a usable Steam client behind it; false (with no side effect) w…
- L108-109 `static is_steam_ready() -> bool` — True once `initialise_steam()` has a live Steam client.
- L114-134 `static probe() -> Dictionary` — Every input the three probes read, as plain data. Split out from `detect()` so a test can hand the same shape in by hand instead of owning a controller.
- L140-153 `static detect_from_probe(probe_data: Dictionary) -> Dictionary` — The pure decision: probe data in, status out. Order matters - the Steam API is the strongest evidence and the only one that can open the configurator, so it is…
- L159-162 `static steam_singleton() -> Object` — The GodotSteam `Steam` singleton, or null when this build does not have it. Looked up by name on purpose: the project must compile and run with no GodotSteam in…
- L168-177 `static open_configurator() -> bool` — Asks the Steam API to open its own Controller Configurator for the player's pad. Returns false when the API is absent or refused, so the page can fall back to t…
- L182-185 `static is_valve_guid(guid: String) -> bool` — True when `guid` belongs to Valve hardware: the vendor id of every Steam pad and of the virtual gamepad Steam Input creates for third-party ones.

Private:
- L189-198 `_status`
- L201-205 `_init_succeeded`
- L208-219 `_environment_marker`
- L222-229 `_joypad_marker`
- L232-237 `_contains_steam_pad`
- L240-249 `_first_input_handle`
- L252-255 `_singleton_flag`
- L258-269 `_singleton_controller_count`
- L272-282 `_strings_of`
- L285-289 `_text_value`
- L292-294 `_flag_value`
- L297-298 `_to_bool`
- L301-302 `_to_int`

Uses: JsonCoerce
Used by: GDTest/HudTooltipTest.gd, GDTest/SteamInputDetectorTest.gd, Scenes/BattleScene/ControllerOptionBinding.gd, Scenes/HUD/ControllerTabView.gd
Loads: —

