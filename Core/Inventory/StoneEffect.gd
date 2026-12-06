class_name StoneEffect
extends RefCounted
## The vocabulary a completed item and a stone share, and the compiler that folds the two into one
## `CompiledItemEffect`.
##
## Two authored blocks live in this vocabulary. A completed item authors an `item_effect` - its own
## mechanic: a trigger, a chance and a payoff - and a stone authors `stone_effect.primary` and
## `stone_effect.secondary`, the operators it applies to whatever mechanic its host already has.
##
## That ordering is the whole design. A stone never invents a mechanic and never names an item: it
## reads the mechanic the item already shipped with and rewrites it, so a socket always answers the
## question "what does *this* item do now".
##
## The two roles differ in kind, not only in degree, and `PRIMARY_OPS` / `SECONDARY_OPS` are that
## difference:
## - the **primary** block *writes what the mechanic pays* - it amplifies it (`empower`), widens it
##   (`echo`) or replaces its payoff (`twist`) - and it never names a trigger, because the beat a
##   mechanic fires on is the item's: a stone changes the answer, not the question;
## - every **support** block only ever *adds* to what is there (`empower`, `ride`, `echo`), so it can
##   never take the mechanic away - which is what lets a support slot be filled while the primary
##   slot stands empty and still read as "the item, plus more". A support `empower` therefore grows
##   the item's always-on numbers and leaves its payoff alone; growing the payoff is the primary
##   slot's job.
##
## Pure: `StoneRunner` executes a compiled effect, `StoneText` writes its sentence, and neither
## reaches the UI.

#region Constants
## Grow what the host already does without changing its shape: in the primary slot it turns the item's
## always-on numbers *and* the numbers and caps of its mechanic, while a support block turns only the
## always-on numbers. The item stays itself, only bigger.
const OP_EMPOWER: String = "empower"
## Add a payload of its own to the host's own trigger, so the item keeps doing what it did and
## starts doing one more thing at the same moment. Support only: a rider adds, it never rewrites.
const OP_RIDE: String = "ride"
## Widen the host's mechanic: a chance to fire twice, and a higher ceiling on anything it grows to.
const OP_ECHO: String = "echo"
## Replace what the host's mechanic pays out, on the beat the item already owns: the block names the
## new payoff, and the trigger, chance and echo the item shipped with are kept - so a regen stone in a
## warblade still reads "after you play a card". Primary only, because taking the payoff away is the
## one thing a support slot must never do.
const OP_TWIST: String = "twist"
const OPS: PackedStringArray = [OP_EMPOWER, OP_TWIST, OP_RIDE, OP_ECHO]
## What a stone in the primary slot may author: the operators that write the payoff. `ride` is absent
## on purpose - "pay one more thing on the beat the item already has" is an addition, and an addition
## that claimed the primary slot would leave a player with a twist that twists nothing.
const PRIMARY_OPS: PackedStringArray = [OP_EMPOWER, OP_TWIST, OP_ECHO]
## What a stone in a support slot may author: the operators that only ever add.
const SECONDARY_OPS: PackedStringArray = [OP_EMPOWER, OP_RIDE, OP_ECHO]
## When a trigger entry may fire. Every one of these is a `HookEvent` the game already announces,
## so a completed item can sit on any beat of the turn without a line of new combat code.
const TRIGGER_TURN_START: String = "turn_start"
const TRIGGER_ON_DAMAGE_TAKEN: String = "on_damage_taken"
const TRIGGER_ON_DAMAGE_DEALT: String = "on_damage_dealt"
const TRIGGER_CARD_PLAYED: String = "card_played"
const TRIGGER_CARD_MERGED: String = "card_merged"
const TRIGGER_ULTIMATE_CAST: String = "ultimate_cast"
const TRIGGER_UNIT_DIED: String = "unit_died"
const TRIGGER_WAVE_START: String = "wave_start"
const TRIGGER_PLAYER_PHASE_END: String = "player_phase_end"
const TRIGGERS: PackedStringArray = [
	TRIGGER_TURN_START, TRIGGER_ON_DAMAGE_TAKEN, TRIGGER_ON_DAMAGE_DEALT, TRIGGER_CARD_PLAYED,
	TRIGGER_CARD_MERGED, TRIGGER_ULTIMATE_CAST, TRIGGER_UNIT_DIED, TRIGGER_WAVE_START,
	TRIGGER_PLAYER_PHASE_END,
]
## What one trigger entry may do when it fires.
const ACTION_HEAL: String = "heal"
const ACTION_SHIELD: String = "shield"
const ACTION_STATUS: String = "status"
const ACTION_MOXIE: String = "moxie"
const ACTION_PERMANENT_STAT: String = "permanent_stat"
const ACTION_PERMANENT_MAX_HP: String = "permanent_max_hp"
const ACTIONS: PackedStringArray = [
	ACTION_HEAL, ACTION_SHIELD, ACTION_STATUS, ACTION_MOXIE, ACTION_PERMANENT_STAT,
	ACTION_PERMANENT_MAX_HP,
]
## The two stats a block can name that are not ordinary modifier keys. `primary` means "whatever
## this item is about", which is how one growth block grows Damage on one item and Shield on the
## next.
const STAT_PRIMARY: String = "primary"
const STAT_MAX_HP: String = "max_hp"
## Slot 0 holds the operator that twists; every later slot compounds.
const SLOT_PRIMARY: int = 0
## The die a percent chance is rolled on, so a percent chance is a percent.
const MAX_CHANCE_PERCENT: int = 100
## The prefix a banked permanent number is stored under inside `PlacedItem.socket_gain`, and the
## prefix its cap accounting uses. Both are flat `String -> int` entries, so a run checkpoint
## carries the progress without a schema of its own.
const BANK_STAT: String = "stat:"
const BANK_SPENT: String = "spent:"
#endregion


