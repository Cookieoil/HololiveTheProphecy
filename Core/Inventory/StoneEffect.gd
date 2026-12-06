class_name StoneEffect
extends RefCounted
## What the stones socketed into one item do, and what the item does once they are there.
##
## A stone authors two strengths, `stone_effect.primary` and `stone_effect.secondary`:
##
## - the **primary** slot (slot 0) is the override. The stone there *replaces* the item's own
##   numbers with its own mechanic at full strength, so a finished item socketed with a luck stone
##   stops being "damage +6" and starts being "when an ally takes damage, a chance to gain max
##   Health permanently";
## - every **later** slot only adds. The same stone at its secondary strength contributes to the
##   mechanic that is already running: on an on-hit item it rides the same proc ("and gain 2 more
##   max Health"), on a passive item it is a small flat number, and with an empty primary slot it
##   runs its own round-start effect.
##
## A stone that is *placed* on the grid is an ordinary piece with its own numbers; this class only
## speaks about the ones that were socketed. Everything here is pure except the two `apply_*`
## entry points, which are the reactive half of the pipeline and mutate the board the way
## `CombatModifier.on_hook` is allowed to.

#region Constants
## The four things a stone can do once socketed.
const KIND_MODIFIER: String = "modifier"
const KIND_ROUND_HEAL: String = "round_start_heal"
const KIND_ROUND_STATUS: String = "round_start_status"
const KIND_ON_HIT_MAX_HP: String = "on_hit_max_hp"
const KINDS: PackedStringArray = [KIND_MODIFIER, KIND_ROUND_HEAL, KIND_ROUND_STATUS, KIND_ON_HIT_MAX_HP]
## The keys a stone's authored block may hold.
const KEY_KIND: String = "kind"
const KEY_AMOUNT: String = "amount"
const KEY_STATUS: String = "status_id"
const KEY_SIDE: String = "side"
const KEY_CHANCE: String = "chance_percent"
const KEY_CAP: String = "cap"
## The die an on-hit proc rolls on, so a percent chance is a percent.
const MAX_CHANCE_PERCENT: int = 100
## Slot 0 is the one that overrides; every later slot adds.
const SLOT_PRIMARY: int = 0
#endregion
#region Copy
## Interface copy, from Data/Localization/ui_strings.json. The English source is the fallback until
## a translator fills the catalog in.
const KEY_SOCKET_PRIMARY: String = "ui.inventory.socket.primary"
const SOURCE_SOCKET_PRIMARY: String = "Primary slot - replaces the item's effect"
const KEY_SOCKET_SECONDARY: String = "ui.inventory.socket.secondary"
const SOURCE_SOCKET_SECONDARY: String = "Secondary slot - adds a smaller bonus"
const KEY_SOCKET_EMPTY: String = "ui.inventory.socket.empty"
const SOURCE_SOCKET_EMPTY: String = "Empty socket"
const KEY_SOCKET_FILL: String = "ui.inventory.socket.fill"
const SOURCE_SOCKET_FILL: String = "Socket the held stone here"
const KEY_SOCKET_TAKE: String = "ui.inventory.socket.take"
const SOURCE_SOCKET_TAKE: String = "Click to take this stone back"
## Short forms of the two roles, for a line of prose in the item panel: the long labels above are a
## tooltip on a socket button, where there is room for the whole sentence.
const KEY_SLOT_PRIMARY: String = "ui.inventory.socket.slot.primary"
const SOURCE_SLOT_PRIMARY: String = "Primary"
const KEY_SLOT_SECONDARY: String = "ui.inventory.socket.slot.secondary"
const SOURCE_SLOT_SECONDARY: String = "Secondary"
const KEY_ROUND_HEAL: String = "ui.inventory.stone.round_heal"
const SOURCE_ROUND_HEAL: String = "Heals every ally for %d at the start of every round."
const KEY_ROUND_STATUS: String = "ui.inventory.stone.round_status"
const SOURCE_ROUND_STATUS: String = "Inflicts %d %s on every %s at the start of every round."
const KEY_ON_HIT: String = "ui.inventory.stone.on_hit"
const SOURCE_ON_HIT: String = "When an ally takes damage, %d percent chance to gain %d max Health permanently (up to %d)."
const KEY_ON_HIT_MORE: String = "ui.inventory.stone.on_hit.more"
const SOURCE_ON_HIT_MORE: String = "The same proc also grants %d more max Health."
const KEY_SIDE_ALLIES: String = "ui.inventory.stone.side.allies"
const SOURCE_SIDE_ALLIES: String = "allies"
const KEY_SIDE_ENEMIES: String = "ui.inventory.stone.side.enemies"
const SOURCE_SIDE_ENEMIES: String = "enemies"
const KEY_GAIN: String = "ui.inventory.stone.gain"
const SOURCE_GAIN: String = "%s: %+d"
#endregion
#region Public Methods
## True when `kind` is a mechanic this build knows. An unknown kind is inert, so a hand edit that
## mistypes one leaves a socket that does nothing rather than an exception mid-hit.
static func is_kind(kind: String) -> bool:
	return KINDS.has(kind)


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


