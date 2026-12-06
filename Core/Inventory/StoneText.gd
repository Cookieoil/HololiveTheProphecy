class_name StoneText
extends RefCounted
## Turns a compiled item effect into the sentence the inventory panel draws.
##
## The wording is generated, never authored per pair: the same code writes the line for a plain
## item, for that item with three stones in it, and for the log entry when a proc fires. That is the
## only way a compositional system stays readable - an item-specific string table would go stale the
## moment a stone landed in an item nobody had written a line for.
##
## House style, from `Data/SKILL_WORDING_GUIDE.md`: the verb comes first, the number stays glued to
## the word it modifies, and the scope is implicit - an effect speaks to the whole squad unless it
## says `all enemies`. So a socketed item reads as a list of short sentences a League of Legends
## player already knows how to skim.
##
## Pure copy: every template comes from `Data/Localization/ui_strings.json` through
## `TranslationLoader`, with the English source as the fallback.

#region Constants
## The stat each modifier key is called in a generated line, as `[key, english]` so the sentence
## reads in the player's language while the number stays the number the pipeline uses.
const STAT_LABELS: Dictionary = {
	"damage_dealt_flat": ["ui.inventory.stat.damage", "Damage"],
	"damage_dealt_multiplier": ["ui.inventory.stat.damage", "Damage"],
	"damage_taken_flat": ["ui.inventory.stat.damage_taken", "Damage taken"],
	"damage_taken_multiplier": ["ui.inventory.stat.damage_taken", "Damage taken"],
	"heal_flat": ["ui.inventory.stat.heal", "Healing"],
	"heal_multiplier": ["ui.inventory.stat.heal", "Healing"],
	"shield_flat": ["ui.inventory.stat.shield", "Shield"],
	"shield_multiplier": ["ui.inventory.stat.shield", "Shield"],
	StoneEffect.STAT_MAX_HP: ["ui.inventory.stat.max_hp", "max HP"],
}
## The rule that says *when* an effect fires. Each is a sentence with the effect's own clause in the
## `%s`, so the trigger reads as prose instead of as a bracket in front of a verb.
const RULES: Dictionary = {
	StoneEffect.TRIGGER_TURN_START: ["ui.inventory.rule.round_start", "%s at round start"],
	StoneEffect.TRIGGER_ON_DAMAGE_TAKEN: ["ui.inventory.rule.damage_taken", "when an ally takes damage, %s"],
	StoneEffect.TRIGGER_ON_DAMAGE_DEALT: ["ui.inventory.rule.damage_dealt", "when an ally deals damage, %s"],
	StoneEffect.TRIGGER_CARD_PLAYED: ["ui.inventory.rule.card_played", "after you play a card, %s"],
	StoneEffect.TRIGGER_CARD_MERGED: ["ui.inventory.rule.card_merged", "after you merge a card, %s"],
	StoneEffect.TRIGGER_ULTIMATE_CAST: ["ui.inventory.rule.ultimate_cast", "after an ally casts an Ultimate, %s"],
	StoneEffect.TRIGGER_UNIT_DIED: ["ui.inventory.rule.unit_died", "after an enemy dies, %s"],
	StoneEffect.TRIGGER_WAVE_START: ["ui.inventory.rule.wave_start", "at the start of a wave, %s"],
	StoneEffect.TRIGGER_PLAYER_PHASE_END: ["ui.inventory.rule.player_phase_end", "when your turn ends, %s"],
}
const KEY_TWICE: String = "ui.inventory.rule.trigger_twice"
const SOURCE_TWICE: String = "(%d%% chance to trigger twice)"
const KEY_CHANCE: String = "ui.inventory.rule.chance"
const SOURCE_CHANCE: String = "(%d%% chance)"
const KEY_HEAL: String = "ui.inventory.effect.heal"
const SOURCE_HEAL: String = "heal %s for %d"
const KEY_SHIELD: String = "ui.inventory.effect.shield"
const SOURCE_SHIELD: String = "give %s %d Shield"
const KEY_STATUS: String = "ui.inventory.effect.status"
const SOURCE_STATUS: String = "apply %d %s to %s"
const KEY_MOXIE: String = "ui.inventory.effect.moxie"
const SOURCE_MOXIE: String = "give %s %d Moxie"
const KEY_GROW: String = "ui.inventory.effect.grow"
const SOURCE_GROW: String = "permanently gain %+d %s (up to %+d)"
const KEY_GROW_HP: String = "ui.inventory.effect.grow_hp"
const SOURCE_GROW_HP: String = "permanently gain %+d max HP (up to +%d)"
const KEY_GAIN: String = "ui.inventory.effect.gain"
const SOURCE_GAIN: String = "%+d %s"
const KEY_ALL_ALLIES: String = "ui.inventory.side.all_allies"
const SOURCE_ALL_ALLIES: String = "all allies"
const KEY_ALL_ENEMIES: String = "ui.inventory.side.all_enemies"
const SOURCE_ALL_ENEMIES: String = "all enemies"
const KEY_ENEMY_NUMBERS: String = "ui.inventory.side.enemy_numbers"
const SOURCE_ENEMY_NUMBERS: String = "Enemies: %s"
const KEY_SLOT_PRIMARY: String = "ui.inventory.socket.slot.primary"
const SOURCE_SLOT_PRIMARY: String = "Primary"
const KEY_SLOT_SECONDARY: String = "ui.inventory.socket.slot.secondary"
const SOURCE_SLOT_SECONDARY: String = "Support"
const KEY_SOCKET_PRIMARY: String = "ui.inventory.socket.primary"
const SOURCE_SOCKET_PRIMARY: String = "Primary slot - twists this item's mechanic"
const KEY_SOCKET_SECONDARY: String = "ui.inventory.socket.secondary"
const SOURCE_SOCKET_SECONDARY: String = "Support slot - compounds on this item's mechanic"
const KEY_SOCKET_FILL: String = "ui.inventory.socket.fill"
const SOURCE_SOCKET_FILL: String = "Socket the held stone here"
const KEY_OP_EMPOWER: String = "ui.inventory.stone.op.empower"
const SOURCE_OP_EMPOWER: String = "makes this item's numbers %d%% bigger"
const KEY_OP_RIDE: String = "ui.inventory.stone.op.ride"
const SOURCE_OP_RIDE: String = "also %s when this item triggers"
const KEY_OP_ECHO: String = "ui.inventory.stone.op.echo"
const SOURCE_OP_ECHO: String = "adds %d%% chance to trigger twice and raises its cap by %d%%"
const KEY_OP_ECHO_ONLY: String = "ui.inventory.stone.op.echo_only"
const SOURCE_OP_ECHO_ONLY: String = "adds %d%% chance to trigger twice"
const KEY_ROLE_LINE: String = "ui.inventory.stone.role"
const SOURCE_ROLE_LINE: String = "%s: %s."