#region Authoring Keys
## The keys an authored block is written with. `item_effect` and a stone operator draw from the same
## set, because they describe the same kind of thing: what fires, how often and what it pays.
const KEY_OP: String = "op"
const KEY_SCALE: String = "scale"
const KEY_PERCENT: String = "percent"
const KEY_TRIGGER: String = "trigger"
const KEY_CHANCE: String = "chance_percent"
const KEY_STEP: String = "step"
const KEY_CAP: String = "cap"
const KEY_STAT: String = "stat"
const KEY_STATUS: String = "status_id"
const KEY_SIDE: String = "side"
const KEY_ACTION: String = "action"
const KEY_AMOUNT: String = "amount"
const KEY_TWICE_PERCENT: String = "twice_percent"
const KEY_CAP_PERCENT: String = "cap_percent"
## The keys a *compiled* entry carries, which `StoneRunner` and `StoneText` read.
const KEY_PAYLOADS: String = "payloads"
const KEY_ID: String = "id"
const KEY_ECHO_CHANCE: String = "echo_chance"
const KEY_SIGN: String = "sign"
#endregion

#region Public Methods
## True when `op` is an operator this build knows. An unknown operator is inert, so a hand edit that
## mistypes one leaves a socket that does nothing rather than an exception mid-hit.
static func is_op(op: String) -> bool:
	return OPS.has(op)


## The operators one role may author. The data gate reads this, so a block that names the other
## role's verb is refused before it can compile into a socket that does nothing.
static func ops_for(primary: bool) -> PackedStringArray:
	return PRIMARY_OPS if primary else SECONDARY_OPS


## True when `trigger` is a beat this build announces.
static func is_trigger(trigger: String) -> bool:
	return TRIGGERS.has(trigger)


## True when `action` is something a payload can do.
static func is_action(action: String) -> bool:
	return ACTIONS.has(action)


## True when `stat` is something a growth payload may grow: a modifier key, or one of the two names
## that are not keys (`primary`, `max_hp`).
static func is_stat(stat: String) -> bool:
	return stat == STAT_PRIMARY or stat == STAT_MAX_HP or ItemDefinition.is_modifier_key(stat)


## The authored operator block for one role, or an empty dictionary when the stone declares none.
static func block_of(stone: ItemDefinition, primary: bool) -> Dictionary:
	if stone == null:
		return {}
	var role: String = ItemDefinition.KEY_STONE_PRIMARY if primary else ItemDefinition.KEY_STONE_SECONDARY
	var raw: Variant = stone.stone_effect.get(role, null)
	if raw is Dictionary:
		var block: Dictionary = raw
		return block
	return {}


