class_name CombatDamagePreview
extends RefCounted
## What one skill would take off a set of targets if it resolved right now.
##
## Pure: it reads `Unit`, `SkillData`, `EffectBlock` and `GameState` and writes nothing
## back, so hovering a card can never change the deal, a shield or a status it is only
## describing (GDTest/CombatDamagePreviewTest.gd holds that).
##
## The simulation follows `GameManager._resolve_skill()`'s block order and `EffectBlock`'s
## own value maths, so a combo that strips Shield and then hits (buff_1 merged,
## boss_enemy_ult) is scored as one event: the shield break unlocks the conditional bonus
## that follows it in the same skill.
##
## A preview never promises more than the game has already paid for. A skill that draws or
## discards is scored on the hand the player is holding, and every number it reports is the
## guaranteed floor, so `is_lethal` is withheld whenever the outcome still depends on a draw.

#region Public Methods
## Simulates `skill` cast by `caster` at `card_val` onto `targets`.
## @return `{rows, is_uncertain}`: `rows` maps each Unit to its own `{unit, hp, shield,
##         hp_damage, shield_damage, total_damage, remaining_hp, remaining_shield, heal_amount,
##         shield_gain, is_true_damage, is_uncertain, is_lethal}`
static func preview(
	skill: SkillData,
	caster: Unit,
	card_val: int,
	is_merged: bool,
	state: GameState,
	targets: Array[Unit]
) -> Dictionary:
	var rows: Dictionary[Unit, Dictionary] = {}
	for target: Unit in targets:
		if target == null or target.is_dead:
			continue
		rows[target] = _row(target)
	if skill == null or caster == null or rows.is_empty():
		return _result(rows, false)

	var effects: Array[SkillEffect] = skill.get_active_effects(is_merged)
	var uncertain: bool = _is_uncertain(effects)
	var value: int = card_val
	var stored: int = 0
	for effect: SkillEffect in effects:
		var block: EffectBlock = effect as EffectBlock
		if block == null:
			continue
		var units: Array[Unit] = _affected(block, caster, state, rows)
		if units.is_empty() or not _condition_met(block, units, rows):
			continue
		var amount: int = block.compute_value_from_inputs(value, stored, state, units[0], caster)
		if block.action_type == EffectBlock.Action.ADD_BONUS:
			value += amount
			continue
		if block.action_type == EffectBlock.Action.DISCARD_CARD and block.store_resolved_value:
			stored = amount
			continue
		for unit: Unit in units:
			_resolve(block.action_type, rows[unit], amount)
	return _result(rows, uncertain)


## Simulates a card played onto `caster`: its own effective value plus the turn's bonus.
static func preview_card(
	skill: SkillData, caster: Unit, card: Card, state: GameState, targets: Array[Unit]
) -> Dictionary:
	if card == null:
		return {"rows": {}, "is_uncertain": false}
	var bonus: int = state.next_skill_bonus if state != null else 0
	var merged: bool = card.is_merged or card.is_double_merged
	return preview(skill, caster, card.get_effective_value() + bonus, merged, state, targets)


## Simulates the enemy intent `intent` against `targets` (the attacker's opponents).
static func preview_intent(
	intent: EnemyIntent, state: GameState, targets: Array[Unit]
) -> Dictionary:
	if intent == null or intent.enemy == null or intent.skill == null:
		return {"rows": {}, "is_uncertain": false}
	return preview(intent.skill, intent.enemy, intent.effective_value, intent.condition_met, state, targets)
#endregion


#region Private Methods
static func _row(unit: Unit) -> Dictionary:
	return {
		"unit": unit,
		"hp": maxi(0, unit.current_hp),
		"shield": maxi(0, unit.shield),
		"hp_damage": 0,
		"shield_damage": 0,
		"heal_amount": 0,
		"shield_gain": 0,
		"is_true_damage": false,
		"is_uncertain": false,
		"is_lethal": false,
	}


# `is_lethal` is only ever claimed on a floor that cannot move: a skill that draws,
# discards or reads the hand can still resolve lower than the hand in front of the player.
static func _result(rows: Dictionary[Unit, Dictionary], uncertain: bool) -> Dictionary:
	var out: Dictionary[Unit, Dictionary] = {}
	for unit: Unit in rows.keys():
		var row: Dictionary = rows[unit]
		row["is_uncertain"] = uncertain
		row["remaining_hp"] = maxi(0, _field_int(row, "hp"))
		row["remaining_shield"] = maxi(0, _field_int(row, "shield"))
		row["total_damage"] = _field_int(row, "hp_damage") + _field_int(row, "shield_damage")
		row["is_lethal"] = not uncertain \
			and _field_int(row, "hp") <= 0 and _field_int(row, "hp_damage") > 0
		out[unit] = row
	return {"rows": out, "is_uncertain": uncertain}


