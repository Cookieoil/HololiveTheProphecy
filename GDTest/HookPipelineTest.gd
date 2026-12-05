class_name HookPipelineTest
extends GdUnitTestSuite
## Locks the modifier pipeline in `Core/Hooks/`: the number it has to return unchanged when
## nothing is installed, the three-pass order, the deterministic sort behind it, and the two
## modifier types a status and a unit's value modifier reach combat through.
##
## The fixtures below double as the recipe for a modifier: extend `CombatModifier`, override the
## stage you care about, and the pipeline calls you.

#region Fixtures
class FlatItem extends CombatModifier:
	var amount: int = 0

	func _init(p_amount: int = 0, p_id: String = "item:flat") -> void:
		source_id = p_id
		source_kind = CombatModifier.SourceKind.ITEM
		amount = p_amount

	func layer() -> int:
		return CombatModifier.LAYER_ITEM

	func modify_flat(query: ModifierQuery) -> void:
		if query.kind == ModifierQuery.DAMAGE:
			query.add_flat(source_id, amount)


class CardValueItem extends CombatModifier:
	var amount: int = 0

	func _init(p_amount: int = 0) -> void:
		source_id = "item:card_value"
		source_kind = CombatModifier.SourceKind.ITEM
		amount = p_amount

	func layer() -> int:
		return CombatModifier.LAYER_ITEM

	func modify_flat(query: ModifierQuery) -> void:
		if query.kind == ModifierQuery.CARD_VALUE:
			query.add_flat(source_id, amount)


class ScaleItem extends CombatModifier:
	var factor: float = 1.0

	func _init(p_factor: float = 1.0, p_id: String = "item:scale") -> void:
		source_id = p_id
		source_kind = CombatModifier.SourceKind.ITEM
		factor = p_factor

	func layer() -> int:
		return CombatModifier.LAYER_ITEM

	func modify_multiplier(query: ModifierQuery) -> void:
		if query.kind == ModifierQuery.DAMAGE:
			query.add_multiplier(source_id, factor)


class CapItem extends CombatModifier:
	var cap: int = -1

	func _init(p_cap: int = -1) -> void:
		source_id = "item:cap"
		source_kind = CombatModifier.SourceKind.ITEM
		cap = p_cap

	func layer() -> int:
		return CombatModifier.LAYER_ITEM

	func modify_final(query: ModifierQuery) -> void:
		if query.kind == ModifierQuery.DAMAGE:
			query.apply_cap(source_id, cap)


class OrderProbe extends CombatModifier:
	var label: String = ""
	var trail: Array[String] = []

	func _init(p_label: String, p_kind: int, p_priority: int, p_trail: Array[String]) -> void:
		label = p_label
		source_kind = p_kind
		priority = p_priority
		source_id = "probe:%s" % p_label
		trail = p_trail

	func layer() -> int:
		match source_kind:
			CombatModifier.SourceKind.CARD:
				return CombatModifier.LAYER_CARD
			CombatModifier.SourceKind.TURN_BUFF:
				return CombatModifier.LAYER_TURN_BUFF
		return CombatModifier.LAYER_ITEM

	func modify_flat(query: ModifierQuery) -> void:
		if query.kind == ModifierQuery.DAMAGE:
			trail.append(label)


class RecursiveItem extends CombatModifier:
	var calls: int = 0

	func _init() -> void:
		source_id = "item:recursive"
		source_kind = CombatModifier.SourceKind.ITEM

	func layer() -> int:
		return CombatModifier.LAYER_ITEM

	func on_hook(event: HookEvent) -> void:
		calls += 1
		event.state.dispatch_hook(HookEvent.on_round_end(event.state))


class KillerItem extends CombatModifier:
	var seen: int = 0
	var victim: Unit = null

	func _init(p_victim: Unit) -> void:
		source_id = "item:killer"
		source_kind = CombatModifier.SourceKind.ITEM
		victim = p_victim

	func layer() -> int:
		return CombatModifier.LAYER_ITEM

	func on_hook(event: HookEvent) -> void:
		seen += 1
		event.note(source_id, "killer saw %s" % event.hook_id)
		if victim != null:
			victim.take_damage(999)


class WitnessItem extends CombatModifier:
	var seen: int = 0

	func _init() -> void:
		source_id = "item:witness"
		source_kind = CombatModifier.SourceKind.ITEM

	func layer() -> int:
		return CombatModifier.LAYER_ITEM

	func on_hook(_event: HookEvent) -> void:
		seen += 1
#endregion

