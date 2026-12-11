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
## The top-left cell of the footprint, or (-1, -1) while the instance sits in the stash or in a
## socket - neither takes a cell.
var origin: Vector2i = Vector2i(-1, -1)
## Quarter turns clockwise from the authored shape, 0-3.
var rotation: int = 0
## The footprint at rotation 0, normalised.
var base_cells: Array[Vector2i] = []
## The stone instance ids sitting in this item's sockets, one entry per slot and 0 for an empty
## one. Slot 0 is the primary slot: the stone there twists the item's own mechanic, and every later
## slot compounds on it instead of replacing it. Empty for anything that offers no slot.
var sockets: Array[int] = []
## What the socket row has banked so far, as flat `String -> int` entries: `spent:<entry id>` for
## the share of a cap already taken, and `stat:<modifier key>` for the permanent numbers a proc has
## grown. Kept on the instance so a rebuild of the loadout - which happens on every bag change -
## cannot lose the progress, and flat so a run checkpoint needs no schema of its own.
var socket_gain: Dictionary = {}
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


## The footprint of a base shape turned `turns` quarter turns clockwise, normalised.
static func rotated_cells(base: Array[Vector2i], turns: int) -> Array[Vector2i]:
	return ItemShape.new(base).rotated(turns).cells


## How many stones this instance can hold.
func socket_count() -> int:
	return sockets.size()


## The stone instance id in `slot`, or 0 when the slot is empty or does not exist.
func slot_at(slot: int) -> int:
	if slot < 0 or slot >= sockets.size():
		return 0
	return sockets[slot]


## True when a stone sits in `slot`.
func has_stone_in(slot: int) -> bool:
	return slot_at(slot) > 0


## The first slot with no stone in it, or -1 when every slot is full.
func first_open_slot() -> int:
	for slot: int in sockets.size():
		if sockets[slot] <= 0:
			return slot
	return -1


## True when this instance still has somewhere to put a stone.
func has_open_socket() -> bool:
	return first_open_slot() >= 0


## Grows or shrinks the slot row to `count`, keeping what already sits in the slots that stay.
func resize_slots(count: int) -> void:
	while sockets.size() < count:
		sockets.append(0)
	while sockets.size() > count:
		sockets.pop_back()
#endregion
