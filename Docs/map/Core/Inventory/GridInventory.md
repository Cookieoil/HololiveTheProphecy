<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Inventory/GridInventory.gd` — `class_name GridInventory` extends `RefCounted`

`455` lines · [back to the map](../../../CODEBASE_MAP.md)

> The squad's shared bag: a fixed grid every placed item sits in, plus a stash for the items that do not fit yet. Sharing is the point. An item that is *placed* c…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L17 `DEFAULT_WIDTH: int = 8` — The shipped bag is 8x8: room for a packed squad carry without turning the window into a spreadsheet. `config.json` carries the same pair.
- L18 `DEFAULT_HEIGHT: int = 8`
- L20 `MAX_DIMENSION: int = 12` — The widest and tallest a bag may be, so a bad config cannot make a grid nobody can draw.

State:
- L24 `width: int = DEFAULT_WIDTH`
- L25 `height: int = DEFAULT_HEIGHT`
- L27 `placed: Array[PlacedItem] = []` — The instances sitting in the grid, in the order they were placed.
- L29 `stash: Array[PlacedItem] = []` — The instances that do not fit yet. They grant nothing until they are placed.
- L33 `_next_instance_id: int = 1`
- L35 `_socketed: Dictionary = {}`

Public API:
- L46-48 `resize(p_width: int, p_height: int) -> void` — Sets the grid size, clamped to something drawable. Placed items are left where they are, so a caller that shrinks the bag is expected to have made room first.
- L52-56 `clear() -> void` — Empties the bag completely, keeping its size.
- L60-61 `is_inside(cell: Vector2i) -> bool` — True when `cell` is inside the grid.
- L65-69 `item_at(cell: Vector2i) -> PlacedItem` — The instance covering `cell`, or null when the cell is free.
- L73-84 `find(instance_id: int) -> PlacedItem` — The instance with this id, in the grid, the stash or a stone slot, or null when there is none.
- L90-94 `host_of(instance_id: int) -> PlacedItem` — The item `instance_id` is socketed into, or null when it is not socketed anywhere. A socketed stone is owned by its host rather than by the grid, so it must nev…
- L98-104 `slot_of(host: PlacedItem, instance_id: int) -> int` — The slot of `host` that holds `instance_id`, or -1 when it holds none.
- L108-116 `socketed_stones() -> Array[PlacedItem]` — Every stone socketed into something in the bag, in grid then stash then slot order.
- L121-129 `can_place_offsets(offsets: Array[Vector2i], origin: Vector2i, ignore_instance_id: int = -1) -> bool` — True when `offsets`, anchored at `origin`, is inside the grid and touches nothing but the instance the caller is moving (`ignore_instance_id`).
- L133-136 `can_place(definition: ItemDefinition, origin: Vector2i, rotation: int = 0, ignore_instance_id: int = -1) -> bool` — True when `definition`, anchored at `origin` and turned `rotation`, fits.
- L140-147 `place(definition: ItemDefinition, origin: Vector2i, rotation: int = 0) -> PlacedItem` — Places a new instance of `definition`, or returns null when it does not fit there.
- L152-161 `place_first_fit(definition: ItemDefinition) -> PlacedItem` — Places `definition` in the first free spot, trying every rotation and every origin. Returns null when the bag has no room for it at all.
- L165-170 `stash_item(definition: ItemDefinition) -> PlacedItem` — Puts a new instance of `definition` into the stash, where it grants nothing until it is placed.
- L176-188 `move_instance(instance_id: int, origin: Vector2i, rotation: int) -> bool` — Moves a placed or stashed instance to `origin`. A stashed instance leaves the stash only once the move succeeds, so a refused drop never loses an item. A socket…
- L192-199 `unplace(instance_id: int) -> PlacedItem` — Lifts a placed instance back into the stash and returns it. Null when it was not placed.
- L210-229 `socket_stone(host_id: int, stone_id: int, slot: int = -1) -> bool` — Puts the loose instance `stone_id` into `host_id`'s slot and returns true when it moved. `slot` is -1 to take the first empty one, which is what a drop on the i…
- L234-248 `unsocket_stone(host_id: int, slot: int) -> PlacedItem` — Takes the stone out of `slot` and parks it in the stash, where it grants its own numbers again. Null when the slot was already empty.
- L253-254 `next_instance_id() -> int` — The id the next built instance will carry, so a bag read back from a run checkpoint keeps numbering where it stopped instead of handing out an id a placed item…
- L259-268 `restore_instance(instance: PlacedItem, is_placed: bool) -> void` — Puts one instance the caller rebuilt back into the bag, in the tray when `is_placed` is false, and moves the id counter past it.
- L273-278 `restore_socketed(host: PlacedItem, slot: int, stone: PlacedItem) -> void` — Puts one rebuilt stone back into `host`'s slot, where it grants nothing of its own and changes the host instead. Used by the run checkpoint, which stores each s…
- L283-284 `restore_next_instance_id(value: int) -> void` — Raises the id counter to `value`, so a restored bag never reuses an id whose instance was consumed (crafted away) before the checkpoint was taken.
- L288-292 `all_instances() -> Array[PlacedItem]` — Every instance the bag owns, grid first.
- L296-301 `owned_count(item_id: String) -> int` — How many instances of `item_id` the bag owns, placed and stashed together.
- L305-309 `owned_counts() -> Dictionary` — What the bag owns, as item id -> count. What a recipe is checked against.
- L314-326 `missing_components(recipe_id: String, definitions: Dictionary) -> PackedStringArray` — The component ids `recipe_id` is still missing, with duplicates kept, so a recipe that needs two whetstones reports the second one too.
- L330-334 `can_craft(recipe_id: String, definitions: Dictionary) -> bool` — True when every component of `recipe_id` is in the bag.
- L339-347 `craftable(definitions: Dictionary) -> PackedStringArray` — Every recipe in `definitions` whose components are all in the bag, sorted by id so the window and a test list them the same way.
- L355-374 `craft(recipe_id: String, definitions: Dictionary) -> PlacedItem` — Consumes `recipe_id`'s components and builds it, landing the finished item where the first consumed component sat - so the upgrade grows out of the hole the par…
- L380-381 `totals(definitions: Dictionary) -> Dictionary` — The totals every placed item adds to the squad, keyed by the modifier vocabulary, for the window's summary strip. Flat amounts add up and multipliers compound,…
- L387-403 `totals_for_scope(definitions: Dictionary, scope: String) -> Dictionary` — The totals the placed items on one side of the exchange add up to. An item scoped to the enemies changes the numbers the enemy side resolves, so folding it into…
- L408-419 `socketed_definitions(instance: PlacedItem, definitions: Dictionary) -> Array[ItemDefinition]` — The definitions of the stones in `instance`'s sockets, one entry per slot and null for an empty one. The shape `StoneEffect` reads: slot 0 twists the item, ever…

Private:
- L39-40 `_init`
- L423-427 `_make_instance`
- L430-446 `_consumption_plan`
- L449-453 `_erase`

Uses: ItemDefinition, ModifierKeys, PlacedItem, StoneEffect
Used by: Core/GameState.gd, Core/Hooks/InventoryLoadout.gd, Core/Save/RunSaveSerializer.gd, GDTest/GridInventoryTest.gd, GDTest/InventoryScreenFitTest.gd, GDTest/InventoryWindowPlaytestTest.gd, GDTest/ItemShapeIconTest.gd, GDTest/ItemSocketTest.gd, Scenes/HUD/InventoryGridCanvas.gd, Scenes/HUD/InventoryPopup.gd, Scenes/HUD/InventoryTooltipBuilder.gd, Tools/ItemRules.gd
Loads: —

