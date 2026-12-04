class_name CombatDamagePreviewTest
extends GdUnitTestSuite
## Locks the projected damage a hover shows: the shield/HP split, true damage, a strip that
## unlocks a conditional bonus later in the same skill, and the promise that a preview
## mutates nothing.
##
## `CombatDamagePreview` is pure, so every check here runs headless - no scene, no board,
## no animation.

#region Helpers
func _unit(max_hp: int = 20, is_ally: bool = true, shield: int = 0) -> Unit:
	var data: UnitData = UnitData.new()
	data.display_name = "Test Ally" if is_ally else "Normal Enemy!"
	data.max_hp = max_hp
	data.is_enemy = not is_ally
	var unit: Unit = Unit.new(data, 0)
	unit.shield = shield
	return unit


func _block(
	action: EffectBlock.Action,
	value_source: EffectBlock.ValueSource = EffectBlock.ValueSource.CARD_VALUE,
	fixed: int = 0
) -> EffectBlock:
	var block: EffectBlock = EffectBlock.new()
	block.action_type = action
	block.value_source = value_source
	block.fixed_amount = fixed
	block.target_mode = EffectBlock.TargetMode.ALL_ENEMIES
	return block


func _skill(base: Array = [], merged: Array = [],
		mode: SkillData.MergedMode = SkillData.MergedMode.AND_BASE_FIRST) -> SkillData:
	var skill: SkillData = SkillData.new()
	skill.skill_id = "fixture"
	skill.skill_name = "Fixture"
	skill.merged_mode = mode
	var base_effects: Array[SkillEffect] = []
	for block: EffectBlock in base:
		base_effects.append(block)
	var merged_effects: Array[SkillEffect] = []
	for block: EffectBlock in merged:
		merged_effects.append(block)
	skill.base_effects = base_effects
	skill.merged_effects = merged_effects
	return skill


func _state(enemies: Array) -> GameState:
	var state: GameState = GameState.new()
	var living: Array[Unit] = []
	for unit: Unit in enemies:
		living.append(unit)
	state.enemies = living
	return state


func _row(result: Dictionary, unit: Unit) -> Dictionary:
	var raw_rows: Variant = result.get("rows", {})
	if not (raw_rows is Dictionary):
		return {}
	var rows: Dictionary = raw_rows
	var raw_row: Variant = rows.get(unit, {})
	if not (raw_row is Dictionary):
		return {}
	var row: Dictionary = raw_row
	return row


func _int_of(row: Dictionary, key: String) -> int:
	var raw: Variant = row.get(key, 0)
	if raw is int:
		var value: int = raw
		return value
	if raw is float:
		var float_value: float = raw
		return int(float_value)
	return 0


func _bool_of(row: Dictionary, key: String) -> bool:
	var raw: Variant = row.get(key, false)
	if raw is bool:
		var flag: bool = raw
		return flag
	return false
#endregion


#region Direct hits & absorption
func test_a_plain_hit_takes_hp_when_there_is_no_shield() -> void:
	var enemy: Unit = _unit(20, false)
	var caster: Unit = _unit()
	var state: GameState = _state([enemy])
	var result: Dictionary = CombatDamagePreview.preview(
		_skill([_block(EffectBlock.Action.DEAL_DAMAGE)]), caster, 5, false, state, [enemy]
	)
	var row: Dictionary = _row(result, enemy)
	assert_int(_int_of(row, "hp_damage")).is_equal(5)
	assert_int(_int_of(row, "shield_damage")).is_equal(0)
	assert_int(_int_of(row, "remaining_hp")).is_equal(15)
	assert_bool(_bool_of(row, "is_lethal")).is_false()


func test_shield_absorbs_before_hp() -> void:
	var enemy: Unit = _unit(20, false, 3)
	var caster: Unit = _unit()
	var state: GameState = _state([enemy])
	var result: Dictionary = CombatDamagePreview.preview(
		_skill([_block(EffectBlock.Action.DEAL_DAMAGE)]), caster, 5, false, state, [enemy]
	)
	var row: Dictionary = _row(result, enemy)
	assert_int(_int_of(row, "shield_damage")).is_equal(3)
	assert_int(_int_of(row, "hp_damage")).is_equal(2)
	assert_int(_int_of(row, "remaining_shield")).is_equal(0)
	assert_int(_int_of(row, "total_damage")).is_equal(5)


func test_true_damage_skips_the_shield() -> void:
	var enemy: Unit = _unit(20, false, 5)
	var caster: Unit = _unit()
	var state: GameState = _state([enemy])
	var result: Dictionary = CombatDamagePreview.preview(
		_skill([_block(EffectBlock.Action.DEAL_TRUE_DAMAGE)]), caster, 4, false, state, [enemy]
	)
	var row: Dictionary = _row(result, enemy)
	assert_int(_int_of(row, "shield_damage")).is_equal(0)
	assert_int(_int_of(row, "hp_damage")).is_equal(4)
	assert_int(_int_of(row, "remaining_shield")).is_equal(5)
	assert_bool(_bool_of(row, "is_true_damage")).is_true()
#endregion


