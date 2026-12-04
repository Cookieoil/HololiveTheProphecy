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


#region Target scoping
## A block only ever scores units the caller handed in, so a hover can never promise
## damage onto a portrait the player was not aiming at.
func test_only_the_targets_handed_in_are_scored() -> void:
	var first: Unit = _unit(20, false)
	var second: Unit = _unit(20, false)
	var caster: Unit = _unit()
	var state: GameState = _state([first, second])
	var result: Dictionary = CombatDamagePreview.preview(
		_skill([_block(EffectBlock.Action.DEAL_DAMAGE)]), caster, 5, false, state, [first]
	)
	assert_bool(_row(result, first).is_empty()).is_false()
	assert_bool(_row(result, second).is_empty()).is_true()


## The caster-only block reaches the caster and nothing else, so a self-buff never reads
## as damage on the other side.
func test_a_caster_block_only_reaches_the_caster() -> void:
	var caster: Unit = _unit(20, true, 4)
	var enemy: Unit = _unit(20, false)
	var state: GameState = _state([enemy])
	state.allies = [caster]
	var block: EffectBlock = _block(EffectBlock.Action.GAIN_SHIELD, EffectBlock.ValueSource.FIXED, 2)
	block.target_mode = EffectBlock.TargetMode.CASTER
	var result: Dictionary = CombatDamagePreview.preview(
		_skill([block]), caster, 0, false, state, [caster, enemy]
	)
	assert_int(_int_of(_row(result, caster), "shield_gain")).is_equal(2)
	assert_int(_int_of(_row(result, enemy), "shield_gain")).is_equal(0)


## ALL_ENEMIES is read from the caster's side, so an enemy skill reaches the allies even
## though the rows were built from whichever units were passed.
func test_an_all_enemies_block_reads_the_far_side() -> void:
	var enemy: Unit = _unit(20, false)
	var ally: Unit = _unit(20, true)
	var state: GameState = _state([enemy])
	state.allies = [ally]
	var block: EffectBlock = _block(EffectBlock.Action.DEAL_DAMAGE)
	block.target_mode = EffectBlock.TargetMode.ALL_ENEMIES
	var result: Dictionary = CombatDamagePreview.preview(
		_skill([block]), enemy, 5, false, state, [enemy, ally]
	)
	assert_int(_int_of(_row(result, ally), "hp_damage")).is_equal(5)
	assert_int(_int_of(_row(result, enemy), "hp_damage")).is_equal(0)


## A dead unit or a hole in the row set is dropped instead of scored, so a hover never
## paints a bar that is already shattered.
func test_a_dead_or_missing_target_is_dropped() -> void:
	var dead: Unit = _unit(20, false)
	var living: Unit = _unit(20, false)
	dead.take_damage(20)
	var caster: Unit = _unit()
	var state: GameState = _state([dead, living])
	var result: Dictionary = CombatDamagePreview.preview(
		_skill([_block(EffectBlock.Action.DEAL_DAMAGE)]), caster, 5, false, state,
		[dead, null, living]
	)
	assert_bool(_row(result, dead).is_empty()).is_true()
	assert_int(_int_of(_row(result, living), "hp_damage")).is_equal(5)
#endregion


#region Uncertainty
# A skill that still depends on a draw is scored on the hand in front of the player, is
# marked uncertain, and can never claim a kill it has not paid for.
func _assert_uncertain(skill: SkillData, card_val: int = 6) -> void:
	var enemy: Unit = _unit(4, false)
	var caster: Unit = _unit()
	var state: GameState = _state([enemy])
	var result: Dictionary = CombatDamagePreview.preview(
		skill, caster, card_val, false, state, [enemy]
	)
	var row: Dictionary = _row(result, enemy)
	assert_bool(_bool_of(result, "is_uncertain")).is_true()
	assert_bool(_bool_of(row, "is_uncertain")).is_true()
	assert_bool(_bool_of(row, "is_lethal")).is_false()


func test_a_discard_marks_the_preview_uncertain() -> void:
	_assert_uncertain(_skill([
		_block(EffectBlock.Action.DISCARD_CARD),
		_block(EffectBlock.Action.DEAL_DAMAGE),
	]))


func test_a_highest_card_in_hand_draw_marks_the_preview_uncertain() -> void:
	var block: EffectBlock = _block(EffectBlock.Action.DEAL_DAMAGE)
	block.value_source = EffectBlock.ValueSource.HIGHEST_CARD_IN_HAND
	_assert_uncertain(_skill([block]))


