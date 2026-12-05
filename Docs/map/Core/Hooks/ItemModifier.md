<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Hooks/ItemModifier.gd` — `class_name ItemModifier` extends `CombatModifier`

`123` lines · [back to the map](../../../CODEBASE_MAP.md)

> One item sitting in the squad's bag, presented as a pipeline modifier. An item belongs to the run rather than to a unit, so it has no `owner` and sorts under `O…

Sections: Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods

State:
- L22 `display_name: String = ""` — The name the inventory window and the log show. English source; localization rewrites it.
- L28 `_definition: ItemDefinition = null`
- L30 `_instance: PlacedItem = null`
- L32 `_stones: Array[ItemDefinition] = []`

Public API:
- L53-54 `layer() -> int` — Items resolve last: the card, the status and the passive have already had their say, so an item scales the total the board actually produced rather than a numbe…
- L58-59 `modify_flat(query: ModifierQuery) -> void` — Adds whatever flat keys the item resolves with for the end of the query its scope covers.
- L63-64 `modify_multiplier(query: ModifierQuery) -> void` — Scales by whatever ratio keys the item resolves with for the end of the query its scope covers.
- L69-72 `applies_to(unit: Unit) -> bool` — True when `unit` is on the side this item speaks to. A query with nobody on one end (a number that belongs to no unit) does not match that end, so it is never t…
- L77-83 `on_hook(event: HookEvent) -> void` — The reactive half: a round-start stone pays out when the round starts, and an on-hit stone rolls when a hit lands on the side this item speaks for.

Private:
- L36-47 `_init`
- L88-89 `_numbers`
- L94-97 `_bank`
- L100-121 `_apply`

Uses: CombatModifier, HookEvent, ItemDefinition, ModifierKeys, ModifierQuery, PlacedItem, StoneEffect, Unit
Used by: Core/Hooks/InventoryLoadout.gd, GDTest/ItemSocketTest.gd
Loads: —

