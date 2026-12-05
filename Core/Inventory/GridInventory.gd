class_name GridInventory
extends RefCounted
## The squad's shared bag: a fixed grid every placed item sits in, plus a stash for the items
## that do not fit yet.
##
## Sharing is the point. An item that is *placed* changes every ally's numbers; an item in the
## stash changes nothing, so the endgame is a packing problem rather than a list of everything the
## run ever bought. Crafting is where the space runs out: a finished item is bigger than the
## components it eats, so a craft that frees no room has to be paid for by rearranging first.
##
## Pure data - no nodes, no signals, no rendering. Every method returns what happened and the
## caller decides what to draw, which is what lets a test pack a hundred items in memory.

#region Constants
## The shipped bag is 8x8: room for a packed squad carry without turning the window into a
## spreadsheet. `config.json` carries the same pair.
const DEFAULT_WIDTH: int = 8
const DEFAULT_HEIGHT: int = 8
## The widest and tallest a bag may be, so a bad config cannot make a grid nobody can draw.
const MAX_DIMENSION: int = 12
#endregion

#region Public Variables
var width: int = DEFAULT_WIDTH
var height: int = DEFAULT_HEIGHT
## The instances sitting in the grid, in the order they were placed.
var placed: Array[PlacedItem] = []
## The instances that do not fit yet. They grant nothing until they are placed.
var stash: Array[PlacedItem] = []
#endregion

#region Private Variables
var _next_instance_id: int = 1
#endregion

#region Lifecycle Methods
func _init(p_width: int = DEFAULT_WIDTH, p_height: int = DEFAULT_HEIGHT) -> void:
	resize(p_width, p_height)
#endregion

#region Public Methods
## Sets the grid size, clamped to something drawable. Placed items are left where they are, so a
## caller that shrinks the bag is expected to have made room first.
func resize(p_width: int, p_height: int) -> void:
	width = clampi(p_width, 1, MAX_DIMENSION)
	height = clampi(p_height, 1, MAX_DIMENSION)


## Empties the bag completely, keeping its size.
func clear() -> void:
	placed.clear()
	stash.clear()
	_next_instance_id = 1


## True when `cell` is inside the grid.
func is_inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < height


## The instance covering `cell`, or null when the cell is free.
func item_at(cell: Vector2i) -> PlacedItem:
	for instance: PlacedItem in placed:
		if instance.covers(cell):
			return instance
	return null


## The instance with this id, in the grid, the stash or a stone slot, or null when there is none.
func find(instance_id: int) -> PlacedItem:
	for instance: PlacedItem in placed:
		if instance.instance_id == instance_id:
			return instance
	for instance: PlacedItem in stash:
		if instance.instance_id == instance_id:
			return instance
	for instance: PlacedItem in socketed_stones():
		if instance.instance_id == instance_id:
			return instance
	return null


## True when `offsets`, anchored at `origin`, is inside the grid and touches nothing but the
## instance the caller is moving (`ignore_instance_id`).
func can_place_offsets(offsets: Array[Vector2i], origin: Vector2i, ignore_instance_id: int = -1) -> bool:
	for offset: Vector2i in offsets:
		if not is_inside(origin + offset):
			return false
	for offset: Vector2i in offsets:
		var holder: PlacedItem = item_at(origin + offset)
		if holder != null and holder.instance_id != ignore_instance_id:
			return false
	return true


## True when `definition`, anchored at `origin` and turned `rotation`, fits.
func can_place(definition: ItemDefinition, origin: Vector2i, rotation: int = 0, ignore_instance_id: int = -1) -> bool:
	if definition == null or not definition.shape.is_valid():
		return false
	return can_place_offsets(definition.shape.rotated(rotation).cells, origin, ignore_instance_id)


## Places a new instance of `definition`, or returns null when it does not fit there.
func place(definition: ItemDefinition, origin: Vector2i, rotation: int = 0) -> PlacedItem:
	if not can_place(definition, origin, rotation):
		return null
	var instance: PlacedItem = _make_instance(definition)
	instance.origin = origin
	instance.rotation = posmod(rotation, 4)
	placed.append(instance)
	return instance


## Places `definition` in the first free spot, trying every rotation and every origin. Returns
## null when the bag has no room for it at all.
func place_first_fit(definition: ItemDefinition) -> PlacedItem:
	if definition == null:
		return null
	for rotation: int in 4:
		for y: int in height:
			for x: int in width:
				var instance: PlacedItem = place(definition, Vector2i(x, y), rotation)
				if instance != null:
					return instance
	return null


