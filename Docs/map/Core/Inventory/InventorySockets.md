<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Inventory/InventorySockets.gd` — `class_name InventorySockets` extends `RefCounted`

`117` lines · [back to the map](../../../CODEBASE_MAP.md)

> The two calls the bag window needs to move a stone between the tray and an item's slot. Kept out of `GameState` because that class is at its size ceiling, and b…

Sections: Public Methods · Private Methods

Public API:
- L14-26 `static socket(state: GameState, host_id: int, stone_id: int, slot: int = -1) -> bool` — Puts the stone `stone_id` into `host_id`'s slot and re-syncs the loadout, so the socketed item resolves differently on the very next number. `slot` is -1 to fil…
- L31-37 `static unsocket(state: GameState, host_id: int, slot: int) -> PlacedItem` — Takes the stone out of `slot` and parks it in the stash, where it grants its own numbers again. Null when the slot was already empty.
- L41-43 `static is_stone(state: GameState, instance_id: int) -> bool` — True when `instance_id` is a stone the bag owns - placed, stashed or already socketed.
- L48-50 `static is_socket_target(state: GameState, instance_id: int) -> bool` — True when `instance_id` offers at least one socket, so the item panel that describes it has a socket row worth keeping on screen while a stone is in hand.
- L56-62 `static can_fill_slot(state: GameState, held_id: int, host_id: int) -> bool` — True when `host_id` can take the stone `held_id` right now: a stone in hand, a host that offers sockets and one of them still free. The window reads it for the…
- L68-74 `static displaced_by_socket(state: GameState, host_id: int, slot: int) -> PlacedItem` — The stone a drop into `slot` would evict from `host_id`, or null when that slot is empty. A named slot replaces whatever sits in it, and the evicted stone lands…
- L80-88 `static focus_of(state: GameState, preferred_id: int) -> int` — The instance the item panel should describe while a stone is in hand: `preferred_id` when the bag still owns it and it takes a stone, otherwise the first slotte…
- L94-97 `static hold_focus(state: GameState, inspected_id: int, last_id: int) -> int` — The instance to describe when a stone is lifted: the item the panel is already on when it takes a stone, otherwise `last_id` (the last one the player looked at)…
- L103-106 `static keeps_focus(state: GameState, held_id: int, inspected_id: int, entered_id: int) -> bool` — True when a hover on `entered_id` must leave the panel where it is: a stone is in hand and the panel is already describing an item that takes one. That is what…

Private:
- L110-116 `_definition_of`

Uses: GameState, ItemDefinition, PlacedItem
Used by: GDTest/InventoryGuardPlaytestTest.gd, GDTest/RunSaveSerializerTest.gd, Scenes/HUD/InventoryPopup.gd
Loads: —