## The mechanic a stone runs at one role, or an empty string when it declares none.
static func kind_of(stone: ItemDefinition, primary: bool) -> String:
	return str(block_of(stone, primary).get(KEY_KIND, "")).strip_edges().to_lower()


## True when the mechanic lands at the start of a round rather than on a hit.
static func is_round_kind(kind: String) -> bool:
	return kind == KIND_ROUND_HEAL or kind == KIND_ROUND_STATUS


## A whole number one block declares, never negative.
static func amount_of(stone: ItemDefinition, primary: bool) -> int:
	return maxi(0, ModifierKeys.count(block_of(stone, primary).get(KEY_AMOUNT, 0)))


## The percent chance an on-hit block fires, clamped to the die it is rolled on.
static func chance_of(stone: ItemDefinition, primary: bool) -> int:
	return clampi(ModifierKeys.count(block_of(stone, primary).get(KEY_CHANCE, 0)), 0, MAX_CHANCE_PERCENT)


## How much an on-hit block may bank in total.
static func cap_of(stone: ItemDefinition, primary: bool) -> int:
	return maxi(0, ModifierKeys.count(block_of(stone, primary).get(KEY_CAP, 0)))


## The status a round-start block inflicts.
static func status_of(stone: ItemDefinition, primary: bool) -> String:
	return str(block_of(stone, primary).get(KEY_STATUS, "")).strip_edges()


## The modifier keys a `modifier` block declares, in the vocabulary an item speaks.
static func modifiers_of(stone: ItemDefinition, primary: bool) -> Dictionary:
	var declared: Dictionary = {}
	var block: Dictionary = block_of(stone, primary)
	for raw_key: Variant in block:
		var key: String = str(raw_key)
		if ItemDefinition.is_modifier_key(key):
			declared[key] = ModifierKeys.number(block[raw_key])
	return declared


## The stone in one slot, or null when the slot is empty or does not exist.
static func stone_at(stones: Array[ItemDefinition], slot: int) -> ItemDefinition:
	if slot < 0 or slot >= stones.size():
		return null
	return stones[slot]


## The numbers an item actually resolves with once its sockets are read: the primary stone's own
## numbers when it overrides, the item's own otherwise, plus every `modifier` stone in a later
## slot at its secondary strength.
static func effective_modifiers(host: ItemDefinition, stones: Array[ItemDefinition]) -> Dictionary:
	if host == null:
		return {}
	var primary: ItemDefinition = stone_at(stones, SLOT_PRIMARY)
	if primary != null and kind_of(primary, true) == KIND_MODIFIER:
		return _merged(modifiers_of(primary, true), stones)
	if primary != null:
		return _merged({}, stones)
	return _merged(host.modifiers.duplicate(), stones)