## Puts a new instance of `definition` into the stash, where it grants nothing until it is placed.
func stash_item(definition: ItemDefinition) -> PlacedItem:
	if definition == null:
		return null
	var instance: PlacedItem = _make_instance(definition)
	stash.append(instance)
	return instance


## Moves a placed or stashed instance to `origin`. A stashed instance leaves the stash only once
## the move succeeds, so a refused drop never loses an item.
func move_instance(instance_id: int, origin: Vector2i, rotation: int) -> bool:
	var instance: PlacedItem = find(instance_id)
	if instance == null:
		return false
	var offsets: Array[Vector2i] = PlacedItem.rotated_cells(instance.base_cells, rotation)
	if not can_place_offsets(offsets, origin, instance_id):
		return false
	stash.erase(instance)
	instance.rotation = posmod(rotation, 4)
	if not placed.has(instance):
		placed.append(instance)
	instance.origin = origin
	return true


## Lifts a placed instance back into the stash and returns it. Null when it was not placed.
func unplace(instance_id: int) -> PlacedItem:
	var instance: PlacedItem = find(instance_id)
	if instance == null or not placed.has(instance):
		return null
	placed.erase(instance)
	instance.origin = Vector2i(-1, -1)
	stash.append(instance)
	return instance


## Every instance the bag owns, grid first.
func all_instances() -> Array[PlacedItem]:
	var owned: Array[PlacedItem] = []
	owned.append_array(placed)
	owned.append_array(stash)
	return owned


## Every stone socketed into something in the bag, in grid then stash then slot order.
func socketed_stones() -> Array[PlacedItem]:
	var stones: Array[PlacedItem] = []
	for instance: PlacedItem in all_instances():
		for stone: PlacedItem in instance.socketed:
			if stone != null:
				stones.append(stone)
	return stones


## Puts the stone `stone_id` into one of `host_id`'s slots and returns true when it moved. A stone
## already in that slot goes back to the stash, and the stone that moved leaves the grid - a
## socketed stone grants nothing on its own, it changes the item it sits in.
##
## False when either id names nothing, when the slot does not exist, or when the named stone is
## already in this host - so a refused socket never loses what the player was holding.
func socket_stone(host_id: int, slot: int, stone_id: int) -> bool:
	var host: PlacedItem = find(host_id)
	var stone: PlacedItem = find(stone_id)
	if host == null or stone == null or host == stone:
		return false
	if slot < 0 or slot >= host.slot_count():
		return false
	if host.socketed.has(stone):
		return false
	_erase(stone)
	var displaced: PlacedItem = host.socketed[slot]
	host.socketed[slot] = stone
	if displaced != null:
		stash.append(displaced)
	return true


## Takes the stone out of `slot` and parks it back in the stash, returning it. Null when the slot
## was already empty.
func unsocket_stone(host_id: int, slot: int) -> PlacedItem:
	var host: PlacedItem = find(host_id)
	if host == null or slot < 0 or slot >= host.slot_count():
		return null
	var stone: PlacedItem = host.socketed[slot]
	if stone == null:
		return null
	host.socketed[slot] = null
	stash.append(stone)
	return stone


## How many instances of `item_id` the bag owns, placed and stashed together.
func owned_count(item_id: String) -> int:
	var count: int = 0
	for instance: PlacedItem in all_instances():
		if instance.item_id == item_id:
			count += 1
	return count


## What the bag owns, as item id -> count. What a recipe is checked against.
func owned_counts() -> Dictionary:
	var counts: Dictionary = {}
	for instance: PlacedItem in all_instances():
		counts[instance.item_id] = ModifierKeys.count(counts.get(instance.item_id, 0)) + 1
	return counts


## The component ids `recipe_id` is still missing, with duplicates kept, so a recipe that needs two
## whetstones reports the second one too.
func missing_components(recipe_id: String, definitions: Dictionary) -> PackedStringArray:
	var missing: PackedStringArray = PackedStringArray()
	var definition: ItemDefinition = ItemDefinition.find(definitions, recipe_id)
	if definition == null or definition.recipe.is_empty():
		return missing
	var remaining: Dictionary = owned_counts()
	for ingredient: String in definition.recipe:
		var available: int = ModifierKeys.count(remaining.get(ingredient, 0))
		if available <= 0:
			missing.append(ingredient)
			continue
		remaining[ingredient] = available - 1
	return missing


## True when every component of `recipe_id` is in the bag.
func can_craft(recipe_id: String, definitions: Dictionary) -> bool:
	var definition: ItemDefinition = ItemDefinition.find(definitions, recipe_id)
	if definition == null or definition.recipe.is_empty():
		return false
	return missing_components(recipe_id, definitions).is_empty()