#region Helpers
func _unit(unit_id: String, is_ally: bool = true, slot: int = 0, max_hp: int = 20) -> Unit:
	var data: UnitData = UnitData.new()
	data.unit_id = unit_id
	data.display_name = unit_id
	data.is_enemy = not is_ally
	data.max_hp = max_hp
	data.max_moxie = 20
	return Unit.new(data, slot)


func _board(flag_on: bool = true) -> GameState:
	var state: GameState = GameState.new()
	if flag_on:
		state.flags = {HookPipeline.FLAG: true}
	return state


func _damage_block(amount: int) -> EffectBlock:
	var block: EffectBlock = EffectBlock.new()
	block.action_type = EffectBlock.Action.DEAL_DAMAGE
	block.target_mode = EffectBlock.TargetMode.ALL_ENEMIES
	block.value_source = EffectBlock.ValueSource.FIXED
	block.fixed_amount = amount
	return block
#endregion

#region The identity the pipeline has to be
func test_with_nothing_installed_every_number_comes_back_unchanged() -> void:
	var state: GameState = _board()
	var kinds: Array[StringName] = [
		ModifierQuery.DAMAGE, ModifierQuery.TRUE_DAMAGE, ModifierQuery.SHIELD,
		ModifierQuery.HEAL, ModifierQuery.MOXIE, ModifierQuery.DRAW_COUNT,
		ModifierQuery.CARD_VALUE, ModifierQuery.DICE_VALUE,
	]
	for kind: StringName in kinds:
		assert_int(state.modified_value(kind, 7)).is_equal(7)


func test_the_flag_off_path_is_the_number_it_shipped_with() -> void:
	var state: GameState = _board(false)
	state.modifiers.append(FlatItem.new(3))
	assert_int(state.modified_value(ModifierQuery.DAMAGE, 5)).is_equal(5)
	assert_int(state.dispatch_hook(HookEvent.on_round_end(state)).size()).is_equal(0)


func test_an_unknown_kind_round_trips() -> void:
	var state: GameState = _board()
	assert_int(state.modified_value(&"not_a_kind", 4)).is_equal(4)
#endregion

#region The three passes
func test_flat_runs_before_multipliers_and_a_cap_runs_last() -> void:
	var state: GameState = _board()
	state.modifiers.append(FlatItem.new(3))
	state.modifiers.append(ScaleItem.new(2.0))
	assert_int(state.modified_value(ModifierQuery.DAMAGE, 5)).is_equal(16)

	state.modifiers.append(CapItem.new(10))
	assert_int(state.modified_value(ModifierQuery.DAMAGE, 5)).is_equal(10)


func test_multipliers_stack_by_compounding() -> void:
	var state: GameState = _board()
	state.modifiers.append(ScaleItem.new(1.5, "item:a"))
	state.modifiers.append(ScaleItem.new(1.5, "item:b"))
	assert_int(state.modified_value(ModifierQuery.DAMAGE, 4)).is_equal(9)


func test_a_card_value_and_a_die_never_resolve_to_zero() -> void:
	var state: GameState = _board()
	assert_int(state.modified_value(ModifierQuery.CARD_VALUE, 0)).is_equal(1)
	assert_int(state.modified_value(ModifierQuery.DICE_VALUE, 0)).is_equal(1)
	assert_int(state.modified_value(ModifierQuery.DAMAGE, 0)).is_equal(0)


func test_the_trace_names_what_changed_the_number() -> void:
	var state: GameState = _board()
	state.modifiers.append(FlatItem.new(3))
	var query: ModifierQuery = ModifierQuery.new(ModifierQuery.DAMAGE, 5, state)
	state.hooks.evaluate(query)

	assert_int(query.final_value).is_equal(8)
	assert_bool(query.changed()).is_true()
	assert_int(query.trace.size()).is_equal(1)
	assert_str(str(query.trace[0]["source"])).is_equal("item:flat")
	assert_str(str(query.trace[0]["stage"])).is_equal(ModifierQuery.STAGE_FLAT)

	var untouched: ModifierQuery = ModifierQuery.new(ModifierQuery.SHIELD, 5, state)
	state.hooks.evaluate(untouched)
	assert_bool(untouched.changed()).is_false()
#endregion


#region Deterministic order
func test_modifiers_run_in_layer_order() -> void:
	var state: GameState = _board()
	var trail: Array[String] = []
	state.allies.append(_unit("ally"))
	state.modifiers.append(OrderProbe.new("item", CombatModifier.SourceKind.ITEM, 0, trail))
	state.modifiers.append(OrderProbe.new("buff", CombatModifier.SourceKind.TURN_BUFF, 0, trail))
	state.modifiers.append(OrderProbe.new("card", CombatModifier.SourceKind.CARD, 0, trail))

	state.modified_value(ModifierQuery.DAMAGE, 5)
	assert_array(trail).is_equal(["card", "buff", "item"])


