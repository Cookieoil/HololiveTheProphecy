class_name ModifierKeys
extends RefCounted
## The keys a *definition* uses to change a combat number, and the sides of a query they bind to.
##
## Two kinds of definition speak this vocabulary: a unit's status (`Core/Hooks/StatusModifierAdapter.gd`,
## read from `Unit.STATUS_DEFS` or a skill's `apply_status`) and an item in the squad's shared bag
## (`Core/Hooks/ItemModifier.gd`, read from `res://Data/json/items.json`). They are one
## vocabulary on purpose: "takes 25% less damage" means the same thing whether the thing carrying it
## sits on a unit or in the inventory, so a designer learns one set of words and the data gate
## validates both against one allowlist.
##
## A key is `<prefix>_<stage>`. The prefix says which number it is about *and which end of the
## exchange it binds to* - `damage_dealt` the attacker, `damage_taken` the defender, `heal` the
## unit being healed, `shield` the unit granting it - and the stage says whether it adds (`_flat`)
## or scales (`_multiplier`). A definition declaring a prefix about an end the query has nobody on
## simply does not match that end, which is why an unattributed number never picks up a bonus meant
## for one side.

#region Constants
## Damage the bound side deals, and damage the bound side receives.
const PREFIX_DAMAGE_DEALT: String = "damage_dealt"
const PREFIX_DAMAGE_TAKEN: String = "damage_taken"
## Healing the bound side receives.
const PREFIX_HEAL: String = "heal"
## Shield the bound side grants.
const PREFIX_SHIELD: String = "shield"
## The stage suffixes a prefix is read with.
const KEY_FLAT: String = "flat"
const KEY_MULTIPLIER: String = "multiplier"
## A flag a definition may set to `true` to count its stacks: a flat amount is multiplied by the
## stack count and a multiplier compounds. Only a status has stacks to count.
const KEY_SCALE_PER_STACK: String = "scale_per_stack"
## The two ends of a query a prefix can bind to.
const SIDE_SOURCE: String = "source"
const SIDE_TARGET: String = "target"
## Which prefix each query kind reads, per end of the exchange. A kind with no entry here is one a
## definition cannot change, which is how `CARD_VALUE`, `DICE_VALUE`, `MOXIE` and `DRAW_COUNT` stay
## out of a status's or an item's reach.
const SIDE_PREFIXES: Dictionary = {
	ModifierQuery.DAMAGE: {SIDE_SOURCE: PREFIX_DAMAGE_DEALT, SIDE_TARGET: PREFIX_DAMAGE_TAKEN},
	ModifierQuery.TRUE_DAMAGE: {SIDE_TARGET: PREFIX_DAMAGE_TAKEN},
	ModifierQuery.HEAL: {SIDE_TARGET: PREFIX_HEAL},
	ModifierQuery.SHIELD: {SIDE_SOURCE: PREFIX_SHIELD},
}
#endregion

#region Public Methods
## The prefixes `kind` reads, as `{side: prefix}`. Empty for a kind a definition cannot reach.
static func prefixes(kind: StringName) -> Dictionary:
	return SIDE_PREFIXES.get(kind, {})


## The definition key one stage of one prefix is declared as, e.g. `damage_taken_multiplier`.
static func stage_key(prefix: String, stage: String) -> String:
	return "%s_%s" % [prefix, stage]


## Every key a definition may declare, for the data gate's allowlist. Sourced from this file so the
## gate and the two readers cannot drift apart.
static func keys() -> PackedStringArray:
	var all: PackedStringArray = PackedStringArray()
	for raw_kind: Variant in SIDE_PREFIXES:
		var sides: Dictionary = SIDE_PREFIXES[raw_kind]
		for raw_side: Variant in sides:
			var prefix: String = str(sides[raw_side])
			for stage: String in [KEY_FLAT, KEY_MULTIPLIER]:
				var key: String = stage_key(prefix, stage)
				if not all.has(key):
					all.append(key)
	all.append(KEY_SCALE_PER_STACK)
	return all


## Coerces a declared amount into a float. JSON gives a number as a float and a hand edit may leave
## a string, so both are accepted instead of failing a hit at runtime.
static func number(value: Variant, fallback: float = 0.0) -> float:
	if value is float:
		var float_value: float = value
		return float_value
	if value is int:
		var int_value: int = value
		return float(int_value)
	if value is String:
		var text: String = value
		if text.is_valid_float():
			return text.to_float()
	return fallback


## Coerces a declared amount into a whole number, using the same rules as `number`. A dictionary
## lookup hands back a `Variant`, and `int(variant)` is a compile error under the project's
## `unsafe_call_argument` setting, so every count goes through here.
static func count(value: Variant, fallback: int = 0) -> int:
	return roundi(number(value, float(fallback)))
#endregion
