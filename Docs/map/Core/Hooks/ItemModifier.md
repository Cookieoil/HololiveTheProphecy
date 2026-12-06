<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Hooks/ItemModifier.gd` — `class_name ItemModifier` extends `CombatModifier`

`122` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L78-82 `on_hook(event: HookEvent) -> void` — The reactive half: every beat the item's socket row listens to is handed to `StoneRunner`, which decides whether a trigger is about this event. The item never n…

Private:
- L36-47 `_init`
- L87-88 `_numbers`
- L93-96 `_bank`
- L99-120 `_apply`

Uses: CombatModifier, CompiledItemEffect, HookEvent, ItemDefinition, ModifierKeys, ModifierQuery, PlacedItem, StoneEffect, StoneRunner, Unit
Used by: Core/Hooks/InventoryLoadout.gd, GDTest/ItemSocketTest.gd
Loads: —