func test_priority_breaks_a_tie_inside_one_layer() -> void:
	var state: GameState = _board()
	var trail: Array[String] = []
	state.modifiers.append(OrderProbe.new("late", CombatModifier.SourceKind.ITEM, 5, trail))
	state.modifiers.append(OrderProbe.new("early", CombatModifier.SourceKind.ITEM, -5, trail))

	state.modified_value(ModifierQuery.DAMAGE, 1)
	assert_array(trail).is_equal(["early", "late"])
#endregion

#region Statuses as modifiers
func test_a_status_definition_can_change_damage_taken() -> void:
	var state: GameState = _board()
	var attacker: Unit = _unit("attacker")
	var defender: Unit = _unit("defender", false)
	defender.apply_status("frail", 1)
	var adapter: StatusModifierAdapter = StatusModifierAdapter.new(
		defender, {"frail": {"damage_taken_multiplier": 1.5}}
	)

	var query: ModifierQuery = ModifierQuery.new(ModifierQuery.DAMAGE, 10, state)
	query.source = attacker
	query.target = defender
	adapter.modify_multiplier(query)
	assert_int(query.resolve()).is_equal(15)


func test_scale_per_stack_counts_the_stacks() -> void:
	var state: GameState = _board()
	var attacker: Unit = _unit("attacker")
	attacker.apply_status("might", 3)
	var adapter: StatusModifierAdapter = StatusModifierAdapter.new(
		attacker, {"might": {"damage_dealt_flat": 2, "scale_per_stack": true}}
	)

	var query: ModifierQuery = ModifierQuery.new(ModifierQuery.DAMAGE, 10, state)
	query.source = attacker
	adapter.modify_flat(query)
	assert_int(query.resolve()).is_equal(16)


func test_a_zero_multiplier_is_an_immunity_not_a_no_op() -> void:
	var state: GameState = _board()
	var attacker: Unit = _unit("attacker")
	var defender: Unit = _unit("defender", false)
	defender.apply_status("immune", 1)
	var adapter: StatusModifierAdapter = StatusModifierAdapter.new(
		defender, {"immune": {"damage_taken_multiplier": 0.0}}
	)

	var query: ModifierQuery = ModifierQuery.new(ModifierQuery.DAMAGE, 10, state)
	query.source = attacker
	query.target = defender
	adapter.modify_multiplier(query)
	assert_int(query.resolve()).is_equal(0)


func test_a_shipped_status_changes_no_number() -> void:
	var state: GameState = _board()
	var attacker: Unit = _unit("attacker")
	var defender: Unit = _unit("defender", false)
	state.allies.append(attacker)
	state.enemies.append(defender)
	defender.apply_status("gloom", 4)
	defender.apply_status("regeneration", 2)

	assert_int(state.modified_value(ModifierQuery.DAMAGE, 9, attacker, defender)).is_equal(9)
#endregion

#region A unit's value modifier feeds the dice
func test_a_value_modifier_reaches_the_enemy_intent() -> void:
	var state: GameState = _board()
	var enemy: Unit = _unit("enemy", false)
	state.enemies.append(enemy)
	enemy.apply_value_modifier(-3)

	assert_int(EnemyIntent.new(enemy, 5, state).effective_value).is_equal(2)


func test_the_intent_keeps_its_legacy_number_without_a_run_state() -> void:
	var enemy: Unit = _unit("enemy", false)
	enemy.apply_value_modifier(-3)
	assert_int(EnemyIntent.new(enemy, 5).effective_value).is_equal(2)


func test_a_roll_never_resolves_below_one() -> void:
	var state: GameState = _board()
	var enemy: Unit = _unit("enemy", false)
	state.enemies.append(enemy)
	enemy.apply_value_modifier(-9)
	assert_int(EnemyIntent.new(enemy, 3, state).effective_value).is_equal(1)
#endregion


#region The reactive half
func test_observers_are_snapshotted_so_a_death_cannot_disturb_them() -> void:
	var state: GameState = _board()
	var victim: Unit = _unit("victim", false, 0, 5)
	state.enemies.append(victim)
	var killer: KillerItem = KillerItem.new(victim)
	var witness: WitnessItem = WitnessItem.new()
	state.modifiers.append(killer)
	state.modifiers.append(witness)

	var records: Array[Dictionary] = state.dispatch_hook(HookEvent.on_round_end(state))
	assert_int(killer.seen).is_equal(1)
	assert_int(witness.seen).is_equal(1)
	assert_bool(victim.is_dead).is_true()
	assert_int(records.size()).is_equal(1)
	assert_str(str(records[0]["text"])).is_equal("killer saw round_end")