#region Public Methods
## What one item does *now*: its authored line while every socket is empty, and the composed effect
## once a stone is in it, so the panel never promises a number the socketed item no longer resolves.
static func describe(host: ItemDefinition, stones: Array[ItemDefinition], bank: Dictionary = {}) -> String:
	if host == null:
		return ""
	if not has_stone(stones):
		return host.description
	return describe_effect(host, stones, bank)


## What the item resolves to as a sentence, whatever its socket row holds. The authored line is a
## promise this has to keep, which is exactly what the catalogue's own test compares - so a
## completed item cannot ship copy its mechanic does not back up.
static func describe_effect(
	host: ItemDefinition, stones: Array[ItemDefinition], bank: Dictionary = {}
) -> String:
	if host == null:
		return ""
	var compiled: CompiledItemEffect = StoneEffect.compile(host, stones)
	var lines: PackedStringArray = PackedStringArray()
	var numbers: String = passive_line(compiled.passive, bank)
	if not numbers.is_empty():
		lines.append(_scoped_numbers(host, numbers))
	for effect: Dictionary in compiled.effects:
		var line: String = effect_line(effect)
		if not line.is_empty():
			lines.append(line)
	return " ".join(lines)


## One item's always-on numbers as a single line - `+6 Damage`, `+3 Shield, -2 Damage taken` - with
## whatever a capped proc has banked folded in, so the panel's line and the battle's number agree.
static func passive_line(passive: Dictionary, bank: Dictionary = {}) -> String:
	var numbers: Dictionary = passive.duplicate()
	for raw_key: Variant in bank:
		var banked: String = str(raw_key)
		if not banked.begins_with(StoneEffect.BANK_STAT):
			continue
		var stat: String = banked.substr(StoneEffect.BANK_STAT.length())
		numbers[stat] = ModifierKeys.number(numbers.get(stat, 0.0)) + ModifierKeys.number(bank[raw_key])
	var parts: PackedStringArray = PackedStringArray()
	for key: String in sorted_keys(numbers):
		parts.append(_copy(KEY_GAIN, SOURCE_GAIN) % [roundi(ModifierKeys.number(numbers[key])), stat_name(key)])
	if parts.is_empty():
		return ""
	return ", ".join(parts) + "."


