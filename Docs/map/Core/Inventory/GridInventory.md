<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Inventory/GridInventory.gd` — `class_name GridInventory` extends `RefCounted`

`336` lines · [back to the map](../../../CODEBASE_MAP.md)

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

Public API:
- L44-46 `resize(p_width: int, p_height: int) -> void` — Sets the grid size, clamped to something drawable. Placed items are left where they are, so a caller that shrinks the bag is expected to have made room first.
- L50-53 `clear() -> void` — Empties the bag completely, keeping its size.
- L57-58 `is_inside(cell: Vector2i) -> bool` — True when `cell` is inside the grid.
- L62-66 `item_at(cell: Vector2i) -> PlacedItem` — The instance covering `cell`, or null when the cell is free.
- L70-77 `find(instance_id: int) -> PlacedItem` — The instance with this id, in the grid or the stash, or null when there is none.
- L82-90 `can_place_offsets(offsets: Array[Vector2i], origin: Vector2i, ignore_instance_id: int = -1) -> bool` — True when `offsets`, anchored at `origin`, is inside the grid and touches nothing but the instance the caller is moving (`ignore_instance_id`).
- L94-97 `can_place(definition: ItemDefinition, origin: Vector2i, rotation: int = 0, ignore_instance_id: int = -1) -> bool` — True when `definition`, anchored at `origin` and turned `rotation`, fits.
- L101-108 `place(definition: ItemDefinition, origin: Vector2i, rotation: int = 0) -> PlacedItem` — Places a new instance of `definition`, or returns null when it does not fit there.
- L113-122 `place_first_fit(definition: ItemDefinition) -> PlacedItem` — Places `definition` in the first free spot, trying every rotation and every origin. Returns null when the bag has no room for it at all.
- L126-131 `stash_item(definition: ItemDefinition) -> PlacedItem` — Puts a new instance of `definition` into the stash, where it grants nothing until it is placed.
- L136-148 `move_instance(instance_id: int, origin: Vector2i, rotation: int) -> bool` — Moves a placed or stashed instance to `origin`. A stashed instance leaves the stash only once the move succeeds, so a refused drop never loses an item.
- L152-159 `unplace(instance_id: int) -> PlacedItem` — Lifts a placed instance back into the stash and returns it. Null when it was not placed.
- L164-165 `next_instance_id() -> int` — The id the next built instance will carry, so a bag read back from a run checkpoint keeps numbering where it stopped instead of handing out an id a placed item…
- L170-179 `restore_instance(instance: PlacedItem, is_placed: bool) -> void` — Puts one instance the caller rebuilt back into the bag, in the tray when `is_placed` is false, and moves the id counter past it.
- L184-185 `restore_next_instance_id(value: int) -> void` — Raises the id counter to `value`, so a restored bag never reuses an id whose instance was consumed (crafted away) before the checkpoint was taken.
- L189-193 `all_instances() -> Array[PlacedItem]` — Every instance the bag owns, grid first.
- L197-202 `owned_count(item_id: String) -> int` — How many instances of `item_id` the bag owns, placed and stashed together.
- L206-210 `owned_counts() -> Dictionary` — What the bag owns, as item id -> count. What a recipe is checked against.
- L215-227 `missing_components(recipe_id: String, definitions: Dictionary) -> PackedStringArray` — The component ids `recipe_id` is still missing, with duplicates kept, so a recipe that needs two whetstones reports the second one too.
- L231-235 `can_craft(recipe_id: String, definitions: Dictionary) -> bool` — True when every component of `recipe_id` is in the bag.
- L240-248 `craftable(definitions: Dictionary) -> PackedStringArray` — Every recipe in `definitions` whose components are all in the bag, sorted by id so the window and a test list them the same way.
- L256-275 `craft(recipe_id: String, definitions: Dictionary) -> PlacedItem` — Consumes `recipe_id`'s components and builds it, landing the finished item where the first consumed component sat - so the upgrade grows out of the hole the par…
- L281-282 `totals(definitions: Dictionary) -> Dictionary` — The totals every placed item adds to the squad, keyed by the modifier vocabulary, for the window's summary strip. Flat amounts add up and multipliers compound,…
- L288-301 `totals_for_scope(definitions: Dictionary, scope: String) -> Dictionary` — The totals the placed items on one side of the exchange add up to. An item scoped to the enemies changes the numbers the enemy side resolves, so folding it into…

Private:
- L37-38 `_init`
- L305-308 `_make_instance`
- L313-329 `_consumption_plan`
- L332-334 `_erase`

Uses: ItemDefinition, ModifierKeys, PlacedItem
Used by: Core/GameState.gd, Core/Hooks/InventoryLoadout.gd, Core/Save/RunSaveSerializer.gd, GDTest/GridInventoryTest.gd, GDTest/InventoryWindowPlaytestTest.gd, Scenes/HUD/InventoryGridCanvas.gd, Tools/ItemRules.gd
Loads: —

