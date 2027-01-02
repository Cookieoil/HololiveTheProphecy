<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Inventory/PlacedItem.gd` — `class_name PlacedItem` extends `RefCounted`

`108` lines · [back to the map](../../../CODEBASE_MAP.md)

> One item instance the bag owns: which definition it is, where it sits in the grid and how it is turned. The cells travel with the instance (`base_cells`, the fo…

Sections: Public Variables · Lifecycle Methods · Public Methods

State:
- L12 `instance_id: int = 0` — Stable id inside one inventory, so a drag can name the instance it picked up.
- L14 `item_id: String = ""` — The definition id this instance was built from.
- L17 `origin: Vector2i = Vector2i(-1, -1)` — The top-left cell of the footprint, or (-1, -1) while the instance sits in the stash or in a socket - neither takes a cell.
- L19 `rotation: int = 0` — Quarter turns clockwise from the authored shape, 0-3.
- L21 `base_cells: Array[Vector2i] = []` — The footprint at rotation 0, normalised.
- L25 `sockets: Array[int] = []` — The stone instance ids sitting in this item's sockets, one entry per slot and 0 for an empty one. Slot 0 is the primary slot: the stone there twists the item's…
- L30 `socket_gain: Dictionary = {}` — What the socket row has banked so far, as flat `String -> int` entries: `spent:<entry id>` for the share of a cap already taken, and `stat:<modifier key>` for t…

Public API:
- L42-43 `is_placed() -> bool` — True when this instance lives in the grid rather than the stash.
- L47-48 `offsets() -> Array[Vector2i]` — The footprint at the current rotation, seen from the instance's own origin.
- L52-58 `cells() -> Array[Vector2i]` — The grid cells this instance covers. Empty while it sits in the stash.
- L62-63 `covers(cell: Vector2i) -> bool` — True when `cell` is one this instance covers.
- L67-68 `static rotated_cells(base: Array[Vector2i], turns: int) -> Array[Vector2i]` — The footprint of a base shape turned `turns` quarter turns clockwise, normalised.
- L72-73 `socket_count() -> int` — How many stones this instance can hold.
- L77-80 `slot_at(slot: int) -> int` — The stone instance id in `slot`, or 0 when the slot is empty or does not exist.
- L84-85 `has_stone_in(slot: int) -> bool` — True when a stone sits in `slot`.
- L89-93 `first_open_slot() -> int` — The first slot with no stone in it, or -1 when every slot is full.
- L97-98 `has_open_socket() -> bool` — True when this instance still has somewhere to put a stone.
- L102-106 `resize_slots(count: int) -> void` — Grows or shrinks the slot row to `count`, keeping what already sits in the slots that stay.

Private:
- L34-37 `_init`

Uses: ItemShape
Used by: Core/GameState.gd, Core/Hooks/InventoryLoadout.gd, Core/Hooks/ItemModifier.gd, Core/Inventory/GridInventory.gd, Core/Inventory/InventorySockets.gd, Core/Save/RunSaveSerializer.gd, GDTest/GridInventoryTest.gd, GDTest/InventoryDragPlaytestTest.gd, GDTest/InventoryGuardPlaytestTest.gd, GDTest/InventoryInspectorPlaytestTest.gd, GDTest/InventoryModalPlaytestTest.gd, GDTest/InventoryPlaytestTest.gd, GDTest/InventoryViewportPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, GDTest/ItemShapeIconTest.gd, GDTest/ItemSocketTest.gd, GDTest/RunSaveCheckpointTest.gd, GDTest/RunSaveSerializerTest.gd, Managers/DebugCommandRunner.gd, Scenes/HUD/InventoryGridCanvas.gd, Scenes/HUD/InventoryInspector.gd, Scenes/HUD/InventoryPopup.gd, Scenes/HUD/InventoryStashView.gd, Scenes/HUD/InventoryTooltipBuilder.gd
Loads: —