## One compiled trigger entry as the sentence a player reads and the battle log prints.
static func effect_line(effect: Dictionary) -> String:
	var clauses: PackedStringArray = PackedStringArray()
	for raw: Variant in CompiledItemEffect.payloads_of(effect):
		if raw is Dictionary:
			var payload: Dictionary = raw
			clauses.append(payload_clause(payload))
	if clauses.is_empty():
		return ""
	var trigger: String = str(effect.get(StoneEffect.KEY_TRIGGER, StoneEffect.TRIGGER_TURN_START))
	var sentence: String = capitalise(_rule_template(trigger) % " and ".join(clauses))
	var chance: int = ModifierKeys.count(effect.get(StoneEffect.KEY_CHANCE, StoneEffect.MAX_CHANCE_PERCENT))
	if chance < StoneEffect.MAX_CHANCE_PERCENT:
		sentence = "%s %s" % [sentence, _copy(KEY_CHANCE, SOURCE_CHANCE) % chance]
	var twice: int = ModifierKeys.count(effect.get(StoneEffect.KEY_ECHO_CHANCE, 0))
	if twice > 0:
		sentence = "%s %s" % [sentence, _copy(KEY_TWICE, SOURCE_TWICE) % twice]
	return sentence + "."


## One payload as the clause it reads as inside a sentence: `heal all allies for 2`,
## `permanently gain +2 Damage (up to +12)`, `apply 1 Gloom to all enemies`.
static func payload_clause(payload: Dictionary) -> String:
	var amount: int = ModifierKeys.count(payload.get(StoneEffect.KEY_AMOUNT, 0))
	var action: String = str(payload.get(StoneEffect.KEY_ACTION, ""))
	match action:
		StoneEffect.ACTION_HEAL:
			return _copy(KEY_HEAL, SOURCE_HEAL) % [_side_word(payload), amount]
		StoneEffect.ACTION_SHIELD:
			return _copy(KEY_SHIELD, SOURCE_SHIELD) % [_side_word(payload), amount]
		StoneEffect.ACTION_STATUS:
			return _copy(KEY_STATUS, SOURCE_STATUS) % [
				amount, _status_name(payload), _side_word(payload)
			]
		StoneEffect.ACTION_MOXIE:
			return _copy(KEY_MOXIE, SOURCE_MOXIE) % [_side_word(payload), amount]
		_:
			return _growth_clause(payload, amount)


