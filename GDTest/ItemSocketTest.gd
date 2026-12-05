class_name ItemSocketTest
extends GdUnitTestSuite
## Locks the stone sockets in `Core/Inventory/`: the slots a finished item carries, the primary
## stone that replaces its numbers and the later stones that add to them, the way a socketed stone
## leaves the tray without becoming a free component, and the two things a socketed stone does in
## combat - a round-start payout and an on-hit proc that banks max Health up to its cap.

#region Fixtures
# A six-item catalogue: a component, an item built from it, an item built from *that* (so a craft
# can be shown to hand a carried stone back), and four stones covering every mechanic.
func _catalogue() -> Dictionary:
	var catalogue: Dictionary = {}
	catalogue["shard"] = ItemDefinition.from_data("shard", {
		"display_name": "Shard", "description": "d", "tier": ItemDefinition.TIER_COMPONENT,
		"shape": ["X"], "damage_dealt_flat": 1,
	})
	catalogue["badge"] = ItemDefinition.from_data("badge", {
		"display_name": "Badge", "description": "d", "tier": ItemDefinition.TIER_FINISHED,
		"shape": ["X"], "recipe": ["shard"], "stone_slots": 1, "damage_dealt_flat": 2,
	})
	catalogue["blade"] = ItemDefinition.from_data("blade", {
		"display_name": "Blade", "description": "d", "tier": ItemDefinition.TIER_FINISHED,
		"shape": ["XX"], "recipe": ["badge"], "stone_slots": 2, "damage_dealt_flat": 6,
	})
	catalogue["plus_stone"] = ItemDefinition.from_data("plus_stone", {
		"display_name": "Plus", "description": "d", "tier": ItemDefinition.TIER_STONE,
		"shape": ["X"], "damage_dealt_flat": 1,
		"stone_effect": {
			"primary": {"kind": StoneEffect.KIND_MODIFIER, "damage_dealt_flat": 3},
			"secondary": {"kind": StoneEffect.KIND_MODIFIER, "damage_dealt_flat": 1},
		},
	})
	catalogue["regen_stone"] = ItemDefinition.from_data("regen_stone", {
		"display_name": "Regen", "description": "d", "tier": ItemDefinition.TIER_STONE,
		"shape": ["X"], "heal_flat": 1,
		"stone_effect": {
			"primary": {"kind": StoneEffect.KIND_ROUND_HEAL, "amount": 5},
			"secondary": {"kind": StoneEffect.KIND_ROUND_HEAL, "amount": 2},
		},
	})
	catalogue["gloom_stone"] = ItemDefinition.from_data("gloom_stone", {
		"display_name": "Gloom", "description": "d", "tier": ItemDefinition.TIER_STONE,
		"shape": ["X"], "damage_dealt_flat": 1,
		"stone_effect": {
			"primary": {"kind": StoneEffect.KIND_ROUND_STATUS, "status_id": Unit.STATUS_GLOOM, "amount": 2, "side": "enemies"},
			"secondary": {"kind": StoneEffect.KIND_ROUND_STATUS, "status_id": Unit.STATUS_GLOOM, "amount": 1, "side": "enemies"},
		},
	})
	catalogue["luck_stone"] = ItemDefinition.from_data("luck_stone", {
		"display_name": "Luck", "description": "d", "tier": ItemDefinition.TIER_STONE,
		"shape": ["X"], "damage_dealt_flat": 1,
		"stone_effect": {
			"primary": {"kind": StoneEffect.KIND_ON_HIT_MAX_HP, "chance_percent": 100, "amount": 2, "cap": 4},
			"secondary": {"kind": StoneEffect.KIND_ON_HIT_MAX_HP, "chance_percent": 100, "amount": 1, "cap": 4},
		},
	})
	return catalogue


func _def(catalogue: Dictionary, item_id: String) -> ItemDefinition:
	return ItemDefinition.find(catalogue, item_id)
#endregion

#region Helpers
func _bag() -> GridInventory:
	return GridInventory.new(5, 5)


func _stones(catalogue: Dictionary, host: PlacedItem, bag: GridInventory) -> Array[ItemDefinition]:
	return bag.socketed_definitions(host, catalogue)


func _unit(unit_id: String, is_ally: bool, slot: int, max_hp: int = 20) -> Unit:
	var data: UnitData = UnitData.new()
	data.unit_id = unit_id
	data.display_name = unit_id
	data.is_enemy = not is_ally
	data.max_hp = max_hp
	data.max_moxie = 20
	return Unit.new(data, slot)


# A board with the pipeline on and the modifier under test installed where the pipeline reads it.
func _board(modifier: CombatModifier) -> GameState:
	var state: GameState = GameState.new()
	state.flags = {HookPipeline.FLAG: true}
	state.set_run_seed(4242)
	var allies: Array[Unit] = [_unit("a0", true, 0), _unit("a1", true, 1), _unit("a2", true, 2)]
	var enemies: Array[Unit] = [_unit("e0", false, 0)]
	state.allies = allies
	state.enemies = enemies
	state.modifiers.append(modifier)
	return state
#endregion