#region Effects
## The round-start effects the sockets produce, as `{stone, primary}` entries. A round-start stone
## in a later slot rides the hit instead when the primary slot overrides with an on-hit mechanic.
static func round_effects(stones: Array[ItemDefinition]) -> Array[Dictionary]:
	var effects: Array[Dictionary] = []
	var primary: ItemDefinition = stone_at(stones, SLOT_PRIMARY)
	var riding: bool = primary != null and kind_of(primary, true) == KIND_ON_HIT_MAX_HP
	if primary != null and is_round_kind(kind_of(primary, true)):
		effects.append({"stone": primary, "primary": true})
	for slot: int in range(SLOT_PRIMARY + 1, stones.size()):
		var stone: ItemDefinition = stones[slot]
		if stone == null or riding or not is_round_kind(kind_of(stone, false)):
			continue
		effects.append({"stone": stone, "primary": false})
	return effects


## The on-hit effects the sockets produce. The primary slot's on-hit stone carries every later
## stone's contribution on the same proc; with no on-hit stone in the primary slot, each later
## on-hit stone rolls on its own.
static func hit_effects(stones: Array[ItemDefinition]) -> Array[Dictionary]:
	var primary: ItemDefinition = stone_at(stones, SLOT_PRIMARY)
	if primary != null and kind_of(primary, true) == KIND_ON_HIT_MAX_HP:
		return [_ridden_hit(primary, stones)]
	var solo: Array[Dictionary] = []
	for slot: int in range(SLOT_PRIMARY + 1, stones.size()):
		var stone: ItemDefinition = stones[slot]
		if stone != null and kind_of(stone, false) == KIND_ON_HIT_MAX_HP:
			solo.append(_entry(stone, false, 0, 0, []))
	return solo


## Runs the round-start effects for one socketed item. A heal lands on the item's own side; a
## status lands on the side its block names, or on the other side when it names none.
static func apply_round_start(event: HookEvent, host: ItemDefinition, stones: Array[ItemDefinition]) -> void:
	if event == null or event.state == null or host == null:
		return
	for effect: Dictionary in round_effects(stones):
		var stone: ItemDefinition = _stone_of(effect)
		var primary: bool = _flag(effect, "primary")
		match kind_of(stone, primary):
			KIND_ROUND_HEAL:
				_heal_side(event, host, stone, primary)
			KIND_ROUND_STATUS:
				_status_side(event, host, stone, primary)


## Runs the on-hit effects for one socketed item, for a hit that landed on a unit the item speaks
## for. `bank` is the item instance's own progress, so a capped effect keeps what it already gained.
static func apply_attack_hit(
	event: HookEvent, host: ItemDefinition, stones: Array[ItemDefinition], bank: Dictionary
) -> void:
	if event == null or event.state == null or host == null or event.target == null:
		return
	if event.target.is_dead or not host.applies_to(event.target):
		return
	for effect: Dictionary in hit_effects(stones):
		if _roll(event, effect):
			_apply_hit(event, effect, bank)
#endregion
#region Copy Output
## The line a player reads for one stone in one slot, in their own language.
static func sentence(stone: ItemDefinition, primary: bool) -> String:
	match kind_of(stone, primary):
		KIND_ROUND_HEAL:
			return _copy(KEY_ROUND_HEAL, SOURCE_ROUND_HEAL) % amount_of(stone, primary)
		KIND_ROUND_STATUS:
			return _copy(KEY_ROUND_STATUS, SOURCE_ROUND_STATUS) % [
				amount_of(stone, primary), _status_name(status_of(stone, primary)),
				_side_name(_side_of(stone, primary)),
			]
		KIND_ON_HIT_MAX_HP:
			if not primary:
				return _copy(KEY_ON_HIT_MORE, SOURCE_ON_HIT_MORE) % amount_of(stone, false)
			return _copy(KEY_ON_HIT, SOURCE_ON_HIT) % [
				chance_of(stone, true), amount_of(stone, true), cap_of(stone, true)
			]
		KIND_MODIFIER:
			return _modifiers_sentence(modifiers_of(stone, primary))
	return ""


## What one slot is for, as the words the panel draws above it.
static func role_label(slot: int) -> String:
	return _copy(KEY_SOCKET_PRIMARY, SOURCE_SOCKET_PRIMARY) if slot == SLOT_PRIMARY \
		else _copy(KEY_SOCKET_SECONDARY, SOURCE_SOCKET_SECONDARY)


