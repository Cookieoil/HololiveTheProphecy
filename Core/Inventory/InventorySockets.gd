class_name InventorySockets
extends RefCounted
## The two calls the bag window needs to move a stone between the tray and an item's slot.
##
## Kept out of `GameState` because that class is at its size ceiling, and because a socket move is
## the bag's business: the run only has to be told that the loadout changed, which is one line.

#region Public Methods
## Puts the stone `stone_id` into `host_id`'s slot and re-syncs the loadout, so the socketed item
## resolves differently on the very next number. `slot` is -1 to fill the first empty one, or the
## index the player picked - slot 0 overrides the item's own effect and the rest add to it.
##
## False when the stone is not a stone, the host offers no such slot, or either instance is missing.
static func socket(state: GameState, host_id: int, stone_id: int, slot: int = -1) -> bool:
	if state == null or state.inventory == null:
		return false
	var stone: PlacedItem = state.inventory.find(stone_id)
	if stone == null:
		return false
	var definition: ItemDefinition = state.item_definition(stone.item_id)
	if definition == null or not definition.is_stone():
		return false
	if not state.inventory.socket_stone(host_id, stone_id, slot):
		return false
	state.sync_inventory_modifiers()
	return true


## Takes the stone out of `slot` and parks it in the stash, where it grants its own numbers again.
## Null when the slot was already empty.
static func unsocket(state: GameState, host_id: int, slot: int) -> PlacedItem:
	if state == null or state.inventory == null:
		return null
	var stone: PlacedItem = state.inventory.unsocket_stone(host_id, slot)
	if stone != null:
		state.sync_inventory_modifiers()
	return stone


## True when `instance_id` is a stone the bag owns - placed, stashed or already socketed.
static func is_stone(state: GameState, instance_id: int) -> bool:
	var definition: ItemDefinition = _definition_of(state, instance_id)
	return definition != null and definition.is_stone()


## True when `instance_id` offers at least one socket, so the item panel that describes it has a
## socket row worth keeping on screen while a stone is in hand.
static func is_socket_target(state: GameState, instance_id: int) -> bool:
	var definition: ItemDefinition = _definition_of(state, instance_id)
	return definition != null and definition.has_stone_slots()


## True when `host_id` can take the stone `held_id` right now: a stone in hand, a host that offers
## sockets and one of them still free. The window reads it for the drag preview, so a stone over a
## host it can fill is drawn as a landing rather than as a refusal.
static func can_fill_slot(state: GameState, held_id: int, host_id: int) -> bool:
	if not is_stone(state, held_id):
		return false
	var host: PlacedItem = state.inventory.find(host_id)
	if host == null or host.socket_count() <= 0:
		return false
	return host.first_open_slot() >= 0


## The stone a drop into `slot` would evict from `host_id`, or null when that slot is empty. A named
## slot replaces whatever sits in it, and the evicted stone lands in the tray: the window reads this
## before socketing so it can say which pile the stone it dislodged went to.
static func displaced_by_socket(state: GameState, host_id: int, slot: int) -> PlacedItem:
	if state == null or state.inventory == null or slot < 0:
		return null
	var host: PlacedItem = state.inventory.find(host_id)
	if host == null or not host.has_stone_in(slot):
		return null
	return state.inventory.find(host.slot_at(slot))


## The instance the item panel should describe while a stone is in hand: `preferred_id` when the bag
## still owns it and it takes a stone, otherwise the first slotted item the bag owns - placed items
## first, then the tray. 0 when nothing in the bag can take one.
static func focus_of(state: GameState, preferred_id: int) -> int:
	if state == null or state.inventory == null:
		return 0
	if is_socket_target(state, preferred_id):
		return preferred_id
	for instance: PlacedItem in state.inventory.all_instances():
		if is_socket_target(state, instance.instance_id):
			return instance.instance_id
	return 0


## The instance to describe when a stone is lifted: the item the panel is already on when it takes a
## stone, otherwise `last_id` (the last one the player looked at) or failing that the first the bag
## owns. 0 when the bag has nothing to socket into.
static func hold_focus(state: GameState, inspected_id: int, last_id: int) -> int:
	if is_socket_target(state, inspected_id):
		return inspected_id
	return focus_of(state, last_id)


## True when a hover on `entered_id` must leave the panel where it is: a stone is in hand and the
## panel is already describing an item that takes one. That is what keeps the socket row on screen
## while the pointer travels from the stone's chip to the socket it is meant for.
static func keeps_focus(state: GameState, held_id: int, inspected_id: int, entered_id: int) -> bool:
	if not is_stone(state, held_id) or not is_socket_target(state, inspected_id):
		return false
	return not is_socket_target(state, entered_id)
#endregion

#region Private Methods
static func _definition_of(state: GameState, instance_id: int) -> ItemDefinition:
	if state == null or state.inventory == null or instance_id <= 0:
		return null
	var instance: PlacedItem = state.inventory.find(instance_id)
	if instance == null:
		return null
	return state.item_definition(instance.item_id)
#endregion