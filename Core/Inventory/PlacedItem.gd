class_name PlacedItem
extends RefCounted
## One item instance the bag owns: which definition it is, where it sits in the grid and how it
## is turned.
##
## The cells travel with the instance (`base_cells`, the footprint at rotation 0), so a rotation,
## an overlap check and a hit test all work from the instance alone - no caller has to hand a
## definition back in, and an item can never be drawn from a shape that changed underneath it.

#region Public Variables
## Stable id inside one inventory, so a drag can name the instance it picked up.
var instance_id: int = 0
## The definition id this instance was built from.
var item_id: String = ""
## The top-left cell of the footprint, or (-1, -1) while the instance sits in the stash.
var origin: Vector2i = Vector2i(-1, -1)
## Quarter turns clockwise from the authored shape, 0-3.
var rotation: int = 0
## The footprint at rotation 0, normalised.
var base_cells: Array[Vector2i] = []
## The stones socketed into this item, one entry per slot and null for an empty one. A socketed
## stone is no longer in the grid, so it stops granting its own numbers and starts changing this
## item's instead.
var socketed: Array[PlacedItem] = []
#endregion

#region Lifecycle Methods
func _init(p_instance_id: int = 0, p_item_id: String = "", p_cells: Array[Vector2i] = []) -> void:
	instance_id = p_instance_id
	item_id = p_item_id
	base_cells = p_cells.duplicate()
#endregion

#region Public Methods
## True when this instance lives in the grid rather than the stash.
func is_placed() -> bool:
	return origin.x >= 0 and origin.y >= 0


## The footprint at the current rotation, seen from the instance's own origin.
func offsets() -> Array[Vector2i]:
	return rotated_cells(base_cells, rotation)


## The grid cells this instance covers. Empty while it sits in the stash.
func cells() -> Array[Vector2i]:
	var covered: Array[Vector2i] = []
	if not is_placed():
		return covered
	for offset: Vector2i in offsets():
		covered.append(origin + offset)
	return covered


## True when `cell` is one this instance covers.
func covers(cell: Vector2i) -> bool:
	return cells().has(cell)


## The stone in `slot`, or null when the slot is empty or does not exist.
func stone_in(slot: int) -> PlacedItem:
	if slot < 0 or slot >= socketed.size():
		return null
	return socketed[slot]


## How many slots this instance offers. Read from the definition once, at creation.
func slot_count() -> int:
	return socketed.size()


## Grows or shrinks the slot list to `count`, keeping what already sits in the slots that stay.
func resize_slots(count: int) -> void:
	while socketed.size() < count:
		socketed.append(null)
	while socketed.size() > count:
		socketed.pop_back()


## The footprint of a base shape turned `turns` quarter turns clockwise, normalised.
static func rotated_cells(base: Array[Vector2i], turns: int) -> Array[Vector2i]:
	return ItemShape.new(base).rotated(turns).cells
#endregion
