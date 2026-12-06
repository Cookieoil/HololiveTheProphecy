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
const KEY_OP_AMPLIFY: String = "ui.inventory.stone.op.amplify"
const SOURCE_OP_AMPLIFY: String = "Primary: makes this item %d%% stronger."
const KEY_OP_ESCALATE: String = "ui.inventory.stone.op.escalate"
const SOURCE_OP_ESCALATE: String = "Primary: %d%% chance to permanently gain more of this item's main stat."
const KEY_OP_CONVERT: String = "ui.inventory.stone.op.convert"
const SOURCE_OP_CONVERT: String = "Primary: re-expresses this item's power as %s."
const KEY_OP_BOOST: String = "ui.inventory.stone.op.boost"
const SOURCE_OP_BOOST: String = "Support: makes this item's effect %d%% stronger."
const KEY_OP_ATTACH: String = "ui.inventory.stone.op.attach"
const SOURCE_OP_ATTACH: String = "Support: also %s whenever this item triggers."
const KEY_OP_ECHO: String = "ui.inventory.stone.op.echo"
const SOURCE_OP_ECHO: String = "Support: adds %d%% proc chance, then %d%% chance to trigger twice."
const KEY_AS_STATUS: String = "ui.inventory.stone.as.status"
const SOURCE_AS_STATUS: String = "a round-start status"
const KEY_AS_HEAL: String = "ui.inventory.stone.as.heal"
const SOURCE_AS_HEAL: String = "a round-start heal"
const KEY_AS_SHIELD: String = "ui.inventory.stone.as.shield"
const SOURCE_AS_SHIELD: String = "round-start Shield"

#region Public Methods
## What one item does *now*: its authored line while every socket is empty, and the composed effect
## once a stone is in it, so the panel never promises a number the socketed item no longer resolves.
static func describe(host: ItemDefinition, stones: Array[ItemDefinition], bank: Dictionary = {}) -> String:
	if host == null:
		return ""
	if not has_stone(stones):
		return host.description
	var compiled: CompiledItemEffect = StoneEffect.compile(host, stones)
	var lines: PackedStringArray = PackedStringArray()
	var numbers: String = passive_line(compiled.passive, bank)
	if not numbers.is_empty():
		lines.append(numbers)
	for effect: Dictionary in compiled.effects:
		var line: String = effect_line(effect)
		if not line.is_empty():
			lines.append(line)
	if lines.is_empty():
		return host.description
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


## What a stone does in the slot it is aimed at, in this item's own numbers where they exist - so a
## hover on slot 0 answers "what will this stone do to *this* item", not what the stone does in
## general.
static func describe_socket(
	host: ItemDefinition, stone: ItemDefinition, primary: bool, slot: int
) -> String:
	if stone == null:
		return ""
	var block: Dictionary = StoneEffect.block_of(stone, primary)
	var op: String = StoneEffect.op_of(stone, primary)
	if host != null and (op == StoneEffect.OP_ESCALATE or op == StoneEffect.OP_CONVERT):
		return effect_line(StoneEffect.effect_from(host, stone, slot, block))
	return describe_op(stone, primary)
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
## own constants rather than a particular item's power).
static func describe_op(stone: ItemDefinition, primary: bool) -> String:
	var block: Dictionary = StoneEffect.block_of(stone, primary)
	match StoneEffect.op_of(stone, primary):
		StoneEffect.OP_AMPLIFY:
			return _copy(KEY_OP_AMPLIFY, SOURCE_OP_AMPLIFY) % _grown_percent(ModifierKeys.number(block.get(StoneEffect.KEY_SCALE, 1.0), 1.0))
		StoneEffect.OP_ESCALATE:
			return _copy(KEY_OP_ESCALATE, SOURCE_OP_ESCALATE) % ModifierKeys.count(
				block.get(StoneEffect.KEY_CHANCE, StoneEffect.MAX_CHANCE_PERCENT)
			)
		StoneEffect.OP_CONVERT:
			return _copy(KEY_OP_CONVERT, SOURCE_OP_CONVERT) % _converted_name(block)
		StoneEffect.OP_BOOST:
			return _copy(KEY_OP_BOOST, SOURCE_OP_BOOST) % ModifierKeys.count(
				block.get(StoneEffect.KEY_PERCENT, 0)
			)
		StoneEffect.OP_ATTACH:
			return _copy(KEY_OP_ATTACH, SOURCE_OP_ATTACH) % payload_clause(
				StoneEffect.payload_from(null, block)
			)
		StoneEffect.OP_ECHO:
			return _copy(KEY_OP_ECHO, SOURCE_OP_ECHO) % [
				ModifierKeys.count(block.get(StoneEffect.KEY_PROC_CHANCE, 0)),
				ModifierKeys.count(block.get(StoneEffect.KEY_CHANCE, 0)),
			]
	return ""


## True when at least one slot holds a stone, which is what decides between an item's authored line
## and the effect its sockets actually compile to.
static func has_stone(stones: Array[ItemDefinition]) -> bool:
	for stone: ItemDefinition in stones:
		if stone != null:
			return true
	return false
#endregion

#region Private Methods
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


static func _converted_name(block: Dictionary) -> String:
	var action: String = str(block.get(StoneEffect.KEY_TO, StoneEffect.ACTION_HEAL)).strip_edges()
	if action == StoneEffect.ACTION_STATUS:
		return _copy(KEY_AS_STATUS, SOURCE_AS_STATUS)
	if action == StoneEffect.ACTION_SHIELD:
		return _copy(KEY_AS_SHIELD, SOURCE_AS_SHIELD)
	return _copy(KEY_AS_HEAL, SOURCE_AS_HEAL)


static func _grown_percent(scale: float) -> int:
	return roundi((absf(scale) - 1.0) * 100.0)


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
