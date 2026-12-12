class_name EnemyIntent
extends RefCounted
## Pre-rolled intent for one enemy this turn.
## Created when the turn's intents are rolled (`_begin_turn`), resolved during the enemy phase.
##
## The roll is resolved through the modifier pipeline, so a status or an item that changes a
## die changes both what the enemy will do and what its tooltip promises. An intent built
## without a run state - a bare one in a test - keeps the arithmetic it has always had, so the
## class still stands on its own.

var enemy: Unit
var raw_dice_value: int          ## The unmodified roll
var effective_value: int         ## After the modifiers applied
var skill: SkillData             ## skill_1 or skill_2 based on odd/even
var condition_met: bool          ## effective_value >= skill.condition_threshold
## The run this intent belongs to, so its roll can resolve through the modifier pipeline.
## Null is allowed: the arithmetic below is then the legacy one.
var state: GameState = null

func _init(p_enemy: Unit, p_dice: int, p_state: GameState = null) -> void:
	enemy = p_enemy
	raw_dice_value = p_dice
	state = p_state
	recalculate()

func recalculate() -> void:
	effective_value = _modified(ModifierQuery.DICE_VALUE, raw_dice_value)
	skill = enemy.data.skill_1 if effective_value % 2 == 1 else enemy.data.skill_2
	condition_met = skill != null and skill.condition_threshold > 0 and effective_value >= skill.condition_threshold

## The Moxie this roll will charge - the number a preview adds to the gauge and the turn loop
## adds to it, so "fills the gauge" and "fires the Ultimate" cannot disagree.
func moxie_gain() -> int:
	if enemy == null:
		return 0
	return _modified(ModifierQuery.MOXIE, effective_value)

func will_trigger_ultimate() -> bool:
	return enemy != null \
		and not enemy.is_dead \
		and enemy.data.ultimate != null \
		and (enemy.moxie + moxie_gain()) >= enemy.max_moxie

func _to_string() -> String:
	var skill_label := "Skill1(odd)" if effective_value % 2 == 1 else "Skill2(even)"
	var cond := " [COND MET]" if condition_met else ""
	var ult := " [ULT READY]" if will_trigger_ultimate() else ""
	return "%s rolls %d (eff:%d) → %s%s%s" % [
		enemy.data.display_name, raw_dice_value, effective_value, skill_label, cond, ult
	]

# The pipeline arm and the control arm, side by side. `value_modifier` is a pipeline modifier
# (Core/Hooks/UnitValueModifier.gd), so the control arm has to spell out what it does.
func _modified(kind: StringName, base: int) -> int:
	if state != null and state.hook_active():
		return state.modified_value(kind, base, enemy, enemy, null)
	if kind == ModifierQuery.DICE_VALUE:
		return maxi(1, base + enemy.value_modifier)
	return base
