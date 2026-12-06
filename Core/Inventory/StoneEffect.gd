class_name StoneEffect
extends RefCounted
## The vocabulary a stone speaks, and the compiler that folds one socket row into a
## `CompiledItemEffect`.
##
## A stone authors two roles. `stone_effect.primary` is the operator that lands in slot 0 and
## *twists* the host item; `stone_effect.secondary` is the operator for every later slot and never
## replaces the mechanic, it compounds on whatever the row already built.
##
## No operator names an item, and no item names an operator. Every magnitude is derived from the
## host - `ItemDefinition.power()` and `ItemDefinition.primary_stat()` - so the same stone twists
## into a different mechanic on each item it lands in, and a new finished item or a new stone
## composes with every existing pair without an edit here. That is the whole design: the item is
## the skeleton, the stone is the transform, and the socket row is the program.
##
## Pure: `StoneRunner` executes a compiled effect, `StoneText` writes its sentence, and neither
## reaches the UI.

#region Constants
## The primary operators, each a different way of twisting a skeleton.
## Grow the skeleton's own numbers: the item stays itself, only stronger.
const OP_AMPLIFY: String = "amplify"
## Turn one of the skeleton's numbers into a proc that permanently grows it on a trigger.
const OP_ESCALATE: String = "escalate"
## Re-express the skeleton's power as a different payload (a round-start heal, Shield or status).
const OP_CONVERT: String = "convert"
## The support operators, which land in slot 1 and later and compound on the row.
## Grow everything the row already built by a percentage, then add a flat number of its own.
const OP_BOOST: String = "boost"
## Ride the row's active trigger with a payload of its own.
const OP_ATTACH: String = "attach"
## Widen the row's proc chance and cap, and give it a chance to fire twice.
const OP_ECHO: String = "echo"
## The operators each role may use, so the data gate can refuse the other role's vocabulary.
const PRIMARY_OPS: PackedStringArray = [OP_AMPLIFY, OP_ESCALATE, OP_CONVERT]
const SUPPORT_OPS: PackedStringArray = [OP_BOOST, OP_ATTACH, OP_ECHO]
const OPS: PackedStringArray = [OP_AMPLIFY, OP_ESCALATE, OP_CONVERT, OP_BOOST, OP_ATTACH, OP_ECHO]
## When a trigger entry may fire. Every one of these is a `HookEvent` the game already announces,
## so a stone can move an item onto any beat of the turn without a line of new combat code.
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
## this item is about", which is how one stone escalates Damage on one item and Shield on the next.
const STAT_PRIMARY: String = "primary"
const STAT_MAX_HP: String = "max_hp"
## Slot 0 is the one that twists; every later slot compounds.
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
## The keys an authored block is written with. A block is a small program: which operator, what it
## lands on, how hard and how often.
const KEY_OP: String = "op"
const KEY_SCALE: String = "scale"
const KEY_EXTRA: String = "extra"
const KEY_TRIGGER: String = "trigger"
const KEY_CHANCE: String = "chance_percent"
const KEY_STEP: String = "step"
const KEY_CAP_SCALE: String = "cap_scale"
const KEY_STAT: String = "stat"
const KEY_TO: String = "to"
const KEY_STATUS: String = "status_id"
const KEY_SIDE: String = "side"
const KEY_POWER_MULTIPLIER: String = "power_multiplier"
const KEY_PERCENT: String = "percent"
const KEY_FLAT: String = "flat"
const KEY_ACTION: String = "action"
const KEY_AMOUNT: String = "amount"
const KEY_PROC_CHANCE: String = "proc_chance"
const KEY_CAP_PERCENT: String = "cap_percent"
const KEY_GRANT: String = "grant"
## The keys a *compiled* entry carries, which `StoneRunner` and `StoneText` read.
const KEY_PAYLOADS: String = "payloads"
const KEY_ID: String = "id"
const KEY_ECHO_CHANCE: String = "echo_chance"
const KEY_CAP: String = "cap"
const KEY_SIGN: String = "sign"
#endregion

#region Public Methods
## True when `op` is an operator this build knows. An unknown operator is inert, so a hand edit that
## mistypes one leaves a socket that does nothing rather than an exception mid-hit.
static func is_op(op: String) -> bool:
	return OPS.has(op)


## True when `trigger` is a beat this build announces.
static func is_trigger(trigger: String) -> bool:
	return TRIGGERS.has(trigger)


## True when `action` is something a payload can do.
static func is_action(action: String) -> bool:
	return ACTIONS.has(action)


## True when `stat` is something a growth block may permanently bank: a modifier key, or one of the
## two names that are not keys (`primary`, `max_hp`).
static func is_stat(stat: String) -> bool:
	return stat == STAT_PRIMARY or stat == STAT_MAX_HP or ItemDefinition.is_modifier_key(stat)


## The authored block for one role, or an empty dictionary when the stone declares none.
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

