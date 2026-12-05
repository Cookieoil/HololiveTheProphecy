<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Inventory/PlacedItem.gd` — `class_name PlacedItem` extends `RefCounted`

`84` lines · [back to the map](../../../CODEBASE_MAP.md)

> One item instance the bag owns: which definition it is, where it sits in the grid and how it is turned. The cells travel with the instance (`base_cells`, the fo…

Sections: Public Variables · Lifecycle Methods · Public Methods

State:
- L12 `instance_id: int = 0` — Stable id inside one inventory, so a drag can name the instance it picked up.
- L14 `item_id: String = ""` — The definition id this instance was built from.
- L16 `origin: Vector2i = Vector2i(-1, -1)` — The top-left cell of the footprint, or (-1, -1) while the instance sits in the stash.
- L18 `rotation: int = 0` — Quarter turns clockwise from the authored shape, 0-3.
- L20 `base_cells: Array[Vector2i] = []` — The footprint at rotation 0, normalised.
- L24 `socketed: Array[PlacedItem] = []` — The stones socketed into this item, one entry per slot and null for an empty one. A socketed stone is no longer in the grid, so it stops granting its own number…

Public API:
- L36-37 `is_placed() -> bool` — True when this instance lives in the grid rather than the stash.
- L41-42 `offsets() -> Array[Vector2i]` — The footprint at the current rotation, seen from the instance's own origin.
- L46-52 `cells() -> Array[Vector2i]` — The grid cells this instance covers. Empty while it sits in the stash.
- L56-57 `covers(cell: Vector2i) -> bool` — True when `cell` is one this instance covers.
- L61-64 `stone_in(slot: int) -> PlacedItem` — The stone in `slot`, or null when the slot is empty or does not exist.
- L68-69 `slot_count() -> int` — How many slots this instance offers. Read from the definition once, at creation.
- L73-77 `resize_slots(count: int) -> void` — Grows or shrinks the slot list to `count`, keeping what already sits in the slots that stay.
- L81-82 `static rotated_cells(base: Array[Vector2i], turns: int) -> Array[Vector2i]` — The footprint of a base shape turned `turns` quarter turns clockwise, normalised.

Private:
- L28-31 `_init`

Uses: ItemShape
Used by: Core/GameState.gd, Core/Hooks/InventoryLoadout.gd, Core/Hooks/ItemModifier.gd, Core/Inventory/GridInventory.gd, Core/Inventory/ItemProcResolver.gd, GDTest/GridInventoryTest.gd, GDTest/InventoryPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, GDTest/ItemStoneSocketTest.gd, Managers/DebugCommandRunner.gd, Scenes/HUD/InventoryGridCanvas.gd, Scenes/HUD/InventoryInspector.gd, Scenes/HUD/InventoryItemVisuals.gd, Scenes/HUD/InventoryPopup.gd, Scenes/HUD/InventoryStashView.gd
Loads: —

