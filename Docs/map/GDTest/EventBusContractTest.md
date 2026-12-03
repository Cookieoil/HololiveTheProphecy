<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/EventBusContractTest.gd` — `class_name EventBusContractTest` extends `GdUnitTestSuite`

`110` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the global bus to signals something actually reads: every `EventBus` signal needs a shipped listener and a shipped emitter, and the bus may not re-declare…

Sections: Helpers · The contract

Constants:
- L13 `EVENT_BUS_PATH: String = "res://Managers/EventBus.gd"` — The bus itself, read as a script so its declared signals can be enumerated.
- L15 `UNIT_PATH: String = "res://Core/Unit.gd"` — The model whose own signals the bus must never shadow.
- L17 `NON_SHIPPED_DIRS: PackedStringArray = [` — Directories whose scripts never ship, so a `connect(` there cannot serve a player.

Public API:
- L76-88 `test_every_bus_signal_has_a_shipped_listener() -> void`
- L91-99 `test_every_bus_signal_has_a_shipped_emitter() -> void`
- L102-108 `test_the_bus_does_not_duplicate_a_model_signal() -> void`

Private:
- L24-27 `_shipped_sources`
- L30-42 `_collect_scripts`
- L45-59 `_signal_names`
- L64-71 `_has_reference`

Uses: —
Used by: —
Loads: res://Managers/EventBus.gd, res://Core/Unit.gd, res://GDTest, res://Tools, res://addons, res://reports, res://Trash, res://bin, res://.godot, res://

