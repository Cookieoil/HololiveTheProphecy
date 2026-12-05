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
#endregion