## What a stone would do in the slot it is aimed at, shown as the item's whole line with that stone
## already in it - so a hover on slot 0 answers "what will this item read like once I commit this",
## not what the stone does in general.
static func describe_socket(
	host: ItemDefinition, stone: ItemDefinition, primary: bool, slot: int
) -> String:
	if stone == null:
		return ""
	if host == null or not host.has_item_effect():
		return describe_op(stone, primary)
	var row: Array[ItemDefinition] = []
	for index: int in slot + 1:
		row.append(stone if index == slot else null)
	return describe(host, row)
#endregion

#region Role Copy
## What one slot is for, as the words the panel draws above it.
static func role_label(slot: int) -> String:
	return _copy(KEY_SOCKET_PRIMARY, SOURCE_SOCKET_PRIMARY) if slot == StoneEffect.SLOT_PRIMARY \
		else _copy(KEY_SOCKET_SECONDARY, SOURCE_SOCKET_SECONDARY)


## The one-word name of a slot, for a line of prose that prefixes an effect with its role.
static func slot_label(slot: int) -> String:
	return _copy(KEY_SLOT_PRIMARY, SOURCE_SLOT_PRIMARY) if slot == StoneEffect.SLOT_PRIMARY \
		else _copy(KEY_SLOT_SECONDARY, SOURCE_SLOT_SECONDARY)
#endregion


#region Stone Copy
## What a stone does in each role, in its own words - the line the panel adds under the stone's own
## numbers so a player can see where it is worth putting before they commit it to a slot.
static func describe_stone(stone: ItemDefinition) -> String:
	if stone == null:
		return ""
	var lines: PackedStringArray = PackedStringArray()
	for primary: bool in [true, false]:
		var line: String = describe_op(stone, primary)
		if not line.is_empty():
			lines.append(line)
	return "\n".join(lines)


## One role's operator, as prose sized by the block alone (no host, so the numbers are the stone's
## own constants rather than a particular item's).
static func describe_op(stone: ItemDefinition, primary: bool) -> String:
	var block: Dictionary = StoneEffect.block_of(stone, primary)
	var verb: String = _op_verb(stone, primary, block)
	if verb.is_empty():
		return ""
	var role: int = StoneEffect.SLOT_PRIMARY if primary else StoneEffect.SLOT_PRIMARY + 1
	return _copy(KEY_ROLE_LINE, SOURCE_ROLE_LINE) % [slot_label(role), verb]


## True when at least one slot holds a stone, which is what decides between an item's authored line
## and the effect its sockets actually compile to.
static func has_stone(stones: Array[ItemDefinition]) -> bool:
	for stone: ItemDefinition in stones:
		if stone != null:
			return true
	return false
#endregion

#region Private Methods
# Whose numbers a line is about. The squad is the implicit subject of everything the inventory draws,
# so only an item that speaks for the other side has to say so.
static func _scoped_numbers(host: ItemDefinition, numbers: String) -> String:
	if host.scope != ItemDefinition.SCOPE_ENEMIES:
		return numbers
	return _copy(KEY_ENEMY_NUMBERS, SOURCE_ENEMY_NUMBERS) % numbers


static func _growth_clause(payload: Dictionary, amount: int) -> String:
	var stat: String = str(payload.get(StoneEffect.KEY_STAT, ""))
	var direction: float = ModifierKeys.number(payload.get(StoneEffect.KEY_SIGN, 1.0), 1.0)
	var gained: int = roundi(float(amount) * direction)
	var cap: int = ModifierKeys.count(payload.get(StoneEffect.KEY_CAP, 0))
	if stat == StoneEffect.STAT_MAX_HP:
		return _copy(KEY_GROW_HP, SOURCE_GROW_HP) % [gained, cap]
	return _copy(KEY_GROW, SOURCE_GROW) % [gained, stat_name(stat), roundi(float(cap) * direction)]