func test_a_lowest_card_in_hand_draw_marks_the_preview_uncertain() -> void:
	var block: EffectBlock = _block(EffectBlock.Action.DEAL_DAMAGE)
	block.value_source = EffectBlock.ValueSource.LOWEST_CARD_IN_HAND
	_assert_uncertain(_skill([block]))


func test_a_stored_value_marks_the_preview_uncertain() -> void:
	var block: EffectBlock = _block(EffectBlock.Action.DEAL_DAMAGE)
	block.value_source = EffectBlock.ValueSource.STORED_VALUE
	_assert_uncertain(_skill([block]))


## A bonus that is paid for on the spot is not a draw, so the hit it adds to stays certain.
func test_an_added_bonus_is_scored_and_stays_certain() -> void:
	var enemy: Unit = _unit(20, false)
	var caster: Unit = _unit()
	var state: GameState = _state([enemy])
	var result: Dictionary = CombatDamagePreview.preview(
		_skill([
			_block(EffectBlock.Action.ADD_BONUS, EffectBlock.ValueSource.FIXED, 2),
			_block(EffectBlock.Action.DEAL_DAMAGE),
		]),
		caster, 4, false, state, [enemy]
	)
	var row: Dictionary = _row(result, enemy)
	assert_int(_int_of(row, "hp_damage")).is_equal(6)
	assert_bool(_bool_of(row, "is_uncertain")).is_false()
#endregion


#region Lethal edges
## Nothing that took no HP can be called lethal, however low the target already is.
func test_a_skill_that_takes_no_hp_never_claims_a_kill() -> void:
	var enemy: Unit = _unit(1, false)
	var caster: Unit = _unit()
	var state: GameState = _state([enemy])
	var result: Dictionary = CombatDamagePreview.preview(
		_skill([_block(EffectBlock.Action.HEAL, EffectBlock.ValueSource.FIXED, 3)]),
		caster, 0, false, state, [enemy]
	)
	var row: Dictionary = _row(result, enemy)
	assert_int(_int_of(row, "hp_damage")).is_equal(0)
	assert_bool(_bool_of(row, "is_lethal")).is_false()


## A strip through an empty shield takes nothing, so it can never read as a kill either.
func test_a_strip_on_an_empty_shield_takes_nothing() -> void:
	var enemy: Unit = _unit(1, false)
	var caster: Unit = _unit()
	var state: GameState = _state([enemy])
	var result: Dictionary = CombatDamagePreview.preview(
		_skill([_block(EffectBlock.Action.REDUCE_SHIELD, EffectBlock.ValueSource.FIXED, 5)]),
		caster, 0, false, state, [enemy]
	)
	var row: Dictionary = _row(result, enemy)
	assert_int(_int_of(row, "total_damage")).is_equal(0)
	assert_bool(_bool_of(row, "is_lethal")).is_false()
#endregion


#region Parity with the Unit
## The projection has to agree with the board, so the same numbers are run through `Unit`
## itself: a preview that drifts from what a hit really does is worse than none.
func test_a_plain_hit_matches_what_the_unit_really_loses() -> void:
	var enemy: Unit = _unit(20, false)
	var caster: Unit = _unit()
	var state: GameState = _state([enemy])
	var row: Dictionary = _row(CombatDamagePreview.preview(
		_skill([_block(EffectBlock.Action.DEAL_DAMAGE)]), caster, 6, false, state, [enemy]
	), enemy)

	var hp_before: int = enemy.current_hp
	var lost: int = enemy.take_damage(6)
	assert_int(_int_of(row, "hp_damage")).is_equal(lost)
	assert_int(_int_of(row, "remaining_hp")).is_equal(enemy.current_hp)
	assert_int(hp_before - enemy.current_hp).is_equal(lost)


## Shield soaks first in the projection exactly as it does on the board, and what is left
## over is the only HP the bar should promise.
func test_absorption_matches_what_the_unit_really_loses() -> void:
	var enemy: Unit = _unit(20, false, 4)
	var caster: Unit = _unit()
	var state: GameState = _state([enemy])
	var row: Dictionary = _row(CombatDamagePreview.preview(
		_skill([_block(EffectBlock.Action.DEAL_DAMAGE)]), caster, 6, false, state, [enemy]
	), enemy)

	var lost: int = enemy.take_damage(6)
	assert_int(_int_of(row, "shield_damage")).is_equal(4)
	assert_int(_int_of(row, "hp_damage")).is_equal(lost)
	assert_int(_int_of(row, "remaining_shield")).is_equal(enemy.shield)
	assert_int(enemy.shield).is_equal(0)