static func _is_uncertain(effects: Array[SkillEffect]) -> bool:
	for effect: SkillEffect in effects:
		var block: EffectBlock = effect as EffectBlock
		if block == null:
			continue
		if block.action_type in [EffectBlock.Action.DRAW_CARD, EffectBlock.Action.DISCARD_CARD]:
			return true
		if block.value_source in [
			EffectBlock.ValueSource.HIGHEST_CARD_IN_HAND,
			EffectBlock.ValueSource.LOWEST_CARD_IN_HAND,
			EffectBlock.ValueSource.STORED_VALUE,
		]:
			return true
	return false


# Which of the previewed units a block reaches. Every mode the game offers is answered
# from the rows the caller handed in, so a block can never be scored on a unit the player
# was not aiming at.
static func _affected(
	block: EffectBlock, caster: Unit, state: GameState, rows: Dictionary[Unit, Dictionary]
) -> Array[Unit]:
	var out: Array[Unit] = []
	match block.target_mode:
		EffectBlock.TargetMode.CASTER:
			if rows.has(caster):
				out.append(caster)
		EffectBlock.TargetMode.ALL_ENEMIES, EffectBlock.TargetMode.ALL_ALLIES:
			_append_pool(out, _side_pool(block, caster, state), rows)
		_:
			_append_pool(out, rows.keys(), rows)
	return out


static func _side_pool(block: EffectBlock, caster: Unit, state: GameState) -> Array[Unit]:
	var pool: Array[Unit] = []
	if state == null or caster == null:
		return pool
	var hostile: bool = block.target_mode == EffectBlock.TargetMode.ALL_ENEMIES
	var want_allies: bool = (not caster.is_ally) if hostile else caster.is_ally
	return state.get_living_allies() if want_allies else state.get_living_enemies()


static func _append_pool(
	out: Array[Unit], pool: Array, rows: Dictionary[Unit, Dictionary]
) -> void:
	for raw: Variant in pool:
		if not (raw is Unit):
			continue
		var unit: Unit = raw
		if rows.has(unit) and not out.has(unit):
			out.append(unit)


static func _condition_met(
	block: EffectBlock, units: Array[Unit], rows: Dictionary[Unit, Dictionary]
) -> bool:
	var met: bool = true
	match block.condition:
		EffectBlock.Condition.TARGET_NO_SHIELD:
			met = not units.is_empty() and _field_int(rows[units[0]], "shield") <= 0
	return not met if block.negate_condition else met


static func _resolve(action: EffectBlock.Action, row: Dictionary, amount: int) -> void:
	match action:
		EffectBlock.Action.DEAL_DAMAGE:
			_absorb(row, maxi(1, amount), false)
		EffectBlock.Action.DEAL_TRUE_DAMAGE:
			_absorb(row, amount, true)
		EffectBlock.Action.REDUCE_SHIELD:
			_strip(row, amount)
		EffectBlock.Action.GAIN_SHIELD:
			row["shield_gain"] = _field_int(row, "shield_gain") + maxi(0, amount)
		EffectBlock.Action.HEAL:
			row["heal_amount"] = _field_int(row, "heal_amount") + maxi(0, amount)


# Shield absorbs before HP, exactly as `Unit.take_damage()` resolves it; true damage
# skips the shield entirely, which is the one thing the overlay has to tell apart.
static func _absorb(row: Dictionary, amount: int, true_damage: bool) -> void:
	var remaining: int = maxi(0, amount)
	if true_damage:
		row["is_true_damage"] = true
	else:
		var absorbed: int = mini(_field_int(row, "shield"), remaining)
		if absorbed > 0:
			row["shield"] = _field_int(row, "shield") - absorbed
			row["shield_damage"] = _field_int(row, "shield_damage") + absorbed
			remaining -= absorbed
	var lost: int = mini(_field_int(row, "hp"), remaining)
	row["hp"] = _field_int(row, "hp") - lost
	row["hp_damage"] = _field_int(row, "hp_damage") + lost


static func _strip(row: Dictionary, amount: int) -> void:
	var removed: int = mini(_field_int(row, "shield"), maxi(0, amount))
	row["shield"] = _field_int(row, "shield") - removed
	row["shield_damage"] = _field_int(row, "shield_damage") + removed


# JSON numbers arrive as floats and a row is built by hand in the tests, so every read is
# narrowed here instead of cast at the call site.
static func _field_int(row: Dictionary, key: String) -> int:
	var raw: Variant = row.get(key, 0)
	if raw is int:
		var value: int = raw
		return value
	if raw is float:
		var float_value: float = raw
		return int(float_value)
	return 0
#endregion
