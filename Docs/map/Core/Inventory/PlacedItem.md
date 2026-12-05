<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Inventory/PlacedItem.gd` — `class_name PlacedItem` extends `RefCounted`

`60` lines · [back to the map](../../../CODEBASE_MAP.md)

> One item instance the bag owns: which definition it is, where it sits in the grid and how it is turned. The cells travel with the instance (`base_cells`, the fo…

Sections: Public Variables · Lifecycle Methods · Public Methods

State:
- L12 `instance_id: int = 0` — Stable id inside one inventory, so a drag can name the instance it picked up.
- L14 `item_id: String = ""` — The definition id this instance was built from.
- L16 `origin: Vector2i = Vector2i(-1, -1)` — The top-left cell of the footprint, or (-1, -1) while the instance sits in the stash.
- L18 `rotation: int = 0` — Quarter turns clockwise from the authored shape, 0-3.
- L20 `base_cells: Array[Vector2i] = []` — The footprint at rotation 0, normalised.

Public API:
- L32-33 `is_placed() -> bool` — True when this instance lives in the grid rather than the stash.
- L37-38 `offsets() -> Array[Vector2i]` — The footprint at the current rotation, seen from the instance's own origin.
- L42-48 `cells() -> Array[Vector2i]` — The grid cells this instance covers. Empty while it sits in the stash.
- L52-53 `covers(cell: Vector2i) -> bool` — True when `cell` is one this instance covers.
- L57-58 `static rotated_cells(base: Array[Vector2i], turns: int) -> Array[Vector2i]` — The footprint of a base shape turned `turns` quarter turns clockwise, normalised.

Private:
- L24-27 `_init`

Uses: ItemShape
Used by: Core/GameState.gd, Core/Hooks/InventoryLoadout.gd, Core/Inventory/GridInventory.gd, Core/Save/RunSaveSerializer.gd, GDTest/GridInventoryTest.gd, GDTest/InventoryPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, GDTest/RunSaveCheckpointTest.gd, GDTest/RunSaveSerializerTest.gd, Managers/DebugCommandRunner.gd, Scenes/HUD/InventoryGridCanvas.gd, Scenes/HUD/InventoryPopup.gd, Scenes/HUD/InventoryStashView.gd
Loads: —