#region Slots
func test_a_finished_item_offers_the_slots_it_declares() -> void:
	var catalogue: Dictionary = _catalogue()
	assert_int(_def(catalogue, "blade").stone_slots).is_equal(2)
	assert_bool(_def(catalogue, "blade").has_stone_slots()).is_true()
	assert_int(_def(catalogue, "shard").stone_slots).is_equal(0)


func test_a_placed_item_carries_the_slots_its_definition_declares() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = bag.place(_def(catalogue, "blade"), Vector2i(0, 0))
	assert_int(host.socket_count()).is_equal(2)
	assert_bool(host.has_open_socket()).is_true()
	assert_int(host.first_open_slot()).is_equal(0)


func test_a_crafted_item_arrives_with_its_slots_open() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	bag.stash_item(_def(catalogue, "badge"))
	var crafted: PlacedItem = bag.craft("blade", catalogue)
	assert_object(crafted).is_not_null()
	if crafted == null:
		return
	assert_int(crafted.socket_count()).is_equal(2)
	assert_bool(crafted.has_open_socket()).is_true()
#region Socketing
func test_socketing_a_stone_takes_it_out_of_the_tray() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = bag.place(_def(catalogue, "blade"), Vector2i(0, 0))
	var stone: PlacedItem = bag.stash_item(_def(catalogue, "plus_stone"))
	assert_bool(bag.socket_stone(host.instance_id, stone.instance_id)).is_true()
	assert_array(bag.stash).is_empty()
	assert_int(host.slot_at(0)).is_equal(stone.instance_id)
	assert_object(bag.find(stone.instance_id)).is_same(stone)
	assert_object(bag.host_of(stone.instance_id)).is_same(host)


func test_a_socketed_stone_is_not_a_free_component() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = bag.place(_def(catalogue, "blade"), Vector2i(0, 0))
	var stone: PlacedItem = bag.stash_item(_def(catalogue, "plus_stone"))
	bag.socket_stone(host.instance_id, stone.instance_id)
	assert_int(bag.owned_count("plus_stone")).is_equal(0)
	assert_array(bag.all_instances()).is_equal([host])


func test_a_socketed_stone_cannot_be_moved_or_stashed_on_its_own() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = bag.place(_def(catalogue, "blade"), Vector2i(0, 0))
	var stone: PlacedItem = bag.stash_item(_def(catalogue, "plus_stone"))
	bag.socket_stone(host.instance_id, stone.instance_id)
	assert_bool(bag.move_instance(stone.instance_id, Vector2i(4, 4), 0)).is_false()
	assert_object(bag.unplace(stone.instance_id)).is_null()


func test_taking_a_stone_back_returns_it_to_the_tray() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = bag.place(_def(catalogue, "blade"), Vector2i(0, 0))
	var stone: PlacedItem = bag.stash_item(_def(catalogue, "plus_stone"))
	bag.socket_stone(host.instance_id, stone.instance_id)
	var back: PlacedItem = bag.unsocket_stone(host.instance_id, 0)
	assert_object(back).is_same(stone)
	assert_array(bag.stash).is_equal([stone])
	assert_int(host.slot_at(0)).is_equal(0)
	assert_object(bag.host_of(stone.instance_id)).is_null()


func test_a_full_socket_row_refuses_another_stone() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = bag.place(_def(catalogue, "blade"), Vector2i(0, 0))
	var first: PlacedItem = bag.stash_item(_def(catalogue, "plus_stone"))
	var second: PlacedItem = bag.stash_item(_def(catalogue, "plus_stone"))
	var third: PlacedItem = bag.stash_item(_def(catalogue, "plus_stone"))
	assert_bool(bag.socket_stone(host.instance_id, first.instance_id)).is_true()
	assert_bool(bag.socket_stone(host.instance_id, second.instance_id)).is_true()
	assert_bool(bag.socket_stone(host.instance_id, third.instance_id)).is_false()
	assert_array(bag.stash).is_equal([third])


func test_crafting_hands_back_the_stones_a_component_was_carrying() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var badge: PlacedItem = bag.place(_def(catalogue, "badge"), Vector2i(4, 4))
	var stone: PlacedItem = bag.stash_item(_def(catalogue, "plus_stone"))
	bag.socket_stone(badge.instance_id, stone.instance_id)
	var crafted: PlacedItem = bag.craft("blade", catalogue)
	assert_object(crafted).is_not_null()
	assert_array(bag.stash).is_equal([stone])
#endregion

#region Primary overrides, secondary adds
func test_the_primary_stone_replaces_the_items_own_numbers() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = bag.place(_def(catalogue, "blade"), Vector2i(0, 0))
	bag.socket_stone(host.instance_id, bag.stash_item(_def(catalogue, "plus_stone")).instance_id)
	var numbers: Dictionary = StoneEffect.effective_modifiers(
		_def(catalogue, "blade"), _stones(catalogue, host, bag)
	)
	assert_float(ModifierKeys.number(numbers.get("damage_dealt_flat", 0.0))).is_equal(3.0)


