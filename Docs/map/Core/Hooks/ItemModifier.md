<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Hooks/ItemModifier.gd` — `class_name ItemModifier` extends `CombatModifier`

`160` lines · [back to the map](../../../CODEBASE_MAP.md)

> One item sitting in the squad's bag, presented as a pipeline modifier. An item belongs to the run rather than to a unit, so it has no `owner` and sorts under `O…

Sections: Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods

State:
- L23 `display_name: String = ""` — The name the inventory window and the log show. English source; localization rewrites it.
- L29 `_definition: ItemDefinition = null`
- L32 `_stones: Array[PlacedItem] = []`
- L34 `_definitions: Dictionary = {}`

Public API:
- L55-56 `layer() -> int` — Items resolve last: the card, the status and the passive have already had their say, so an item scales the total the board actually produced rather than a numbe…
- L60-61 `modify_flat(query: ModifierQuery) -> void` — Adds whatever flat keys the item declares for the end of the query its scope covers.
- L65-66 `modify_multiplier(query: ModifierQuery) -> void` — Scales by whatever ratio keys the item declares for the end of the query its scope covers.
- L71-74 `applies_to(unit: Unit) -> bool` — True when `unit` is on the side this item speaks to. A query with nobody on one end (a number that belongs to no unit) does not match that end, so it is never t…
- L78-79 `proc() -> ItemProcResolver.Plan` — The proc this item resolves right now, with every socketed stone folded in.
- L85-98 `on_hook(event: HookEvent) -> void` — The reactive half: one single-target hit an ally landed is the moment the item's proc may fire. Only an ally-scoped item procs - an item that speaks to the enem…

Private:
- L38-49 `_init`
- L102-106 `_rolls`
- L109-119 `_land_damage`
- L124-137 `_land_statuses`
- L138-158 `_apply`

Uses: CombatModifier, GameState, HookEvent, ItemDefinition, ItemProcResolver, ModifierKeys, ModifierQuery, PlacedItem, RunRng, Unit
Used by: Core/Hooks/InventoryLoadout.gd
Loads: —