## The operator a stone authors for one role, or an empty string when it declares none.
static func op_of(stone: ItemDefinition, primary: bool) -> String:
	return str(block_of(stone, primary).get(KEY_OP, "")).strip_edges().to_lower()


## The trigger an authored block names, defaulting to the start of the round so a block that omits
## it still lands somewhere a player can see.
static func trigger_of(block: Dictionary) -> String:
	var declared: String = str(block.get(KEY_TRIGGER, TRIGGER_TURN_START)).strip_edges().to_lower()
	return declared if is_trigger(declared) else TRIGGER_TURN_START


## The stone in one slot, or null when the slot is empty or does not exist.
static func stone_at(stones: Array[ItemDefinition], slot: int) -> ItemDefinition:
	if slot < 0 or slot >= stones.size():
		return null
	return stones[slot]
#endregion

#region Compiler
## Folds a completed item and its socket row into one effect. The item's own mechanic goes in first;
## the primary slot then rewrites it, and every support slot adds to whatever is left.
static func compile(host: ItemDefinition, stones: Array[ItemDefinition]) -> CompiledItemEffect:
	var compiled: CompiledItemEffect = CompiledItemEffect.new()
	if host == null:
		return compiled
	for raw_key: Variant in host.modifiers:
		compiled.add_modifier(str(raw_key), ModifierKeys.number(host.modifiers[raw_key]))
	var mechanic: Dictionary = item_effect_of(host)
	if not mechanic.is_empty():
		compiled.effects.append(mechanic)
	for slot: int in stones.size():
		var stone: ItemDefinition = stones[slot]
		if stone != null:
			_apply(compiled, host, stone, slot)
	return compiled


## The compiled entry a completed item's own `item_effect` describes, or an empty dictionary for an
## item that has no mechanic of its own - which is every fragment.
static func item_effect_of(host: ItemDefinition) -> Dictionary:
	if host == null or not host.has_item_effect():
		return {}
	return entry_from(host, host.item_effect, "%s@item" % host.item_id)


## One authored block turned into a compiled trigger entry. Shared by the item's own mechanic and by
## every operator that opens an entry of its own, so a block means the same thing wherever it is
## written.
static func entry_from(host: ItemDefinition, block: Dictionary, entry_id: String) -> Dictionary:
	return {
		KEY_ID: entry_id,
		KEY_TRIGGER: trigger_of(block),
		KEY_CHANCE: clampi(
			ModifierKeys.count(block.get(KEY_CHANCE, MAX_CHANCE_PERCENT)), 1, MAX_CHANCE_PERCENT
		),
		KEY_ECHO_CHANCE: 0,
		KEY_PAYLOADS: [payload_from(host, block)],
	}


## The numbers an item actually resolves with once its sockets are read: its own as the row grew
## them, plus every permanent number a capped proc has banked so far. `bank` is the owning
## `PlacedItem.socket_gain`, so one instance's progress never leaks into another's.
static func effective_modifiers(
	host: ItemDefinition, stones: Array[ItemDefinition], bank: Dictionary = {}
) -> Dictionary:
	var numbers: Dictionary = compile(host, stones).passive
	for raw_key: Variant in bank:
		var key: String = str(raw_key)
		if not key.begins_with(BANK_STAT):
			continue
		var stat: String = key.substr(BANK_STAT.length())
		numbers[stat] = ModifierKeys.number(numbers.get(stat, 0.0)) + ModifierKeys.number(bank[key])
	return numbers


## Every permanent number a socket row has banked, as a plain modifier map. Used by the panel so the
## stats it lists match the ones the battle resolves with.
static func banked_modifiers(bank: Dictionary) -> Dictionary:
	var numbers: Dictionary = {}
	for raw_key: Variant in bank:
		var key: String = str(raw_key)
		if key.begins_with(BANK_STAT):
			numbers[key.substr(BANK_STAT.length())] = ModifierKeys.number(bank[key])
	return numbers
#endregion

#region Payload Builders
## The payload an authored block names. A payload is either an action with an amount, or a permanent
## growth that names the number it grows and the ceiling it stops at.
static func payload_from(host: ItemDefinition, block: Dictionary) -> Dictionary:
	var action: String = str(block.get(KEY_ACTION, ACTION_HEAL)).strip_edges().to_lower()
	if action == ACTION_PERMANENT_STAT or action == ACTION_PERMANENT_MAX_HP:
		return _growth(host, block, action)
	var payload: Dictionary = {
		KEY_ACTION: action,
		KEY_AMOUNT: maxi(1, ModifierKeys.count(block.get(KEY_AMOUNT, 0))),
		KEY_SIDE: side_of(block, action),
	}
	if action == ACTION_STATUS:
		payload[KEY_STATUS] = str(block.get(KEY_STATUS, "")).strip_edges()
	return payload