#region Lethal
func test_a_lethal_hit_is_reported_as_lethal() -> void:
	var enemy: Unit = _unit(4, false)
	var caster: Unit = _unit()
	var state: GameState = _state([enemy])
	var result: Dictionary = CombatDamagePreview.preview(
		_skill([_block(EffectBlock.Action.DEAL_DAMAGE)]), caster, 6, false, state, [enemy]
	)
	var row: Dictionary = _row(result, enemy)
	assert_int(_int_of(row, "remaining_hp")).is_equal(0)
	assert_bool(_bool_of(row, "is_lethal")).is_true()


func test_a_skill_that_draws_never_claims_a_kill() -> void:
	var enemy: Unit = _unit(4, false)
	var caster: Unit = _unit()
	var state: GameState = _state([enemy])
	var result: Dictionary = CombatDamagePreview.preview(
		_skill([_block(EffectBlock.Action.DRAW_CARD), _block(EffectBlock.Action.DEAL_DAMAGE)]),
		caster, 6, false, state, [enemy]
	)
	var row: Dictionary = _row(result, enemy)
	assert_bool(_bool_of(result, "is_uncertain")).is_true()
	assert_bool(_bool_of(row, "is_uncertain")).is_true()
	assert_bool(_bool_of(row, "is_lethal")).is_false()
#endregion


#region Effect order
## The read behind a merged buff_1 / boss_enemy_ult: the strip runs first, so the shield is
## already gone when the conditional hit behind it resolves.
func test_a_strip_then_hit_unlocks_the_conditional_bonus() -> void:
	var enemy: Unit = _unit(20, false, 3)
	var caster: Unit = _unit()
	var state: GameState = _state([enemy])
	var hit: EffectBlock = _block(EffectBlock.Action.DEAL_DAMAGE)
	hit.condition = EffectBlock.Condition.TARGET_NO_SHIELD
	var result: Dictionary = CombatDamagePreview.preview(
		_skill(
			[_block(EffectBlock.Action.REDUCE_SHIELD, EffectBlock.ValueSource.FIXED, 3)],
			[hit]
		),
		caster, 5, true, state, [enemy]
	)
	var row: Dictionary = _row(result, enemy)
	assert_int(_int_of(row, "shield_damage")).is_equal(3)
	assert_int(_int_of(row, "hp_damage")).is_equal(5)


func test_the_same_combo_skips_the_hit_when_the_shield_survives() -> void:
	var enemy: Unit = _unit(20, false, 9)
	var caster: Unit = _unit()
	var state: GameState = _state([enemy])
	var hit: EffectBlock = _block(EffectBlock.Action.DEAL_DAMAGE)
	hit.condition = EffectBlock.Condition.TARGET_NO_SHIELD
	var result: Dictionary = CombatDamagePreview.preview(
		_skill(
			[_block(EffectBlock.Action.REDUCE_SHIELD, EffectBlock.ValueSource.FIXED, 3)],
			[hit]
		),
		caster, 5, true, state, [enemy]
	)
	var row: Dictionary = _row(result, enemy)
	assert_int(_int_of(row, "hp_damage")).is_equal(0)
	assert_int(_int_of(row, "remaining_shield")).is_equal(6)
#endregion


#region Purity & card reads
func test_the_preview_never_mutates_the_board() -> void:
	var enemy: Unit = _unit(20, false, 4)
	var caster: Unit = _unit()
	var state: GameState = _state([enemy])
	state.hand = [Card.new(7), Card.new(2)]
	var result: Dictionary = CombatDamagePreview.preview(
		_skill([_block(EffectBlock.Action.DEAL_DAMAGE)]), caster, 5, false, state, [enemy]
	)

	assert_bool(result.is_empty()).is_false()
	assert_int(enemy.current_hp).is_equal(20)
	assert_int(enemy.shield).is_equal(4)
	assert_int(state.hand.size()).is_equal(2)


func test_a_card_preview_adds_the_turn_bonus() -> void:
	var enemy: Unit = _unit(20, false)
	var caster: Unit = _unit()
	var state: GameState = _state([enemy])
	state.next_skill_bonus = 2
	var card: Card = Card.new(3)

	var result: Dictionary = CombatDamagePreview.preview_card(
		_skill([_block(EffectBlock.Action.DEAL_DAMAGE)]), caster, card, state, [enemy]
	)
	var row: Dictionary = _row(result, enemy)
	assert_int(_int_of(row, "hp_damage")).is_equal(5)
#endregion


#region Gains
func test_shield_gain_and_heal_are_reported() -> void:
	var ally: Unit = _unit(20, true)
	ally.current_hp = 10
	var caster: Unit = _unit()
	var state: GameState = _state([ally])
	var result: Dictionary = CombatDamagePreview.preview(
		_skill([
			_block(EffectBlock.Action.GAIN_SHIELD, EffectBlock.ValueSource.FIXED, 3),
			_block(EffectBlock.Action.HEAL, EffectBlock.ValueSource.FIXED, 4),
		]),
		caster, 0, false, state, [ally]
	)
	var row: Dictionary = _row(result, ally)
	assert_int(_int_of(row, "shield_gain")).is_equal(3)
	assert_int(_int_of(row, "heal_amount")).is_equal(4)
	assert_int(_int_of(row, "hp_damage")).is_equal(0)
#endregion