static func _rule_template(trigger: String) -> String:
	var raw: Variant = RULES.get(trigger, null)
	if not (raw is Array):
		return "%s at round start"
	var pair: Array = raw
	if pair.size() < 2:
		return "%s at round start"
	return _copy(str(pair[0]), str(pair[1]))


static func _side_word(payload: Dictionary) -> String:
	var side: String = str(payload.get(StoneEffect.KEY_SIDE, ItemDefinition.SCOPE_ALLIES))
	return _copy(KEY_ALL_ENEMIES, SOURCE_ALL_ENEMIES) if side == ItemDefinition.SCOPE_ENEMIES \
		else _copy(KEY_ALL_ALLIES, SOURCE_ALL_ALLIES)


static func _status_name(payload: Dictionary) -> String:
	var status_id: String = str(payload.get(StoneEffect.KEY_STATUS, "")).strip_edges()
	if status_id == Unit.STATUS_REGENERATION:
		return _copy("ui.keyword.regeneration.title", "Regeneration")
	if status_id == Unit.STATUS_GLOOM:
		return _copy("ui.keyword.gloom.title", "Gloom")
	return status_id


# What one operator does to the host, as the verb a role line ends in.
static func _op_verb(stone: ItemDefinition, primary: bool, block: Dictionary) -> String:
	match StoneEffect.op_of(stone, primary):
		StoneEffect.OP_EMPOWER:
			return _copy(KEY_OP_EMPOWER, SOURCE_OP_EMPOWER) % _empower_percent(block, primary)
		StoneEffect.OP_RIDE:
			return _copy(KEY_OP_RIDE, SOURCE_OP_RIDE) \
				% payload_clause(StoneEffect.payload_from(null, block))
		StoneEffect.OP_ECHO:
			return _echo_verb(block)
	return ""


# The percentage an empower states, which the two roles write differently on purpose: the primary
# slot names the multiplier it applies and a support slot the share it adds.
static func _empower_percent(block: Dictionary, primary: bool) -> int:
	if not primary:
		return ModifierKeys.count(block.get(StoneEffect.KEY_PERCENT, 0))
	var scale: float = ModifierKeys.number(block.get(StoneEffect.KEY_SCALE, 1.0), 1.0)
	return roundi((absf(scale) - 1.0) * 100.0)


static func _echo_verb(block: Dictionary) -> String:
	var twice: int = ModifierKeys.count(block.get(StoneEffect.KEY_TWICE_PERCENT, 0))
	var cap: int = ModifierKeys.count(block.get(StoneEffect.KEY_CAP_PERCENT, 0))
	if cap <= 0:
		return _copy(KEY_OP_ECHO_ONLY, SOURCE_OP_ECHO_ONLY) % twice
	return _copy(KEY_OP_ECHO, SOURCE_OP_ECHO) % [twice, cap]


## The name a stat is written as in a generated line. An unmapped key falls back to the key itself,
## so a hand edit that names a new modifier still reads as something.
static func stat_name(key: String) -> String:
	var labels: Array = STAT_LABELS.get(key, [])
	if labels.size() < 2:
		return key
	return _copy(str(labels[0]), str(labels[1]))


## The keys of one modifier map, sorted: a readout that reordered itself between two reads of the
## same bag would look like the item had changed.
static func sorted_keys(numbers: Dictionary) -> PackedStringArray:
	var keys: Array = numbers.keys()
	keys.sort()
	var ordered: PackedStringArray = PackedStringArray()
	for raw_key: Variant in keys:
		ordered.append(str(raw_key))
	return ordered


## Upper-cases the first letter of a generated sentence, so a clause written as a verb can be glued
## behind a rule without the rule having to know which word comes next.
static func capitalise(text: String) -> String:
	if text.is_empty():
		return text
	return text.substr(0, 1).to_upper() + text.substr(1)


static func _copy(key: String, source: String) -> String:
	return TranslationLoader.translate_key(key, source)
#endregion

#endregion