## The stat a growth block grows, resolved against the host. An item that declares no numbers has
## nothing to be about, so the answer falls back to the first key of the shared vocabulary.
static func subject_of(host: ItemDefinition, named: String) -> String:
	if named == STAT_MAX_HP:
		return STAT_MAX_HP
	if named != STAT_PRIMARY and ItemDefinition.is_modifier_key(named):
		return named
	var primary: String = host.primary_stat() if host != null else ""
	return primary if not primary.is_empty() else ItemDefinition.modifier_keys()[0]


## Which side a payload lands on: what the block says, else the side the payload's own nature
## implies - a status is a thing you do to the enemy, a heal is a thing you do for the squad.
static func side_of(block: Dictionary, action: String) -> String:
	var declared: String = str(block.get(KEY_SIDE, "")).strip_edges().to_lower()
	if declared == ItemDefinition.SCOPE_ALLIES or declared == ItemDefinition.SCOPE_ENEMIES:
		return declared
	return ItemDefinition.SCOPE_ENEMIES if action == ACTION_STATUS else ItemDefinition.SCOPE_ALLIES


## True when two payloads pay the same thing to the same side, which is what makes them add up
## rather than stack up as two clauses.
static func same_payload(first: Dictionary, second: Dictionary) -> bool:
	if str(first.get(KEY_ACTION, "")) != str(second.get(KEY_ACTION, "")):
		return false
	if str(first.get(KEY_SIDE, "")) != str(second.get(KEY_SIDE, "")):
		return false
	return str(first.get(KEY_STATUS, "")) == str(second.get(KEY_STATUS, ""))
#endregion

#region Private Methods
static func _apply(
	compiled: CompiledItemEffect, host: ItemDefinition, stone: ItemDefinition, slot: int
) -> void:
	var primary: bool = slot == SLOT_PRIMARY
	var block: Dictionary = block_of(stone, primary)
	var op: String = op_of(stone, primary)
	if not ops_for(primary).has(op):
		return
	match op:
		OP_EMPOWER:
			_empower(compiled, block, primary)
		OP_TWIST:
			_twist(compiled, host, stone, slot, block)
		OP_RIDE:
			_ride(compiled, host, stone, slot, block)
		OP_ECHO:
			_echo(compiled, block)


# A growth payload keeps the direction of the number it grows, so an item that reduces something
# keeps reducing it instead of growing toward the other side.
static func _growth(host: ItemDefinition, block: Dictionary, action: String) -> Dictionary:
	var named: String = str(block.get(KEY_STAT, STAT_PRIMARY)).strip_edges()
	var key: String = subject_of(host, named) if action == ACTION_PERMANENT_STAT else STAT_MAX_HP
	var direction: float = -1.0 if host != null and host.modifier(key) < 0.0 else 1.0
	return {
		KEY_ACTION: ACTION_PERMANENT_STAT if key != STAT_MAX_HP else ACTION_PERMANENT_MAX_HP,
		KEY_STAT: key,
		KEY_AMOUNT: maxi(1, ModifierKeys.count(block.get(KEY_STEP, 1))),
		KEY_CAP: maxi(1, ModifierKeys.count(block.get(KEY_CAP, 1))),
		KEY_SIGN: direction,
	}
#endregion

#region Operators
# The two roles write the same verb at different depths, and that depth is what makes them different
# slots rather than one slot twice: the primary block states a multiplier and grows the item *and*
# what its mechanic pays, while a support block states a percentage and grows only the always-on
# numbers. Two multipliers alone would not have separated them - `ceil` rounds 1.5x and 1.25x of one
# or two to the same integer, so a stone sized that way reads identically from either slot.
static func _empower(compiled: CompiledItemEffect, block: Dictionary, primary: bool) -> void:
	var factor: float = ModifierKeys.number(block.get(KEY_SCALE, 1.5), 1.5) if primary \
		else 1.0 + float(ModifierKeys.count(block.get(KEY_PERCENT, 0))) / 100.0
	if factor <= 1.0:
		return
	compiled.scale_modifiers(factor)
	if not primary:
		return
	for effect: Dictionary in compiled.effects:
		_scale_effect(effect, factor)


