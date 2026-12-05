<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Hooks/InventoryLoadout.gd` — `class_name InventoryLoadout` extends `RefCounted`

`59` lines · [back to the map](../../../CODEBASE_MAP.md)

> Turns the items sitting in a run's bag into the modifiers the run carries. Only a *placed* item counts. An instance in the stash is owned but inert, which is th…

Sections: Constants · Public Methods · Private Methods

Constants:
- L15 `FLAG: String = "grid_inventory"` — The staged flag that switches the shared bag on for a run. Off installs nothing at all, so the rollback is one JSON edit rather than a rewrite.

Public API:
- L24-36 `static build(inventory: GridInventory, definitions: Dictionary) -> Array[CombatModifier]` — One modifier per placed item, in the order the items were placed. An id with no definition contributes nothing: the loader and the data gate report the typo, an…
- L41-47 `static without_items(modifiers: Array[CombatModifier]) -> Array[CombatModifier]` — `modifiers` without the items it already carries, so a re-sync replaces the loadout instead of doubling every number the bag touches.

Private:
- L53-57 `_has_stone`

Uses: CombatModifier, GridInventory, ItemDefinition, ItemModifier, PlacedItem
Used by: Core/GameState.gd, GDTest/GridInventoryTest.gd, GDTest/HookPipelineParityTest.gd
Loads: —