#region Compiler
## Folds a host item and its socket row into one effect. The skeleton goes in first, the primary
## slot twists it, and every later slot compounds in the order the player filled them.
static func compile(host: ItemDefinition, stones: Array[ItemDefinition]) -> CompiledItemEffect:
	var compiled: CompiledItemEffect = CompiledItemEffect.new()
	if host == null:
		return compiled
	for raw_key: Variant in host.modifiers:
		compiled.add_modifier(str(raw_key), ModifierKeys.number(host.modifiers[raw_key]))
	for slot: int in stones.size():
		var stone: ItemDefinition = stones[slot]
		if stone == null:
			continue
		if slot == SLOT_PRIMARY:
			_apply_primary(compiled, host, stone, slot)
			continue
		_apply_support(compiled, host, stone, slot)
	return compiled


## The numbers an item actually resolves with once its sockets are read: the skeleton as the row
## twisted it, plus every permanent number a capped proc has banked so far. `bank` is the owning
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

#region Twist Operators
static func _apply_primary(
	compiled: CompiledItemEffect, host: ItemDefinition, stone: ItemDefinition, slot: int
) -> void:
	var block: Dictionary = block_of(stone, true)
	match op_of(stone, true):
		OP_AMPLIFY:
			_amplify(compiled, block)
		OP_ESCALATE, OP_CONVERT:
			compiled.effects.append(effect_from(host, stone, slot, block))


# Grows the skeleton and then adds whatever extra numbers the stone names, so an amplify stone on a
# defensive item can hand it a little offence - a twist no item-specific table would have written
# for that pair, and the reason the operator reads the host instead of a lookup.
static func _amplify(compiled: CompiledItemEffect, block: Dictionary) -> void:
	var scale: float = ModifierKeys.number(block.get(KEY_SCALE, 1.0), 1.0)
	compiled.scale_modifiers(scale)
	var raw: Variant = block.get(KEY_EXTRA, null)
	if not (raw is Dictionary):
		return
	var extra: Dictionary = raw
	for key: Variant in extra:
		compiled.add_modifier(str(key), ModifierKeys.number(extra[key]))
#endregion


#region Support Operators
static func _apply_support(
	compiled: CompiledItemEffect, host: ItemDefinition, stone: ItemDefinition, slot: int
) -> void:
	var block: Dictionary = block_of(stone, false)
	match op_of(stone, false):
		OP_BOOST:
			_boost(compiled, block)
		OP_ATTACH:
			_attach(compiled, host, stone, slot, block)
		OP_ECHO:
			_echo(compiled, host, stone, slot, block)


static func _boost(compiled: CompiledItemEffect, block: Dictionary) -> void:
	var factor: float = 1.0 + float(ModifierKeys.count(block.get(KEY_PERCENT, 0))) / 100.0
	compiled.scale_modifiers(factor)
	for effect: Dictionary in compiled.effects:
		_scale_effect(effect, factor)
	var raw: Variant = block.get(KEY_FLAT, null)
	if not (raw is Dictionary):
		return
	var flat: Dictionary = raw
	for key: Variant in flat:
		compiled.add_modifier(str(key), ModifierKeys.number(flat[key]))


static func _attach(
	compiled: CompiledItemEffect, host: ItemDefinition, stone: ItemDefinition, slot: int,
	block: Dictionary
) -> void:
	var payload: Dictionary = payload_from(host, block)
	if compiled.effects.is_empty():
		compiled.effects.append({
			KEY_ID: "%s@%d" % [stone.item_id, slot],
			KEY_TRIGGER: trigger_of(block),
			KEY_CHANCE: MAX_CHANCE_PERCENT,
			KEY_ECHO_CHANCE: 0,
			KEY_PAYLOADS: [payload],
		})
		return
	CompiledItemEffect.payloads_of(compiled.effects[0]).append(payload)


static func _echo(
	compiled: CompiledItemEffect, host: ItemDefinition, stone: ItemDefinition, slot: int,
	block: Dictionary
) -> void:
	if compiled.effects.is_empty():
		_grant(compiled, host, stone, slot, block)
		return
	var proc_chance: int = clampi(ModifierKeys.count(block.get(KEY_PROC_CHANCE, 0)), 0, MAX_CHANCE_PERCENT)
	var echo_chance: int = clampi(ModifierKeys.count(block.get(KEY_CHANCE, 0)), 0, MAX_CHANCE_PERCENT)
	var cap_percent: int = maxi(0, ModifierKeys.count(block.get(KEY_CAP_PERCENT, 0)))
	for effect: Dictionary in compiled.effects:
		var chance: int = ModifierKeys.count(effect.get(KEY_CHANCE, MAX_CHANCE_PERCENT))
		effect[KEY_CHANCE] = mini(MAX_CHANCE_PERCENT, chance + proc_chance)
		var twice: int = ModifierKeys.count(effect.get(KEY_ECHO_CHANCE, 0))
		effect[KEY_ECHO_CHANCE] = maxi(twice, echo_chance)
		_raise_caps(effect, cap_percent)