func test_a_hook_chain_is_bounded() -> void:
	var state: GameState = _board()
	var recursion: RecursiveItem = RecursiveItem.new()
	state.modifiers.append(recursion)

	state.dispatch_hook(HookEvent.on_round_end(state))
	assert_int(recursion.calls).is_equal(HookPipeline.MAX_DEPTH)


func test_the_hook_payload_matches_the_event() -> void:
	var state: GameState = _board()
	var ally: Unit = _unit("ally")
	var card: Card = Card.new(5)

	var played: HookEvent = HookEvent.on_card_played(state, card, ally)
	assert_str(str(played.hook_id)).is_equal(str(HookEvent.CARD_PLAYED))
	assert_object(played.card).is_equal(card)
	assert_object(played.source).is_equal(ally)
	assert_object(played.state).is_equal(state)

	var died: HookEvent = HookEvent.on_unit_died(state, ally, null)
	assert_str(str(died.target.data.unit_id)).is_equal("ally")
#endregion

#region End to end through a real skill effect
func test_an_item_changes_a_played_skills_damage() -> void:
	var state: GameState = _board()
	var target: Unit = _unit("target", false, 0, 30)
	state.enemies.append(target)
	state.modifiers.append(FlatItem.new(3))

	var ctx: SkillContext = SkillContext.new(_unit("caster"), null, state)
	await _damage_block(5).execute(ctx)
	# Five from the block, three from the item sitting in the run's modifiers.
	var lost: int = 30 - target.current_hp
	assert_int(lost).is_equal(8)


func test_the_same_skill_is_untouched_with_the_flag_off() -> void:
	var state: GameState = _board(false)
	var target: Unit = _unit("target", false, 0, 30)
	state.enemies.append(target)
	state.modifiers.append(FlatItem.new(3))

	var ctx: SkillContext = SkillContext.new(_unit("caster"), null, state)
	await _damage_block(5).execute(ctx)
	assert_int(target.current_hp).is_equal(25)
#endregion

#region End to end through the tooltip preview and the skill context
func _preview_board(flag_on: bool) -> Dictionary:
	var state: GameState = _board(flag_on)
	var skill: SkillData = SkillData.new()
	skill.skill_id = "preview_1"
	skill.skill_name = "Preview"
	skill.description = "Deal [Value] damage."
	var effects: Array[SkillEffect] = [_damage_block(5)]
	skill.base_effects = effects

	var data: UnitData = UnitData.new()
	data.unit_id = "caster"
	data.display_name = "Caster"
	data.max_hp = 20
	data.skill_1 = skill
	data.skill_2 = skill
	var ally: Unit = Unit.new(data, 0)
	state.allies.append(ally)
	state.enemies.append(_unit("target", false, 0, 30))
	state.modifiers.append(CardValueItem.new(2))

	return SkillPreviewFormatter.build_card_on_ally_data(ally, Card.new(5), state)


func test_a_card_value_modifier_reaches_the_tooltip_and_the_skill() -> void:
	assert_str(str(_preview_board(true).get("body", ""))).contains("]7[")

	var state: GameState = _board()
	var ally: Unit = _unit("caster")
	state.allies.append(ally)
	state.modifiers.append(CardValueItem.new(2))
	var ui: BattleSimulator.Recorder = auto_free(BattleSimulator.Recorder.new())
	var ctx: SkillContext = SkillContextFactory.build_ally_context(
		ally, Card.new(5), state, ui, TelemetryManager.new()
	)
	assert_int(ctx.card_value).is_equal(7)


func test_the_card_value_is_untouched_with_the_flag_off() -> void:
	assert_str(str(_preview_board(false).get("body", ""))).contains("]5[")

	var state: GameState = _board(false)
	var ally: Unit = _unit("caster")
	state.allies.append(ally)
	state.modifiers.append(CardValueItem.new(2))
	var ui: BattleSimulator.Recorder = auto_free(BattleSimulator.Recorder.new())
	var ctx: SkillContext = SkillContextFactory.build_ally_context(
		ally, Card.new(5), state, ui, TelemetryManager.new()
	)
	assert_int(ctx.card_value).is_equal(5)
#endregion


