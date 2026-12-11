class_name StoneRunner
extends RefCounted
## Runs a compiled item effect when something happens on the board.
##
## The runner knows only the trigger vocabulary `StoneEffect` compiles into: it asks whether an
## entry's trigger is the beat this `HookEvent` is, rolls the entry's chance, and applies its
## payloads. It never names a stone, so a stone that authors a new trigger and payload works the
## moment its data lands.
##
## The reactive half of the pipeline, and therefore allowed to mutate the board the way
## `CombatModifier.on_hook` is. `bank` is the owning `PlacedItem.socket_gain`, which is where a
## capped proc keeps the progress it has already made across the loadout rebuilds a bag change
## causes.

#region Constants
## Which beat of the turn each trigger listens to. The two damage triggers also check who was hit,
## so they are resolved before this table is consulted.
const TRIGGER_HOOKS: Dictionary = {
	StoneEffect.TRIGGER_TURN_START: HookEvent.TURN_START,
	StoneEffect.TRIGGER_CARD_PLAYED: HookEvent.CARD_PLAYED,
	StoneEffect.TRIGGER_CARD_MERGED: HookEvent.CARD_MERGED,
	StoneEffect.TRIGGER_ULTIMATE_CAST: HookEvent.ULTIMATE_CAST,
	StoneEffect.TRIGGER_UNIT_DIED: HookEvent.UNIT_DIED,
	StoneEffect.TRIGGER_WAVE_START: HookEvent.WAVE_START,
	StoneEffect.TRIGGER_PLAYER_PHASE_END: HookEvent.PLAYER_PHASE_END,
}
#endregion

#region Public Methods
## Runs every entry of `compiled` that this event is about. A firing that changed anything writes
## one line, so the log names the item rather than each payload it happened to have.
static func run(
	event: HookEvent, compiled: CompiledItemEffect, host: ItemDefinition, bank: Dictionary
) -> void:
	if event == null or event.state == null or compiled == null or host == null:
		return
	for entry: Dictionary in compiled.effects:
		if not matches(event, entry):
			continue
		_fire(event, entry, host, bank)


## True when `entry` is about this event: its trigger names this beat, and for a damage trigger the
## hit happened to the squad. Both damage triggers read "an ally" in the generated line, so that is
## what gates them - the item's `scope` says which side its *numbers* touch, which is a different
## question from whose turn it reacts to (an enemy-scope item can still watch the squad get hit).
static func matches(event: HookEvent, entry: Dictionary) -> bool:
	var trigger: String = str(entry.get(StoneEffect.KEY_TRIGGER, StoneEffect.TRIGGER_TURN_START))
	if trigger == StoneEffect.TRIGGER_ON_DAMAGE_TAKEN:
		return event.hook_id == HookEvent.ATTACK_HIT and _is_ally(event.target)
	if trigger == StoneEffect.TRIGGER_ON_DAMAGE_DEALT:
		return event.hook_id == HookEvent.ATTACK_HIT and _is_ally(event.source)
	var raw: Variant = TRIGGER_HOOKS.get(trigger, null)
	if not (raw is StringName):
		return false
	var expected: StringName = raw
	return event.hook_id == expected


## Every living unit on one side of the board, as the payloads and the wording both count them.
static func units_on(state: GameState, side: String) -> Array[Unit]:
	var living: Array[Unit] = []
	if state == null:
		return living
	var pool: Array[Unit] = state.enemies
	if side == ItemDefinition.SCOPE_ALLIES:
		pool = state.allies
	for unit: Unit in pool:
		if not unit.is_dead:
			living.append(unit)
	return living

#region Private Methods
static func _is_ally(unit: Unit) -> bool:
	return unit != null and unit.is_ally


static func _fire(event: HookEvent, entry: Dictionary, host: ItemDefinition, bank: Dictionary) -> void:
	if not _roll(event, ModifierKeys.count(entry.get(StoneEffect.KEY_CHANCE, 0))):
		return
	var changed: bool = _apply_payloads(event, entry, host, bank)
	var twice: int = ModifierKeys.count(entry.get(StoneEffect.KEY_ECHO_CHANCE, 0))
	if _roll(event, twice):
		changed = _apply_payloads(event, entry, host, bank) or changed
	if changed:
		event.note(str(entry.get(StoneEffect.KEY_ID, "")), StoneText.effect_line(entry))


static func _roll(event: HookEvent, chance: int) -> bool:
	if chance <= 0 or event.state == null:
		return false
	return DiceRoller.roll(
		StoneEffect.MAX_CHANCE_PERCENT, event.state.rng_for(RunRng.STREAM_ITEM_PROC)
	) <= chance


static func _apply_payloads(
	event: HookEvent, entry: Dictionary, host: ItemDefinition, bank: Dictionary
) -> bool:
	var changed: bool = false
	for raw: Variant in CompiledItemEffect.payloads_of(entry):
		if not (raw is Dictionary):
			continue
		var payload: Dictionary = raw
		changed = _apply(event, entry, payload, bank) or changed
	return changed