# An echo stone with nothing to echo still has to do something: the row had no proc for it to widen,
# so it becomes one, authored by its own `grant` block.
static func _grant(
	compiled: CompiledItemEffect, host: ItemDefinition, stone: ItemDefinition, slot: int,
	block: Dictionary
) -> void:
	var raw: Variant = block.get(KEY_GRANT, null)
	if not (raw is Dictionary):
		return
	var grant: Dictionary = raw
	if not grant.has(KEY_OP):
		var stamped: Dictionary = grant.duplicate()
		stamped[KEY_OP] = OP_ESCALATE
		grant = stamped
	compiled.effects.append(effect_from(host, stone, slot, grant))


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


#region Payload Builders
## One authored block turned into a compiled trigger entry. Every operator shares this, so a block
## means the same thing wherever it is written - including inside an echo stone's `grant`.
static func effect_from(
	host: ItemDefinition, stone: ItemDefinition, slot: int, block: Dictionary
) -> Dictionary:
	var op: String = str(block.get(KEY_OP, OP_ESCALATE)).strip_edges().to_lower()
	var payload: Dictionary = payload_from(host, block) if op == OP_CONVERT else _growth(host, block)
	return {
		KEY_ID: "%s@%d" % [stone.item_id, slot],
		KEY_TRIGGER: trigger_of(block),
		KEY_CHANCE: clampi(
			ModifierKeys.count(block.get(KEY_CHANCE, MAX_CHANCE_PERCENT)), 1, MAX_CHANCE_PERCENT
		),
		KEY_ECHO_CHANCE: 0,
		KEY_PAYLOADS: [payload],
	}


## The payload a `convert` or an `attach` block names. A `convert` sizes itself from the host's
## power, so the same block pays out more on a bigger item; an `attach` that names its own `amount`
## keeps it, because a support stone's rider is a constant the author chose.
static func payload_from(host: ItemDefinition, block: Dictionary) -> Dictionary:
	var action: String = str(
		block.get(KEY_TO, block.get(KEY_ACTION, ACTION_HEAL))
	).strip_edges().to_lower()
	var power: int = host.power() if host != null else 1
	var declared: int = ModifierKeys.count(block.get(KEY_AMOUNT, 0))
	var derived: int = maxi(1, ceili(
		power * ModifierKeys.number(block.get(KEY_POWER_MULTIPLIER, 1.0), 1.0)
	))
	var payload: Dictionary = {
		KEY_ACTION: action,
		KEY_AMOUNT: declared if declared > 0 else derived,
		KEY_SIDE: side_of(block, action),
	}
	if action == ACTION_STATUS:
		payload[KEY_STATUS] = str(block.get(KEY_STATUS, "")).strip_edges()
	return payload


# The payload an `escalate` block names: a proc that permanently grows one of the host's numbers,
# carrying the host's own direction so a stat that reduces something keeps reducing it.
static func _growth(host: ItemDefinition, block: Dictionary) -> Dictionary:
	var named: String = str(block.get(KEY_STAT, STAT_PRIMARY)).strip_edges()
	var key: String = subject_of(host, named)
	return {
		KEY_ACTION: ACTION_PERMANENT_MAX_HP if key == STAT_MAX_HP else ACTION_PERMANENT_STAT,
		KEY_STAT: key,
		KEY_AMOUNT: maxi(1, ModifierKeys.count(block.get(KEY_STEP, 1))),
		KEY_CAP: maxi(1, ceili(host.power() * ModifierKeys.number(block.get(KEY_CAP_SCALE, 2.0), 2.0))),
		KEY_SIGN: -1.0 if host.modifier(key) < 0.0 else 1.0,
	}


## The stat a growth block grows, resolved against the host. An item that declares no numbers has
## nothing to grow from, so the answer falls back to the first key of the shared vocabulary.
static func subject_of(host: ItemDefinition, named: String) -> String:
	if named == STAT_MAX_HP:
		return STAT_MAX_HP
	if named != STAT_PRIMARY and ItemDefinition.is_modifier_key(named):
		return named
	var primary: String = host.primary_stat()
	return primary if not primary.is_empty() else ItemDefinition.modifier_keys()[0]


## Which side a payload lands on: what the block says, else the side the payload's own nature
## implies - a status is a thing you do to the enemy, a heal is a thing you do for the squad.
static func side_of(block: Dictionary, action: String) -> String:
	var declared: String = str(block.get(KEY_SIDE, "")).strip_edges().to_lower()
	if declared == ItemDefinition.SCOPE_ALLIES or declared == ItemDefinition.SCOPE_ENEMIES:
		return declared
	return ItemDefinition.SCOPE_ENEMIES if action == ACTION_STATUS else ItemDefinition.SCOPE_ALLIES
#endregion

#endregion
