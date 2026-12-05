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
## The reactive half is the proc: on one single-target hit the item rolls its declared chance (plus
## whatever the stones socketed in it add) and lands its bonus damage and/or statuses. The roll is
## drawn from the run's own `item_proc` stream, so an item firing can never move the die an enemy
## rolls, and `ItemProcResolver` - not this class - says what the stones did to the proc.

#region Public Variables
## The name the inventory window and the log show. English source; localization rewrites it.
var display_name: String = ""
#endregion

#region Private Variables
# The item's own entry, read on every evaluation so this class can never hold a copy of a number
# that has since changed in the data.
var _definition: ItemDefinition = null
# The stones socketed in the item, one entry per slot and null for an empty one, read on every
# evaluation for the same reason.
var _stones: Array[PlacedItem] = []
# Item id -> ItemDefinition, for the stones the resolver folds in.
var _definitions: Dictionary = {}
#endregion

#region Lifecycle Methods
func _init(
	p_definition: ItemDefinition = null,
	p_stones: Array[PlacedItem] = [],
	p_definitions: Dictionary = {}
) -> void:
	_definition = p_definition
	_stones = p_stones
	_definitions = p_definitions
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


## Adds whatever flat keys the item declares for the end of the query its scope covers.
func modify_flat(query: ModifierQuery) -> void:
	_apply(query, ModifierKeys.KEY_FLAT)


## Scales by whatever ratio keys the item declares for the end of the query its scope covers.
func modify_multiplier(query: ModifierQuery) -> void:
	_apply(query, ModifierKeys.KEY_MULTIPLIER)


## True when `unit` is on the side this item speaks to. A query with nobody on one end (a number
## that belongs to no unit) does not match that end, so it is never touched by a side's item.
func applies_to(unit: Unit) -> bool:
	if _definition == null:
		return false
	return _definition.applies_to(unit)


## The proc this item resolves right now, with every socketed stone folded in.
func proc() -> ItemProcResolver.Plan:
	return ItemProcResolver.resolve(_definition, _stones, _definitions)


## The reactive half: one single-target hit an ally landed is the moment the item's proc may fire.
## Only an ally-scoped item procs - an item that speaks to the enemies changes their numbers and
## never rolls for the player.
func on_hook(event: HookEvent) -> void:
	if event == null or event.hook_id != HookEvent.ATTACK_HIT:
		return
	if _definition == null or _definition.scope != ItemDefinition.SCOPE_ALLIES:
		return
	if event.source == null or not event.source.is_ally or event.target == null:
		return
	if not event.single_target:
		return
	var plan: ItemProcResolver.Plan = proc()
	if plan.is_empty() or not _rolls(event.state, plan.chance_percent):
		return
	_land_damage(event, plan)
	_land_statuses(event, plan)
#endregion

#region Private Methods
func _rolls(state: GameState, chance_percent: int) -> bool:
	if state == null or chance_percent <= 0:
		return false
	var generator: RandomNumberGenerator = state.rng_for(RunRng.STREAM_ITEM_PROC)
	return generator.randi_range(1, ItemProcResolver.MAX_CHANCE_PERCENT) <= chance_percent


func _land_damage(event: HookEvent, plan: ItemProcResolver.Plan) -> void:
	if plan.bonus_damage <= 0 or event.target.is_dead:
		return
	var lost: int = event.target.take_damage(plan.bonus_damage)
	EventBus.damage_dealt.emit(event.source, event.target, plan.bonus_damage, lost)
	event.note(source_id, "%s: %s takes %d more damage (HP lost: %d)." % [
		display_name, event.target.data.display_name, plan.bonus_damage, lost,
	])
	if event.target.is_dead:
		EventBus.unit_died.emit(event.target)
		event.note(source_id, "%s is defeated!" % event.target.data.display_name)


# A debuff lands on the defender and a buff on the attacker, which is what a status's own
# `is_debuff` flag already says - so a Regen Stone heals the squad and a Gloom Stone rots the target.
func _land_statuses(event: HookEvent, plan: ItemProcResolver.Plan) -> void:
	for entry: Dictionary in plan.statuses:
		var status_id: String = str(entry.get("id", ""))
		var amount: int = ModifierKeys.count(entry.get("amount", 0))
		if status_id.is_empty() or amount <= 0:
			continue
		var receiver: Unit = event.target if ItemProcResolver.is_debuff(status_id) else event.source
		if receiver == null or receiver.is_dead:
			continue
		var total: int = receiver.apply_status(status_id, amount)
		event.note(source_id, "%s: %s gains %d %s (%d)." % [
			display_name, receiver.data.display_name, amount,
			ItemProcResolver.status_name(status_id), total,
		])
func _apply(query: ModifierQuery, stage: String) -> void:
	if _definition == null:
		return
	var prefixes: Dictionary = ModifierKeys.prefixes(query.kind)
	for raw_side: Variant in prefixes.keys():
		var side: String = str(raw_side)
		var bound: Unit = query.source if side == ModifierKeys.SIDE_SOURCE else query.target
		if not applies_to(bound):
			continue
		var key: String = ModifierKeys.stage_key(str(prefixes[raw_side]), stage)
		if not _definition.modifiers.has(key):
			continue
		var amount: float = _definition.modifier(key)
		# A zero flat amount has nothing to add, but a zero multiplier is an immunity - skipping it
		# here would turn "takes no damage" into "takes full damage".
		if stage == ModifierKeys.KEY_FLAT and is_zero_approx(amount):
			continue
		if stage == ModifierKeys.KEY_MULTIPLIER:
			query.add_multiplier(source_id, amount)
		else:
			query.add_flat(source_id, roundi(amount))
#endregion