# The primary slot swaps what the mechanic pays and keeps the beat it pays on: the item's own entry
# keeps its trigger, chance and echo, and only its payloads are replaced - so a regen stone in a
# warblade still reads "after you play a card", which is the mechanic the player bought.
static func _twist(
	compiled: CompiledItemEffect, host: ItemDefinition, stone: ItemDefinition, slot: int,
	block: Dictionary
) -> void:
	if compiled.effects.is_empty():
		compiled.effects.append(entry_from(host, block, "%s@%d" % [stone.item_id, slot]))
	else:
		var payload: Dictionary = payload_from(host, block)
		for effect: Dictionary in compiled.effects:
			effect[KEY_PAYLOADS] = [payload.duplicate(true)]
	var factor: float = ModifierKeys.number(block.get(KEY_SCALE, 1.0), 1.0)
	if factor > 1.0:
		compiled.scale_modifiers(factor)


static func _ride(
	compiled: CompiledItemEffect, host: ItemDefinition, stone: ItemDefinition, slot: int,
	block: Dictionary
) -> void:
	var payload: Dictionary = payload_from(host, block)
	if compiled.effects.is_empty():
		compiled.effects.append({
			KEY_ID: "%s@%d" % [stone.item_id, slot],
			KEY_TRIGGER: TRIGGER_TURN_START,
			KEY_CHANCE: MAX_CHANCE_PERCENT,
			KEY_ECHO_CHANCE: 0,
			KEY_PAYLOADS: [payload],
		})
		return
	_attach(CompiledItemEffect.payloads_of(compiled.effects[0]), payload)


# Two riders that pay the same thing to the same side are one rider with their amounts added, so
# two Gloom stones read as "apply 3 Gloom" instead of naming the same payload twice on one line.
static func _attach(payloads: Array, payload: Dictionary) -> void:
	for raw: Variant in payloads:
		if not (raw is Dictionary):
			continue
		var existing: Dictionary = raw
		if not same_payload(existing, payload):
			continue
		existing[KEY_AMOUNT] = ModifierKeys.count(existing.get(KEY_AMOUNT, 0)) \
			+ ModifierKeys.count(payload.get(KEY_AMOUNT, 0))
		return
	payloads.append(payload)


static func _echo(compiled: CompiledItemEffect, block: Dictionary) -> void:
	var twice: int = clampi(ModifierKeys.count(block.get(KEY_TWICE_PERCENT, 0)), 0, MAX_CHANCE_PERCENT)
	var cap_percent: int = maxi(0, ModifierKeys.count(block.get(KEY_CAP_PERCENT, 0)))
	for effect: Dictionary in compiled.effects:
		var already: int = ModifierKeys.count(effect.get(KEY_ECHO_CHANCE, 0))
		effect[KEY_ECHO_CHANCE] = mini(MAX_CHANCE_PERCENT, already + twice)
		_raise_caps(effect, cap_percent)


static func _scale_effect(effect: Dictionary, factor: float) -> void:
	for raw: Variant in CompiledItemEffect.payloads_of(effect):
		if not (raw is Dictionary):
			continue
		var payload: Dictionary = raw
		payload[KEY_AMOUNT] = roundi(CompiledItemEffect.scaled(
			ModifierKeys.number(payload.get(KEY_AMOUNT, 0)), factor
		))
		if payload.has(KEY_CAP):
			payload[KEY_CAP] = roundi(CompiledItemEffect.scaled(
				ModifierKeys.number(payload[KEY_CAP]), factor
			))


static func _raise_caps(effect: Dictionary, percent: int) -> void:
	var factor: float = 1.0 + float(percent) / 100.0
	for raw: Variant in CompiledItemEffect.payloads_of(effect):
		if not (raw is Dictionary):
			continue
		var payload: Dictionary = raw
		if not payload.has(KEY_CAP):
			continue
		var cap: int = ModifierKeys.count(payload[KEY_CAP])
		payload[KEY_CAP] = maxi(cap, roundi(CompiledItemEffect.scaled(cap, factor)))
#endregion