static func _apply(
	event: HookEvent, entry: Dictionary, payload: Dictionary, bank: Dictionary
) -> bool:
	var amount: int = ModifierKeys.count(payload.get(StoneEffect.KEY_AMOUNT, 0))
	if amount <= 0:
		return false
	var side: String = str(payload.get(StoneEffect.KEY_SIDE, ItemDefinition.SCOPE_ALLIES))
	match str(payload.get(StoneEffect.KEY_ACTION, "")):
		StoneEffect.ACTION_HEAL:
			return _heal(event, side, amount)
		StoneEffect.ACTION_SHIELD:
			return _shield(event, side, amount)
		StoneEffect.ACTION_STATUS:
			return _status(event, side, payload)
		StoneEffect.ACTION_MOXIE:
			return _moxie(event, side, amount)
		_:
			return _grow(event, entry, payload, bank)


static func _heal(event: HookEvent, side: String, amount: int) -> bool:
	var healed: int = 0
	for unit: Unit in units_on(event.state, side):
		healed += unit.heal(amount)
	return healed > 0


static func _shield(event: HookEvent, side: String, amount: int) -> bool:
	var granted: int = 0
	for unit: Unit in units_on(event.state, side):
		granted += unit.gain_shield(amount)
	return granted > 0


static func _moxie(event: HookEvent, side: String, amount: int) -> bool:
	var gained: int = 0
	for unit: Unit in units_on(event.state, side):
		gained += unit.gain_moxie(amount)
	return gained > 0


static func _status(event: HookEvent, side: String, payload: Dictionary) -> bool:
	var status_id: String = str(payload.get(StoneEffect.KEY_STATUS, "")).strip_edges()
	var amount: int = ModifierKeys.count(payload.get(StoneEffect.KEY_AMOUNT, 0))
	if status_id.is_empty() or amount <= 0:
		return false
	var applied: bool = false
	for unit: Unit in units_on(event.state, side):
		if unit.apply_status(status_id, amount) > 0:
			applied = true
	return applied


# The permanent half: bank this firing's share of the cap and grow the item by it. A stat grows once
# for the whole item, because the item is what the number belongs to; max HP grows on the unit the
# trigger is about.
static func _grow(
	event: HookEvent, entry: Dictionary, payload: Dictionary, bank: Dictionary
) -> bool:
	var gained: int = _bank(entry, payload, bank)
	if gained <= 0:
		return false
	var stat: String = str(payload.get(StoneEffect.KEY_STAT, ""))
	var direction: float = ModifierKeys.number(payload.get(StoneEffect.KEY_SIGN, 1.0), 1.0)
	var amount: int = roundi(float(gained) * direction)
	if stat != StoneEffect.STAT_MAX_HP:
		var key: String = StoneEffect.BANK_STAT + stat
		bank[key] = ModifierKeys.count(bank.get(key, 0)) + amount
		return true
	for unit: Unit in _targets(event, entry, payload):
		unit.raise_max_hp(unit.max_hp + amount)
		unit.heal(maxi(0, amount))
	return true


# How much of the effect's cap this firing may still take, banking what it took. Keyed by the
# compiled entry's id, so two stones on one item each keep their own progress.
static func _bank(entry: Dictionary, payload: Dictionary, bank: Dictionary) -> int:
	var spent_key: String = StoneEffect.BANK_SPENT + str(entry.get(StoneEffect.KEY_ID, ""))
	var already: int = ModifierKeys.count(bank.get(spent_key, 0))
	var cap: int = ModifierKeys.count(payload.get(StoneEffect.KEY_CAP, 0))
	var room: int = maxi(0, cap - already)
	var gained: int = mini(ModifierKeys.count(payload.get(StoneEffect.KEY_AMOUNT, 0)), room)
	if gained <= 0:
		return 0
	bank[spent_key] = already + gained
	return gained


# Who a permanent growth lands on: the unit the trigger is about, so a hit grows the ally that took
# it and a strike grows the ally that dealt it.
static func _targets(event: HookEvent, entry: Dictionary, payload: Dictionary) -> Array[Unit]:
	var trigger: String = str(entry.get(StoneEffect.KEY_TRIGGER, StoneEffect.TRIGGER_TURN_START))
	if trigger == StoneEffect.TRIGGER_ON_DAMAGE_TAKEN and event.target != null:
		var struck: Array[Unit] = [event.target]
		return struck
	if trigger == StoneEffect.TRIGGER_ON_DAMAGE_DEALT and event.source != null:
		var striker: Array[Unit] = [event.source]
		return striker
	return units_on(event.state, str(payload.get(StoneEffect.KEY_SIDE, ItemDefinition.SCOPE_ALLIES)))
#endregion

#endregion
