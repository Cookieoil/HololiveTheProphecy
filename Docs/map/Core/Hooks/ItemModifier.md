<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Hooks/ItemModifier.gd` — `class_name ItemModifier` extends `CombatModifier`

`84` lines · [back to the map](../../../CODEBASE_MAP.md)

> One item sitting in the squad's bag, presented as a pipeline modifier. An item belongs to the run rather than to a unit, so it has no `owner` and sorts under `O…

Sections: Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods

State:
- L18 `display_name: String = ""` — The name the inventory window and the log show. English source; localization rewrites it.
- L24 `_definition: ItemDefinition = null`

Public API:
- L39-40 `layer() -> int` — Items resolve last: the card, the status and the passive have already had their say, so an item scales the total the board actually produced rather than a numbe…
- L44-45 `modify_flat(query: ModifierQuery) -> void` — Adds whatever flat keys the item declares for the end of the query its scope covers.
- L49-50 `modify_multiplier(query: ModifierQuery) -> void` — Scales by whatever ratio keys the item declares for the end of the query its scope covers.
- L55-58 `applies_to(unit: Unit) -> bool` — True when `unit` is on the side this item speaks to. A query with nobody on one end (a number that belongs to no unit) does not match that end, so it is never t…

Private:
- L28-33 `_init`
- L62-82 `_apply`

Uses: CombatModifier, ItemDefinition, ModifierKeys, ModifierQuery, Unit
Used by: Core/Hooks/InventoryLoadout.gd
Loads: —

