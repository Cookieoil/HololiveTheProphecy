<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Inventory/InventorySockets.gd` — `class_name InventorySockets` extends `RefCounted`

`38` lines · [back to the map](../../../CODEBASE_MAP.md)

> The two calls the bag window needs to move a stone between the tray and an item's slot. Kept out of `GameState` because that class is at its size ceiling, and b…

Sections: Public Methods

Public API:
- L14-26 `static socket(state: GameState, host_id: int, stone_id: int, slot: int = -1) -> bool` — Puts the stone `stone_id` into `host_id`'s slot and re-syncs the loadout, so the socketed item resolves differently on the very next number. `slot` is -1 to fil…
- L31-37 `static unsocket(state: GameState, host_id: int, slot: int) -> PlacedItem` — Takes the stone out of `slot` and parks it in the stash, where it grants its own numbers again. Null when the slot was already empty.

Uses: GameState, ItemDefinition, PlacedItem
Used by: Scenes/HUD/InventoryPopup.gd
Loads: —

