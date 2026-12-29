<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/JsonCoerce.gd` — `class_name JsonCoerce` extends `RefCounted`

`73` lines · [back to the map](../../CODEBASE_MAP.md)

> Typed JSON coercion helpers shared by loaders, save serializers and settings records.

Sections: Public Methods

Public API:
- L7-23 `static to_int(value: Variant, fallback: int = 0) -> int` — Coerces a JSON scalar to int, accepting bool and numeric strings; else `fallback`.
- L27-38 `static to_int_plain(value: Variant, fallback: int) -> int` — Coerces int, float or an integer string to int; anything else returns `fallback`.
- L42-49 `static to_int_number(value: Variant, fallback: int) -> int` — Coerces int or float to int; any other type returns `fallback`.
- L53-63 `static to_bool(value: Variant, fallback: bool) -> bool` — Coerces a bool or non-zero number to bool; other types return `fallback`.
- L67-71 `static to_bool_strict(value: Variant, fallback: bool) -> bool` — Coerces a bool to bool; any non-bool value returns `fallback`.

Uses: —
Used by: Core/Audio/AudioSettings.gd, Core/DataLoader.gd, Core/FeatureFlags.gd, Core/GameState.gd, Core/Input/ControllerSettings.gd, Core/Input/HotkeySettings.gd, Core/Input/SteamInputDetector.gd, Core/PileSummary.gd, Core/Save/RunSaveSerializer.gd, Core/Telemetry/TelemetryConsent.gd, Core/Telemetry/TelemetrySchema.gd, Core/Unit.gd, GDTest/JsonCoerceTest.gd, GDTest/SettingsStorageTest.gd, Managers/DebugCommandRunner.gd, Scenes/HUD/SoundTabView.gd, Tools/dataBuilder.gd
Loads: —

