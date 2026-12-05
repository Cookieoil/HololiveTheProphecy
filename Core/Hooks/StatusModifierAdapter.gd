class_name StatusModifierAdapter
extends CombatModifier
## One unit's active statuses, presented as pipeline modifiers.
##
## A status that only counts down or ticks needs nothing here - `Unit.STATUS_DEFS` already
## drives that. A status that changes a *number* declares one of the keys below in its
## definition, and every effect that resolves that number then sees it, because the effect
## asks the pipeline instead of the unit. That is what keeps a "takes 50% more damage" status
## out of `Skills/EffectBlock.gd`.
##
## Keys read from a status definition, all optional, all numbers:
## - `damage_dealt_flat` / `damage_dealt_multiplier` - damage the owner deals
## - `damage_taken_flat` / `damage_taken_multiplier` - damage the owner receives
## - `heal_multiplier` - healing the owner receives
## - `shield_flat` - shield the owner grants
## - `scale_per_stack` - true to count the status's stacks: a flat amount is multiplied by
##   the stack count and a multiplier compounds (1.5 over two stacks is 2.25)
##
## An unknown id, or a known one that declares none of these keys, changes nothing - the same
## way an unknown id ticks nothing.

#region Constants
const PREFIX_DAMAGE_DEALT: String = "damage_dealt"
const PREFIX_DAMAGE_TAKEN: String = "damage_taken"
const PREFIX_HEAL: String = "heal"
const PREFIX_SHIELD: String = "shield"
const KEY_FLAT: String = "flat"
const KEY_MULTIPLIER: String = "multiplier"
const KEY_SCALE_PER_STACK: String = "scale_per_stack"
const SIDE_SOURCE: String = "source"
const SIDE_TARGET: String = "target"
#endregion

#region Private Variables
# The definition table this adapter reads. Production passes nothing and gets
# `Unit.STATUS_DEFS`; a test injects its own, which is how a modifier-bearing status can be
# exercised without shipping a balance change.
var _defs: Dictionary = {}
#endregion

#region Lifecycle Methods
func _init(p_owner: Unit, p_defs: Dictionary = {}) -> void:
	owner = p_owner
	source_kind = CombatModifier.SourceKind.STATUS
	source_id = "status"
	_defs = p_defs if not p_defs.is_empty() else Unit.STATUS_DEFS
#endregion

#region Public Methods
## Statuses resolve after a card's own effect and before a relic, so a relic sees the number
## the status produced.
func layer() -> int:
	return LAYER_STATUS


## Adds whatever flat keys the owner's statuses declare (`damage_dealt_flat`,
## `damage_taken_flat`, `shield_flat`), scaled by the stack count where the definition asks
## for it.
func modify_flat(query: ModifierQuery) -> void:
	_apply(query, KEY_FLAT)


## Scales by whatever ratio keys the owner's statuses declare (`damage_dealt_multiplier`,
## `damage_taken_multiplier`, `heal_multiplier`), compounding when the definition counts
## stacks.
func modify_multiplier(query: ModifierQuery) -> void:
	_apply(query, KEY_MULTIPLIER)
#endregion

#region Private Methods
# Which definition prefixes a query kind reads, per side of the exchange. An attacker's status
# changes the damage it deals; a defender's changes the damage it takes.
static func _prefixes(kind: StringName) -> Dictionary:
	match kind:
		ModifierQuery.DAMAGE:
			return {SIDE_SOURCE: PREFIX_DAMAGE_DEALT, SIDE_TARGET: PREFIX_DAMAGE_TAKEN}
		ModifierQuery.TRUE_DAMAGE:
			return {SIDE_TARGET: PREFIX_DAMAGE_TAKEN}
		ModifierQuery.HEAL:
			return {SIDE_TARGET: PREFIX_HEAL}
		ModifierQuery.SHIELD:
			return {SIDE_SOURCE: PREFIX_SHIELD}
	return {}


func _apply(query: ModifierQuery, stage: String) -> void:
	if owner == null or owner.is_dead:
		return
	var prefixes: Dictionary = _prefixes(query.kind)
	for raw_side: Variant in prefixes.keys():
		var side: String = str(raw_side)
		if not _on_side(side, query):
			continue
		_apply_stage(query, stage, "%s_%s" % [str(prefixes[raw_side]), stage])


func _on_side(side: String, query: ModifierQuery) -> bool:
	if side == SIDE_SOURCE:
		return query.source == owner
	return query.target == owner


func _apply_stage(query: ModifierQuery, stage: String, key: String) -> void:
	for entry: Dictionary in _active():
		var def: Dictionary = entry.get("def", {})
		if not def.has(key):
			continue
		var amount: float = _number(def.get(key, 0))
		# A zero flat amount changes nothing, but a zero multiplier is an immunity: skipping it
		# would turn "takes no damage" into "takes full damage".
		if stage == KEY_FLAT and is_zero_approx(amount):
			continue
		var count: int = TelemetrySchema.to_int(entry.get("count", 0))
		if _flag(def, KEY_SCALE_PER_STACK) and count > 1:
			amount = pow(amount, float(count)) if stage == KEY_MULTIPLIER else amount * float(count)
		var trace_id: String = "%s:%s" % [source_id, str(entry.get("id", ""))]
		if stage == KEY_MULTIPLIER:
			query.add_multiplier(trace_id, amount)
		else:
			query.add_flat(trace_id, roundi(amount))


# The owner's statuses as `{"id": String, "def": Dictionary, "count": int}`, in id order so two
# runs stack the same statuses in the same order.
func _active() -> Array[Dictionary]:
	var active: Array[Dictionary] = []
	if owner == null:
		return active
	var ids: Array[String] = []
	for raw_id: Variant in owner.statuses.keys():
		ids.append(str(raw_id))
	ids.sort()
	for status_id: String in ids:
		var raw_def: Variant = _defs.get(status_id, {})
		if not (raw_def is Dictionary):
			continue
		var def: Dictionary = raw_def
		active.append({"id": status_id, "def": def, "count": owner.get_status_count(status_id)})
	return active


static func _number(value: Variant) -> float:
	if value is int:
		var int_value: int = value
		return float(int_value)
	if value is float:
		var float_value: float = value
		return float_value
	return 0.0


static func _flag(def: Dictionary, key: String) -> bool:
	var raw: Variant = def.get(key, false)
	if raw is bool:
		var bool_value: bool = raw
		return bool_value
	return false
#endregion