## Every recipe in `definitions` whose components are all in the bag, sorted by id so the window
## and a test list them the same way.
func craftable(definitions: Dictionary) -> PackedStringArray:
	var ready: PackedStringArray = PackedStringArray()
	var ids: Array = definitions.keys()
	ids.sort()
	for raw_id: Variant in ids:
		var recipe_id: String = str(raw_id)
		if can_craft(recipe_id, definitions):
			ready.append(recipe_id)
	return ready


## Consumes `recipe_id`'s components and builds it, landing the finished item where the first
## consumed component sat - so the upgrade grows out of the hole the parts left. When it does not
## fit there it takes the first free spot, and when the bag is full it goes to the stash: the item
## is never lost, and the player is the one who decides what to rearrange.
## @return the new instance, or null when the recipe could not be paid for
func craft(recipe_id: String, definitions: Dictionary) -> PlacedItem:
	var definition: ItemDefinition = ItemDefinition.find(definitions, recipe_id)
	if definition == null:
		return null
	var plan: Array[PlacedItem] = _consumption_plan(definition)
	if plan.is_empty():
		return null
	var anchor: Vector2i = Vector2i(-1, -1)
	for consumed: PlacedItem in plan:
		if anchor.x < 0 and consumed.is_placed():
			anchor = consumed.origin
		_release_stones(consumed)
		_erase(consumed)
	var crafted: PlacedItem = null
	if anchor.x >= 0:
		crafted = place(definition, anchor, 0)
	if crafted == null:
		crafted = place_first_fit(definition)
	if crafted == null:
		crafted = stash_item(definition)
	return crafted


## The totals every placed item adds to the squad, keyed by the modifier vocabulary, for the
## window's summary strip. Flat amounts add up and multipliers compound, exactly as the pipeline
## resolves them, so the strip can never promise a number the battle does not use.
func totals(definitions: Dictionary) -> Dictionary:
	return totals_for_scope(definitions, ItemDefinition.SCOPE_ALLIES)


## The totals the placed items on one side of the exchange add up to. An item scoped to the
## enemies changes the numbers the enemy side resolves, so folding it into the squad's strip would
## read as a bonus the player never gets - which is why the window reads each side separately.
func totals_for_scope(definitions: Dictionary, scope: String) -> Dictionary:
	var summed: Dictionary = {}
	for instance: PlacedItem in placed:
		var definition: ItemDefinition = ItemDefinition.find(definitions, instance.item_id)
		if definition == null or definition.scope != scope:
			continue
		for raw_key: Variant in definition.modifiers:
			var key: String = str(raw_key)
			var amount: float = definition.modifier(key)
			if key.ends_with(ModifierKeys.KEY_MULTIPLIER):
				summed[key] = ModifierKeys.number(summed.get(key, 1.0), 1.0) * amount
			else:
				summed[key] = ModifierKeys.number(summed.get(key, 0.0)) + amount
	return summed
#endregion

#region Private Methods
func _make_instance(definition: ItemDefinition) -> PlacedItem:
	var instance: PlacedItem = PlacedItem.new(_next_instance_id, definition.item_id, definition.shape.cells)
	instance.resize_slots(definition.stone_slots)
	_next_instance_id += 1
	return instance


# The instances a recipe would consume, stash first so the grid keeps the shape the player gave
# it for as long as possible. Empty when the recipe cannot be paid for.
func _consumption_plan(definition: ItemDefinition) -> Array[PlacedItem]:
	var plan: Array[PlacedItem] = []
	if definition.recipe.is_empty():
		return plan
	var pool: Array[PlacedItem] = []
	pool.append_array(stash)
	pool.append_array(placed)
	for ingredient: String in definition.recipe:
		var found: PlacedItem = null
		for candidate: PlacedItem in pool:
			if candidate.item_id == ingredient and not plan.has(candidate):
				found = candidate
				break
		if found == null:
			return []
		plan.append(found)
	return plan


func _erase(instance: PlacedItem) -> void:
	placed.erase(instance)
	stash.erase(instance)


# A consumed component hands its stones back to the stash instead of eating them: the recipe names
# components, and a stone the player paid for is not one.
func _release_stones(host: PlacedItem) -> void:
	for index: int in host.slot_count():
		var stone: PlacedItem = host.socketed[index]
		if stone == null:
			continue
		host.socketed[index] = null
		stash.append(stone)
#endregion