func test_a_secondary_stone_adds_to_the_primary_mechanic() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = bag.place(_def(catalogue, "blade"), Vector2i(0, 0))
	bag.socket_stone(host.instance_id, bag.stash_item(_def(catalogue, "plus_stone")).instance_id)
	bag.socket_stone(host.instance_id, bag.stash_item(_def(catalogue, "plus_stone")).instance_id)
	var numbers: Dictionary = StoneEffect.effective_modifiers(
		_def(catalogue, "blade"), _stones(catalogue, host, bag)
	)
	assert_float(ModifierKeys.number(numbers.get("damage_dealt_flat", 0.0))).is_equal(4.0)


func test_a_secondary_stone_adds_to_the_items_own_numbers_when_no_stone_overrides() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = bag.place(_def(catalogue, "blade"), Vector2i(0, 0))
	bag.socket_stone(host.instance_id, bag.stash_item(_def(catalogue, "plus_stone")).instance_id, 1)
	var numbers: Dictionary = StoneEffect.effective_modifiers(
		_def(catalogue, "blade"), _stones(catalogue, host, bag)
	)
	assert_float(ModifierKeys.number(numbers.get("damage_dealt_flat", 0.0))).is_equal(7.0)


func test_an_override_stone_stops_promising_the_number_it_replaced() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = bag.place(_def(catalogue, "blade"), Vector2i(0, 0))
	bag.socket_stone(host.instance_id, bag.stash_item(_def(catalogue, "regen_stone")).instance_id)
	var numbers: Dictionary = StoneEffect.effective_modifiers(
		_def(catalogue, "blade"), _stones(catalogue, host, bag)
	)
	assert_bool(numbers.has("damage_dealt_flat")).is_false()
#endregion
#region What a socketed stone does in combat
func test_a_round_start_stone_heals_every_ally() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = bag.place(_def(catalogue, "blade"), Vector2i(0, 0))
	bag.socket_stone(host.instance_id, bag.stash_item(_def(catalogue, "regen_stone")).instance_id)
	var modifier: ItemModifier = ItemModifier.new(
		_def(catalogue, "blade"), host, _stones(catalogue, host, bag)
	)
	var state: GameState = _board(modifier)
	for ally: Unit in state.allies:
		ally.take_damage(8)
	var lines: Array[Dictionary] = state.dispatch_hook(HookEvent.on_turn_start(state, 1))
	for ally: Unit in state.allies:
		assert_int(ally.current_hp).is_equal(17)
	assert_int(lines.size()).is_equal(1)


func test_a_round_start_status_stone_lands_on_the_enemies() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = bag.place(_def(catalogue, "blade"), Vector2i(0, 0))
	bag.socket_stone(host.instance_id, bag.stash_item(_def(catalogue, "gloom_stone")).instance_id)
	var modifier: ItemModifier = ItemModifier.new(
		_def(catalogue, "blade"), host, _stones(catalogue, host, bag)
	)
	var state: GameState = _board(modifier)
	state.dispatch_hook(HookEvent.on_turn_start(state, 1))
	assert_int(state.enemies[0].get_status_count(Unit.STATUS_GLOOM)).is_equal(2)
	assert_int(state.allies[0].get_status_count(Unit.STATUS_GLOOM)).is_equal(0)


func test_an_on_hit_stone_banks_max_health_up_to_its_cap() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = bag.place(_def(catalogue, "blade"), Vector2i(0, 0))
	bag.socket_stone(host.instance_id, bag.stash_item(_def(catalogue, "luck_stone")).instance_id)
	var modifier: ItemModifier = ItemModifier.new(
		_def(catalogue, "blade"), host, _stones(catalogue, host, bag)
	)
	var state: GameState = _board(modifier)
	var ally: Unit = state.allies[0]
	for hit: int in 3:
		state.dispatch_hook(HookEvent.on_attack_hit(state, ally, state.enemies[0], 4, true))
	assert_int(ally.max_hp).is_equal(24)
	assert_int(host.socket_gain.get("luck_stone", 0)).is_equal(4)


func test_a_secondary_round_stone_rides_the_on_hit_proc() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = bag.place(_def(catalogue, "blade"), Vector2i(0, 0))
	bag.socket_stone(host.instance_id, bag.stash_item(_def(catalogue, "luck_stone")).instance_id)
	bag.socket_stone(host.instance_id, bag.stash_item(_def(catalogue, "regen_stone")).instance_id)
	var modifier: ItemModifier = ItemModifier.new(
		_def(catalogue, "blade"), host, _stones(catalogue, host, bag)
	)
	var state: GameState = _board(modifier)
	var ally: Unit = state.allies[0]
	ally.take_damage(10)
	var before: int = ally.current_hp
	state.dispatch_hook(HookEvent.on_attack_hit(state, ally, state.enemies[0], 4, true))
	# The proc raises max Health by 2 and pays the 2 the regen stone adds, so the wound the hit
	# opened is worth 2 more than it was and the secondary stone's 2 lands on top.
	assert_int(ally.current_hp).is_equal(before + 4)
	assert_int(ally.max_hp).is_equal(22)
#endregion
#endregion