## True damage leaves the shield standing and takes the whole amount off HP, in the
## projection and on the board.
func test_true_damage_matches_what_the_unit_really_loses() -> void:
	var enemy: Unit = _unit(20, false, 5)
	var caster: Unit = _unit()
	var state: GameState = _state([enemy])
	var row: Dictionary = _row(CombatDamagePreview.preview(
		_skill([_block(EffectBlock.Action.DEAL_TRUE_DAMAGE)]), caster, 4, false, state, [enemy]
	), enemy)

	var lost: int = enemy.deal_true_damage(4)
	assert_int(_int_of(row, "hp_damage")).is_equal(lost)
	assert_int(_int_of(row, "shield_damage")).is_equal(0)
	assert_int(_int_of(row, "remaining_shield")).is_equal(5)
	assert_int(enemy.shield).is_equal(5)
#endregion


#region Enemy intents
## An enemy's intent is scored on the half its roll actually fires: an odd roll plays skill
## 1, whatever skill 2 would have done.
func test_an_intent_plays_the_skill_its_roll_selects() -> void:
	var enemy: Unit = _unit(20, false)
	enemy.value_modifier = 2
	enemy.data.skill_1 = _skill([_block(EffectBlock.Action.DEAL_DAMAGE)])
	enemy.data.skill_2 = _skill([_block(EffectBlock.Action.DEAL_TRUE_DAMAGE)])
	var ally: Unit = _unit(20, true, 2)
	var state: GameState = _state([])
	state.allies = [ally]
	state.enemies = [enemy]

	# Raw 1 + 2 = 3, odd: skill 1, so the shield soaks part of the hit.
	var intent: EnemyIntent = EnemyIntent.new(enemy, 1)
	var row: Dictionary = _row(
		CombatDamagePreview.preview_intent(intent, state, [ally]), ally
	)
	assert_int(_int_of(row, "shield_damage")).is_equal(2)
	assert_int(_int_of(row, "hp_damage")).is_equal(1)


## A roll that meets the threshold fires the merged half instead, so the projection follows
## the conditional too.
func test_an_intent_that_meets_its_threshold_fires_the_merged_half() -> void:
	var skill: SkillData = _skill(
		[_block(EffectBlock.Action.DEAL_DAMAGE)],
		[_block(EffectBlock.Action.DEAL_TRUE_DAMAGE)],
		SkillData.MergedMode.OR
	)
	skill.condition_threshold = 5
	var enemy: Unit = _unit(20, false)
	enemy.data.skill_1 = skill
	enemy.data.skill_2 = skill
	var ally: Unit = _unit(20, true, 3)
	var state: GameState = _state([])
	state.allies = [ally]
	state.enemies = [enemy]

	var low: EnemyIntent = EnemyIntent.new(enemy, 3)
	assert_bool(low.condition_met).is_false()
	var low_row: Dictionary = _row(CombatDamagePreview.preview_intent(low, state, [ally]), ally)
	assert_int(_int_of(low_row, "hp_damage")).is_equal(0)
	assert_int(_int_of(low_row, "shield_damage")).is_equal(3)

	var high: EnemyIntent = EnemyIntent.new(enemy, 7)
	assert_bool(high.condition_met).is_true()
	var high_row: Dictionary = _row(CombatDamagePreview.preview_intent(high, state, [ally]), ally)
	assert_int(_int_of(high_row, "hp_damage")).is_equal(7)
	assert_bool(_bool_of(high_row, "is_true_damage")).is_true()
	assert_int(_int_of(high_row, "shield_damage")).is_equal(0)


## Nothing to preview is an empty row set, not a crash: a hover on an enemy whose skill
## slot is unset simply shows no numbers.
func test_a_missing_intent_previews_nothing() -> void:
	assert_int(_row_count(CombatDamagePreview.preview_intent(null, GameState.new(), []))).is_equal(0)

	var enemy: Unit = _unit(20, false)
	enemy.data.skill_1 = null
	var state: GameState = _state([])
	state.allies = []
	var empty: EnemyIntent = EnemyIntent.new(enemy, 1)
	assert_int(_row_count(CombatDamagePreview.preview_intent(empty, state, []))).is_equal(0)
#endregion


func _row_count(result: Dictionary) -> int:
	var raw_rows: Variant = result.get("rows", null)
	if not (raw_rows is Dictionary):
		return 0
	var rows: Dictionary = raw_rows
	return rows.size()
