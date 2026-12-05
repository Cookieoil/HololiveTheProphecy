class_name UnitValueModifier
extends CombatModifier
## One unit's `value_modifier` field, presented as a pipeline modifier.
##
## The field is what a debuff effect writes (`EffectBlock`'s `apply_modifier`) and what the
## dice read. It lives on the unit rather than in the status dictionary, so it is not a
## status and needs no status definition - this class is the adapter that lets it reach the
## pipeline like everything else, and lets the enemy intent preview resolve the same roll the
## enemy will.

#region Lifecycle Methods
func _init(p_owner: Unit) -> void:
	owner = p_owner
	source_kind = CombatModifier.SourceKind.PASSIVE
	source_id = "unit:%s" % p_owner.data.unit_id
#endregion

#region Public Methods
## Resolves in the passive band: after a card's own effect and after a status, before a turn
## buff or a relic.
func layer() -> int:
	return LAYER_PASSIVE


## Only the owner's own roll. A `value_modifier` on a unit says nothing about anybody
## else's dice, and a card's value is the card's, not the caster's.
func modify_flat(query: ModifierQuery) -> void:
	if owner == null or owner.is_dead:
		return
	if query.kind != ModifierQuery.DICE_VALUE:
		return
	if query.source != owner:
		return
	query.add_flat(source_id, owner.value_modifier)
#endregion