## The one-word name of a slot, for a line of prose that prefixes an effect with the role it lands
## in. `slot_label(0)` is "Primary" and every later slot is "Secondary".
static func slot_label(slot: int) -> String:
	return _copy(KEY_SLOT_PRIMARY, SOURCE_SLOT_PRIMARY) if slot == SLOT_PRIMARY \
		else _copy(KEY_SLOT_SECONDARY, SOURCE_SLOT_SECONDARY)
#endregion

#region Private Methods
# Adds every later slot's `modifier` stone to `merged` at its secondary strength.
static func _merged(merged: Dictionary, stones: Array[ItemDefinition]) -> Dictionary:
	for slot: int in range(SLOT_PRIMARY + 1, stones.size()):
		var stone: ItemDefinition = stones[slot]
		if stone == null or kind_of(stone, false) != KIND_MODIFIER:
			continue
		for raw_key: Variant in modifiers_of(stone, false):
			var key: String = str(raw_key)
			merged[key] = ModifierKeys.number(merged.get(key, 0.0)) + ModifierKeys.number(modifiers_of(stone, false)[key])
	return merged


# The on-hit effect when the primary slot carries one: its own chance and numbers, plus every later
# stone's contribution on the same roll.
static func _ridden_hit(primary: ItemDefinition, stones: Array[ItemDefinition]) -> Dictionary:
	var heal: int = 0
	var statuses: Array[Dictionary] = []
	var extra: int = 0
	var cap: int = cap_of(primary, true)
	for slot: int in range(SLOT_PRIMARY + 1, stones.size()):
		var stone: ItemDefinition = stones[slot]
		if stone == null:
			continue
		match kind_of(stone, false):
			KIND_ON_HIT_MAX_HP:
				extra += amount_of(stone, false)
				cap += cap_of(stone, false)
			KIND_ROUND_HEAL:
				heal += amount_of(stone, false)
			KIND_ROUND_STATUS:
				statuses.append(_status_entry(stone))
	return _entry(primary, true, extra, heal, statuses, cap)


static func _entry(
	stone: ItemDefinition, primary: bool, extra: int, heal: int, statuses: Array[Dictionary],
	cap: int = -1
) -> Dictionary:
	return {
		"stone": stone,
		"primary": primary,
		"chance": chance_of(stone, primary),
		"amount": amount_of(stone, primary) + extra,
		"cap": cap if cap >= 0 else cap_of(stone, primary),
		"heal": heal,
		"statuses": statuses,
	}
#endregion
#region Apply Helpers
static func _heal_side(event: HookEvent, host: ItemDefinition, stone: ItemDefinition, primary: bool) -> void:
	var amount: int = amount_of(stone, primary)
	if amount <= 0:
		return
	var healed: int = 0
	for unit: Unit in _units_on(event.state, host.scope == ItemDefinition.SCOPE_ALLIES):
		healed += unit.heal(amount)
	if healed <= 0:
		return
	event.note(stone.item_id, sentence(stone, primary))


static func _status_side(event: HookEvent, host: ItemDefinition, stone: ItemDefinition, primary: bool) -> void:
	var status_id: String = status_of(stone, primary)
	var amount: int = amount_of(stone, primary)
	if status_id.is_empty() or amount <= 0:
		return
	var side: String = _side_of(stone, primary)
	var on_allies: bool = side == ItemDefinition.SCOPE_ALLIES
	if side.is_empty():
		on_allies = host.scope != ItemDefinition.SCOPE_ALLIES
	var applied: int = 0
	for unit: Unit in _units_on(event.state, on_allies):
		if unit.apply_status(status_id, amount) > 0:
			applied += 1
	if applied > 0:
		event.note(stone.item_id, sentence(stone, primary))


static func _roll(event: HookEvent, effect: Dictionary) -> bool:
	var chance: int = ModifierKeys.count(effect.get("chance", 0))
	if chance <= 0:
		return false
	return DiceRoller.roll(MAX_CHANCE_PERCENT, event.state.rng_for(RunRng.STREAM_ITEM_PROC)) <= chance


