<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Input/SteamInputDetector.gd` — `class_name SteamInputDetector` extends `RefCounted`

`327` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L65 `_steam_ready: bool = false`

Public API:
- L71-72 `static detect() -> Dictionary` — The live answer for this machine. Never throws and never blocks: a missing Steam API or an unreadable pad simply makes that probe report nothing.
- L78-90 `static detect_with_override(override: int) -> Dictionary` — The status for this machine with the player's own override applied: -1 keeps the detection, 0 forces in-game remapping, 1 forces the Steam lock. A tooling seam,…
- L94-95 `static is_active(status: Dictionary) -> bool` — True when `status` says Steam Input owns the layout.
- L102-110 `static initialise_steam() -> bool` — Starts the Steam API once, so the input calls below are legal. Returns true when this process has a usable Steam client behind it; false (with no side effect) w…
- L114-115 `static is_steam_ready() -> bool` — True once `initialise_steam()` has a live Steam client.
- L120-140 `static probe() -> Dictionary` — Every input the three probes read, as plain data. Split out from `detect()` so a test can hand the same shape in by hand instead of owning a controller.
- L146-161 `static detect_from_probe(probe_data: Dictionary) -> Dictionary` — The pure decision: probe data in, status out. Order matters - the Steam API is the strongest evidence and the only one that can open the configurator, so it is…
- L167-170 `static steam_singleton() -> Object` — The GodotSteam `Steam` singleton, or null when this build does not have it. Looked up by name on purpose: the project must compile and run with no GodotSteam in…
- L176-185 `static open_configurator() -> bool` — Asks the Steam API to open its own Controller Configurator for the player's pad. Returns false when the API is absent or refused, so the page can fall back to t…
- L190-193 `static is_valve_guid(guid: String) -> bool` — True when `guid` belongs to Valve hardware: the vendor id of every Steam pad and of the virtual gamepad Steam Input creates for third-party ones.

Private:
- L197-206 `_status`
- L209-213 `_init_succeeded`
- L216-227 `_environment_marker`
- L230-237 `_joypad_marker`
- L240-245 `_contains_steam_pad`
- L248-257 `_first_input_handle`
- L260-263 `_singleton_flag`
- L266-277 `_singleton_controller_count`
- L280-290 `_strings_of`
- L293-297 `_text_value`
- L300-302 `_flag_value`
- L305-315 `_to_bool`
- L318-325 `_to_int`

Uses: —
Used by: GDTest/SteamInputDetectorTest.gd, Scenes/BattleScene/ControllerOptionBinding.gd, Scenes/HUD/ControllerTabView.gd
Loads: —

