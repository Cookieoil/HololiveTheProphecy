class_name ItemModifier
extends CombatModifier
## One item sitting in the squad's bag, presented as a pipeline modifier.
##
## An item belongs to the run rather than to a unit, so it has no `owner` and sorts under
## `OWNERLESS_SLOT`. What it has instead is a *scope* - the side of the exchange it speaks to -
## and the shared key vocabulary in `Core/Hooks/ModifierKeys.gd`. An item that declares
## `"scope": "enemies"` and `"damage_dealt_multiplier": 0.85` means "every enemy deals 15% less
## damage", and no effect, status or turn-machine code ever learns its name.
##
## The data declares the numbers; this class only decides *whose* number they touch. A definition
## that declares no key changes nothing at all, because every stage it does not declare is
## skipped - so a half-written entry is inert rather than dangerous, and the data gate is what
## refuses it.
##
## Stones ride the item: `Core/Inventory/StoneEffect.gd` compiles the socket row into one effect,
## `Core/Inventory/StoneRunner.gd` runs it, and this class asks the compiler for the numbers to add.
## An item that was socketed behaves differently without a branch here per stone.

#region Public Variables
## The name the inventory window and the log show. English source; localization rewrites it.
var display_name: String = ""
#endregion

#region Private Variables
# The item's own entry, read on every evaluation so this class can never hold a copy of a number
# that has since changed in the data.
var _definition: ItemDefinition = null
# The instance it was built from, which owns the socket row and the progress a capped effect banked.
var _instance: PlacedItem = null
# The stone definitions in socket order, null for an empty slot.
var _stones: Array[ItemDefinition] = []
#endregion

#region Lifecycle Methods
func _init(
	p_definition: ItemDefinition = null,
	p_instance: PlacedItem = null,
	p_stones: Array[ItemDefinition] = []
) -> void:
	_definition = p_definition
	_instance = p_instance
	_stones = p_stones
	source_kind = CombatModifier.SourceKind.ITEM
	if _definition != null:
		source_id = _definition.item_id
		display_name = _definition.display_name
#endregion

#region Public Methods
## Items resolve last: the card, the status and the passive have already had their say, so an item
## scales the total the board actually produced rather than a number they have not touched yet.
func layer() -> int:
	return LAYER_ITEM


## Adds whatever flat keys the item resolves with for the end of the query its scope covers.
func modify_flat(query: ModifierQuery) -> void:
	_apply(query, ModifierKeys.KEY_FLAT)


## Scales by whatever ratio keys the item resolves with for the end of the query its scope covers.
func modify_multiplier(query: ModifierQuery) -> void:
	_apply(query, ModifierKeys.KEY_MULTIPLIER)


## True when `unit` is on the side this item speaks to. A query with nobody on one end (a number
## that belongs to no unit) does not match that end, so it is never touched by a side's item.
func applies_to(unit: Unit) -> bool:
	if _definition == null:
		return false
	return _definition.applies_to(unit)


## The reactive half: every beat the item's socket row listens to is handed to `StoneRunner`, which
## decides whether a trigger is about this event. The item never names a trigger itself, so a stone
## that lands on a new beat of the turn needs no change here.
func on_hook(event: HookEvent) -> void:
	if event == null or _definition == null:
		return
	var compiled: CompiledItemEffect = StoneEffect.compile(_definition, _stones)
	StoneRunner.run(event, compiled, _definition, _bank())
#endregion

#region Private Methods
# The numbers this item actually resolves with: the socket row's, not the definition's.
func _numbers() -> Dictionary:
	return StoneEffect.effective_modifiers(_definition, _stones, _bank())


# The instance's own book-keeping, or a throwaway one when the modifier was built without an
# instance (a fixture, or an item that never left the bench).
func _bank() -> Dictionary:
	if _instance == null:
		return {}
	return _instance.socket_gain


func _apply(query: ModifierQuery, stage: String) -> void:
	if _definition == null:
		return
	var numbers: Dictionary = _numbers()
	var prefixes: Dictionary = ModifierKeys.prefixes(query.kind)
	for raw_side: Variant in prefixes.keys():
		var side: String = str(raw_side)
		var bound: Unit = query.source if side == ModifierKeys.SIDE_SOURCE else query.target
		if not applies_to(bound):
			continue
		var key: String = ModifierKeys.stage_key(str(prefixes[raw_side]), stage)
		if not numbers.has(key):
			continue
		var amount: float = ModifierKeys.number(numbers[key])
		# A zero flat amount has nothing to add, but a zero multiplier is an immunity - skipping it
		# here would turn "takes no damage" into "takes full damage".
		if stage == ModifierKeys.KEY_FLAT and is_zero_approx(amount):
			continue
		if stage == ModifierKeys.KEY_MULTIPLIER:
			query.add_multiplier(source_id, amount)
		else:
			query.add_flat(source_id, roundi(amount))
#endregion