static func _apply_hit(event: HookEvent, effect: Dictionary, bank: Dictionary) -> void:
	var stone: ItemDefinition = _stone_of(effect)
	if stone == null:
		return
	var gain: int = _bank(effect, bank)
	if gain > 0:
		event.target.raise_max_hp(event.target.max_hp + gain)
		event.target.heal(gain)
		event.note(stone.item_id, _copy(KEY_GAIN, SOURCE_GAIN) % ["max Health", gain])
	var heal: int = ModifierKeys.count(effect.get("heal", 0))
	if heal > 0 and event.target.heal(heal) > 0:
		event.note(stone.item_id, _copy(KEY_GAIN, SOURCE_GAIN) % ["healing", heal])
	for entry: Dictionary in effect.get("statuses", []):
		_apply_status_to(event, entry)


# How much of the effect's cap is still unspent, banking what this proc took.
static func _bank(effect: Dictionary, bank: Dictionary) -> int:
	var stone: ItemDefinition = _stone_of(effect)
	if stone == null:
		return 0
	var already: int = ModifierKeys.count(bank.get(stone.item_id, 0))
	var room: int = maxi(0, ModifierKeys.count(effect.get("cap", 0)) - already)
	var gained: int = mini(ModifierKeys.count(effect.get("amount", 0)), room)
	if gained <= 0:
		return 0
	bank[stone.item_id] = already + gained
	return gained


static func _apply_status_to(event: HookEvent, entry: Dictionary) -> void:
	var status_id: String = str(entry.get("status_id", ""))
	var amount: int = ModifierKeys.count(entry.get("amount", 0))
	if status_id.is_empty() or amount <= 0:
		return
	var on_allies: bool = str(entry.get("side", "")).strip_edges().to_lower() == ItemDefinition.SCOPE_ALLIES
	for unit: Unit in _units_on(event.state, on_allies):
		if unit != event.target:
			unit.apply_status(status_id, amount)


static func _units_on(state: GameState, allies: bool) -> Array[Unit]:
	var living: Array[Unit] = []
	for unit: Unit in (state.allies if allies else state.enemies):
		if not unit.is_dead:
			living.append(unit)
	return living


static func _status_entry(stone: ItemDefinition) -> Dictionary:
	return {
		"status_id": status_of(stone, false),
		"amount": amount_of(stone, false),
		"side": _side_of(stone, false),
	}


static func _side_of(stone: ItemDefinition, primary: bool) -> String:
	return str(block_of(stone, primary).get(KEY_SIDE, "")).strip_edges().to_lower()


static func _side_name(scope: String) -> String:
	if scope == ItemDefinition.SCOPE_ENEMIES:
		return _copy(KEY_SIDE_ENEMIES, SOURCE_SIDE_ENEMIES)
	return _copy(KEY_SIDE_ALLIES, SOURCE_SIDE_ALLIES)


static func _status_name(status_id: String) -> String:
	if status_id == Unit.STATUS_REGENERATION:
		return TranslationLoader.translate_key("ui.keyword.regeneration.title", "Regeneration")
	return TranslationLoader.translate_key("ui.keyword.gloom.title", "Gloom")


static func _modifiers_sentence(modifiers: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for raw_key: Variant in modifiers:
		var key: String = str(raw_key)
		var amount: float = ModifierKeys.number(modifiers[key])
		parts.append("%s x%.2f" % [key, amount] if key.ends_with(ModifierKeys.KEY_MULTIPLIER) else "%s %+d" % [key, roundi(amount)])
	return ", ".join(parts)


static func _stone_of(effect: Dictionary) -> ItemDefinition:
	var raw: Variant = effect.get("stone", null)
	if raw is ItemDefinition:
		var stone: ItemDefinition = raw
		return stone
	return null


static func _flag(effect: Dictionary, key: String) -> bool:
	var raw: Variant = effect.get(key, false)
	if raw is bool:
		var value: bool = raw
		return value
	return false


static func _copy(key: String, source: String) -> String:
	return TranslationLoader.translate_key(key, source)
#endregion
#endregion