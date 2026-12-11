class_name InventoryLoadout
extends RefCounted
## Turns the items sitting in a run's bag into the modifiers the run carries.
##
## Only a *placed* item counts. An instance in the stash is owned but inert, which is the whole
## endgame: the bag is finite, so what the squad gets is decided by what the player fit in.
##
## Kept out of `GameState` so the state keeps one job (own the board) and this keeps one (read
## the grid, hand back modifiers): the state appends what this returns, and nothing else knows how
## a definition in `res://Data/json/items.json` became a pipeline modifier.

#region Constants
## The staged flag that switches the shared bag on for a run. Off installs nothing at all, so the
## rollback is one JSON edit rather than a rewrite.
const FLAG: String = "grid_inventory"
#endregion

#region Public Methods
## One modifier per placed item, in the order the items were placed. An id with no definition
## contributes nothing: the loader and the data gate report the typo, and a battle never breaks
## on one.
## @param inventory   the run's bag, read and never written
## @param definitions item id -> ItemDefinition
static func build(inventory: GridInventory, definitions: Dictionary) -> Array[CombatModifier]:
	var built: Array[CombatModifier] = []
	if inventory == null:
		return built
	for instance: PlacedItem in inventory.placed:
		var definition: ItemDefinition = ItemDefinition.find(definitions, instance.item_id)
		if definition == null:
			continue
		var stones: Array[ItemDefinition] = inventory.socketed_definitions(instance, definitions)
		if not definition.has_modifiers() and not _has_stone(stones):
			continue
		built.append(ItemModifier.new(definition, instance, stones))
	return built


## `modifiers` without the items it already carries, so a re-sync replaces the loadout instead of
## doubling every number the bag touches.
static func without_items(modifiers: Array[CombatModifier]) -> Array[CombatModifier]:
	var kept: Array[CombatModifier] = []
	for modifier: CombatModifier in modifiers:
		if modifier.source_kind == CombatModifier.SourceKind.ITEM:
			continue
		kept.append(modifier)
	return kept
#endregion

#region Private Methods
# True when any slot holds a stone definition. An item whose own numbers are empty but whose
# socket runs a mechanic still has to reach the pipeline.
static func _has_stone(stones: Array[ItemDefinition]) -> bool:
	for stone: ItemDefinition in stones:
		if stone != null:
			return true
	return false
#endregion
