class_name SkillCameraTargetsTest
extends GdUnitTestSuite
## Locks what a camera cue is handed after a skill resolves (Skills/SkillContext.gd,
## Skills/EffectBlock.gd): the units the skill reached, not whatever the last block in its
## `effects` array happened to point at.
##
## The `targets` cache is a logic channel - a trailing `caster` shield overwrites it on
## purpose, and a later `cached` block has to see that overwrite. The camera cannot read it
## for the same reason: `striker_2` deals damage and then shields itself, so a shot reading
## the cache frames the caster instead of the enemy it just hit.

#region Helpers
func _make_unit(display_name: String, is_enemy: bool) -> Unit:
	var data: UnitData = UnitData.new()
	data.display_name = display_name
	data.max_hp = 20
	data.max_moxie = 20
	data.is_enemy = is_enemy
	return Unit.new(data)


# A block aimed at a fixed answer, so a pick can be driven without a prompt or a card.
func _pick_block(action: EffectBlock.Action, value: int) -> EffectBlock:
	var block: EffectBlock = EffectBlock.new()
	block.action_type = action
	block.target_mode = EffectBlock.TargetMode.PICK_N_ENEMY
	block.target_count = 1
	block.value_source = EffectBlock.ValueSource.FIXED
	block.fixed_amount = value
	return block


func _caster_block(action: EffectBlock.Action, value: int) -> EffectBlock:
	var block: EffectBlock = EffectBlock.new()
	block.action_type = action
	block.target_mode = EffectBlock.TargetMode.CASTER
	block.value_source = EffectBlock.ValueSource.FIXED
	block.fixed_amount = value
	return block


func _cached_block(action: EffectBlock.Action, value: int) -> EffectBlock:
	var block: EffectBlock = EffectBlock.new()
	block.action_type = action
	block.target_mode = EffectBlock.TargetMode.CACHED
	block.value_source = EffectBlock.ValueSource.FIXED
	block.fixed_amount = value
	return block


# A context whose pick answers with `picked` and whose log is swallowed.
func _make_context(caster: Unit, picked: Array[Unit]) -> SkillContext:
	var ctx: SkillContext = SkillContext.new(caster, null, GameState.new())
	ctx.pick_n_target = func(_count: int, _filter: Callable) -> Array[Unit]:
		return picked
	ctx.log_message = func(_message: String) -> void:
		pass
	return ctx
#endregion


#region What the camera is handed
## The shape of a real card: the hit lands on an enemy, then the caster gains Shield. The
## cache says "caster" by then - which a `cached` block after it depends on - while the
## camera has to be handed the enemy the shot is meant to frame.
func test_a_self_shield_after_a_hit_leaves_the_camera_on_what_it_hit() -> void:
	var ally: Unit = _make_unit("Caster", false)
	var enemy: Unit = _make_unit("Target", true)
	var picked: Array[Unit] = [enemy]
	var ctx: SkillContext = _make_context(ally, picked)

	await _pick_block(EffectBlock.Action.DEAL_DAMAGE, 5).execute(ctx)
	await _caster_block(EffectBlock.Action.GAIN_SHIELD, 2).execute(ctx)

	assert_int(ctx.targets.size()).is_equal(1)
	assert_bool(ctx.targets[0] == ally).is_true()
	assert_int(ctx.camera_focus().size()).is_equal(1)
	assert_bool(ctx.camera_focus()[0] == enemy).is_true()


## A skill that only runs a `cached` block names nothing of its own, so the camera falls back
## to the cache the earlier block left rather than to an empty list.
func test_a_skill_with_no_pick_of_its_own_still_hands_the_camera_its_target() -> void:
	var ally: Unit = _make_unit("Caster", false)
	var enemy: Unit = _make_unit("Target", true)
	var picked: Array[Unit] = [enemy]
	var ctx: SkillContext = _make_context(ally, picked)

	await _pick_block(EffectBlock.Action.DEAL_DAMAGE, 5).execute(ctx)
	await _cached_block(EffectBlock.Action.APPLY_MODIFIER, 1).execute(ctx)

	assert_int(ctx.camera_focus().size()).is_equal(1)
	assert_bool(ctx.camera_focus()[0] == enemy).is_true()


## A skill that reaches a whole side hands the camera that side, so an area cut frames the row
## the numbers actually landed on.
func test_an_area_skill_hands_the_camera_the_side_it_reached() -> void:
	var ally: Unit = _make_unit("Caster", false)
	var first: Unit = _make_unit("One", true)
	var second: Unit = _make_unit("Two", true)
	var state: GameState = GameState.new()
	var enemies: Array[Unit] = [first, second]
	state.enemies = enemies
	var block: EffectBlock = EffectBlock.new()
	block.action_type = EffectBlock.Action.DEAL_DAMAGE
	block.target_mode = EffectBlock.TargetMode.ALL_ENEMIES
	block.value_source = EffectBlock.ValueSource.FIXED
	block.fixed_amount = 3
	var ctx: SkillContext = SkillContext.new(ally, null, state)
	ctx.log_message = func(_message: String) -> void:
		pass

	await block.execute(ctx)

	assert_int(ctx.camera_focus().size()).is_equal(2)
	assert_bool(ctx.camera_focus()[0] == first).is_true()
	assert_bool(ctx.camera_focus()[1] == second).is_true()
#endregion
