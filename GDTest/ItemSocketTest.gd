class_name ItemSocketTest
extends GdUnitTestSuite
## Locks the compositional socket system in `Core/Inventory/`: a finished item is a skeleton, a stone
## is an operator on it, and the socket row is the program the two compile into.
##
## What these cases hold down is the property that makes the system worth having - one stone reads
## differently on a different item, a support stone compounds instead of replacing, and a stone that
## lands on a new beat of the turn needs no line of combat code to run there.

#region Fixtures
# A catalogue with two finished items whose skeletons differ in both size and shape - one all damage,
# one shield and mitigation - so "the same stone twice" can be shown to produce two mechanics.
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
	catalogue["aegis"] = ItemDefinition.from_data("aegis", {
		"display_name": "Aegis", "description": "d", "tier": ItemDefinition.TIER_FINISHED,
		"shape": ["XX", "XX"], "recipe": ["badge"], "stone_slots": 3,
		"shield_flat": 3, "damage_taken_flat": -2,
	})
	catalogue["amplify_stone"] = _stone("amplify_stone", {
		"primary": {"op": StoneEffect.OP_AMPLIFY, "scale": 1.5},
		"secondary": {
			"op": StoneEffect.OP_BOOST, "percent": 25, "flat": {"damage_dealt_flat": 1}
		},
	})
	catalogue["regen_stone"] = _stone("regen_stone", {
		"primary": {
			"op": StoneEffect.OP_CONVERT, "to": StoneEffect.ACTION_HEAL, "side": "allies",
			"power_multiplier": 1, "trigger": StoneEffect.TRIGGER_TURN_START,
		},
		"secondary": {"op": StoneEffect.OP_ATTACH, "action": StoneEffect.ACTION_HEAL, "amount": 2},
	})
	catalogue["gloom_stone"] = _stone("gloom_stone", {
		"primary": {
			"op": StoneEffect.OP_CONVERT, "to": StoneEffect.ACTION_STATUS,
			"status_id": Unit.STATUS_GLOOM, "side": "enemies", "power_multiplier": 0.5,
		},
		"secondary": {
			"op": StoneEffect.OP_ATTACH, "action": StoneEffect.ACTION_STATUS,
			"status_id": Unit.STATUS_GLOOM, "amount": 1, "side": "enemies",
		},
	})
	catalogue["luck_stone"] = _stone("luck_stone", {
		"primary": {
			"op": StoneEffect.OP_ESCALATE, "trigger": StoneEffect.TRIGGER_ON_DAMAGE_TAKEN,
			"chance_percent": 100, "step": 2, "cap_scale": 2, "stat": StoneEffect.STAT_PRIMARY,
		},
		"secondary": {
			"op": StoneEffect.OP_ECHO, "chance_percent": 100, "proc_chance": 0,
			"cap_percent": 50,
			"grant": {
				"trigger": StoneEffect.TRIGGER_ON_DAMAGE_TAKEN, "chance_percent": 100,
				"step": 1, "cap_scale": 1.5, "stat": StoneEffect.STAT_PRIMARY,
			},
		},
	})
	catalogue["vigor_stone"] = _stone("vigor_stone", {
		"primary": {
			"op": StoneEffect.OP_ESCALATE, "trigger": StoneEffect.TRIGGER_ON_DAMAGE_TAKEN,
			"chance_percent": 100, "step": 2, "cap_scale": 2, "stat": StoneEffect.STAT_MAX_HP,
		},
		"secondary": {"op": StoneEffect.OP_ATTACH, "action": StoneEffect.ACTION_HEAL, "amount": 1},
	})
	catalogue["beat_stone"] = _stone("beat_stone", {
		"primary": {
			"op": StoneEffect.OP_ESCALATE, "trigger": StoneEffect.TRIGGER_WAVE_START,
			"chance_percent": 100, "step": 1, "cap_scale": 1, "stat": StoneEffect.STAT_PRIMARY,
		},
		"secondary": {"op": StoneEffect.OP_ATTACH, "action": StoneEffect.ACTION_SHIELD, "amount": 2},
	})
	return catalogue


func _stone(item_id: String, blocks: Dictionary) -> ItemDefinition:
	return ItemDefinition.from_data(item_id, {
		"display_name": item_id, "description": "d", "tier": ItemDefinition.TIER_STONE,
		"shape": ["X"], "damage_dealt_flat": 1, "stone_effect": blocks,
	})

#region Helpers
func _def(catalogue: Dictionary, item_id: String) -> ItemDefinition:
	return ItemDefinition.find(catalogue, item_id)


func _bag() -> GridInventory:
	return GridInventory.new(5, 5)


# The host an item id is placed as, so a socket test can read back what the row compiled to.
func _host(catalogue: Dictionary, bag: GridInventory, item_id: String) -> PlacedItem:
	return bag.place(_def(catalogue, item_id), Vector2i(0, 0))


func _socket(
	catalogue: Dictionary, bag: GridInventory, host: PlacedItem, stone_id: String, slot: int
) -> void:
	var stone: PlacedItem = bag.stash_item(_def(catalogue, stone_id))
	bag.socket_stone(host.instance_id, stone.instance_id, slot)


func _numbers(
	catalogue: Dictionary, bag: GridInventory, host: PlacedItem, item_id: String
) -> Dictionary:
	return StoneEffect.effective_modifiers(
		_def(catalogue, item_id), bag.socketed_definitions(host, catalogue), host.socket_gain
	)


func _amount(numbers: Dictionary, key: String) -> float:
	return ModifierKeys.number(numbers.get(key, 0.0))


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


# A board carrying one socketed host, so a case only has to say which stones went where.
func _board_with(catalogue: Dictionary, item_id: String, stones: Array[String]) -> GameState:
	var bag: GridInventory = _bag()
	var host: PlacedItem = _host(catalogue, bag, item_id)
	for slot: int in stones.size():
		if not stones[slot].is_empty():
			_socket(catalogue, bag, host, stones[slot], slot)
	var row: Array[ItemDefinition] = bag.socketed_definitions(host, catalogue)
	return _board(ItemModifier.new(_def(catalogue, item_id), host, row))
#endregion


# The amount of healing a host's compiled row pays out, or 0 when it has no heal payload at all.
func _heal_of(
	catalogue: Dictionary, bag: GridInventory, host: PlacedItem, item_id: String
) -> int:
	var compiled: CompiledItemEffect = StoneEffect.compile(
		_def(catalogue, item_id), bag.socketed_definitions(host, catalogue)
	)
	for entry: Dictionary in compiled.effects:
		for raw: Variant in CompiledItemEffect.payloads_of(entry):
			if not (raw is Dictionary):
				continue
			var payload: Dictionary = raw
			if str(payload.get(StoneEffect.KEY_ACTION, "")) != StoneEffect.ACTION_HEAL:
				continue
			return ModifierKeys.count(payload.get(StoneEffect.KEY_AMOUNT, 0))
	return 0
#endregion


#region Slots
func test_a_finished_item_offers_the_slots_it_declares() -> void:
	var catalogue: Dictionary = _catalogue()
	assert_int(_def(catalogue, "blade").stone_slots).is_equal(2)
	assert_bool(_def(catalogue, "blade").has_stone_slots()).is_true()
	assert_int(_def(catalogue, "aegis").stone_slots).is_equal(3)
	assert_int(_def(catalogue, "shard").stone_slots).is_equal(0)


func test_a_placed_item_carries_the_slots_its_definition_declares() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = _host(catalogue, bag, "aegis")
	assert_int(host.socket_count()).is_equal(3)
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
#endregion

#region Socketing
func test_socketing_a_stone_takes_it_out_of_the_tray() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = _host(catalogue, bag, "blade")
	var stone: PlacedItem = bag.stash_item(_def(catalogue, "amplify_stone"))
	assert_bool(bag.socket_stone(host.instance_id, stone.instance_id)).is_true()
	assert_array(bag.stash).is_empty()
	assert_int(host.slot_at(0)).is_equal(stone.instance_id)
	assert_object(bag.find(stone.instance_id)).is_same(stone)
	assert_object(bag.host_of(stone.instance_id)).is_same(host)


func test_a_socketed_stone_is_not_a_free_component() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = _host(catalogue, bag, "blade")
	var stone: PlacedItem = bag.stash_item(_def(catalogue, "amplify_stone"))
	bag.socket_stone(host.instance_id, stone.instance_id)
	assert_int(bag.owned_count("amplify_stone")).is_equal(0)
	assert_array(bag.all_instances()).is_equal([host])


func test_a_socketed_stone_cannot_be_moved_or_stashed_on_its_own() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = _host(catalogue, bag, "blade")
	var stone: PlacedItem = bag.stash_item(_def(catalogue, "amplify_stone"))
	bag.socket_stone(host.instance_id, stone.instance_id)
	assert_bool(bag.move_instance(stone.instance_id, Vector2i(4, 4), 0)).is_false()
	assert_object(bag.unplace(stone.instance_id)).is_null()


func test_taking_a_stone_back_returns_it_to_the_tray() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = _host(catalogue, bag, "blade")
	var stone: PlacedItem = bag.stash_item(_def(catalogue, "amplify_stone"))
	bag.socket_stone(host.instance_id, stone.instance_id)
	var back: PlacedItem = bag.unsocket_stone(host.instance_id, 0)
	assert_object(back).is_same(stone)
	assert_array(bag.stash).is_equal([stone])
	assert_int(host.slot_at(0)).is_equal(0)
	assert_object(bag.host_of(stone.instance_id)).is_null()


func test_a_full_socket_row_refuses_another_stone() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = _host(catalogue, bag, "blade")
	var first: PlacedItem = bag.stash_item(_def(catalogue, "amplify_stone"))
	var second: PlacedItem = bag.stash_item(_def(catalogue, "amplify_stone"))
	var third: PlacedItem = bag.stash_item(_def(catalogue, "amplify_stone"))
	assert_bool(bag.socket_stone(host.instance_id, first.instance_id)).is_true()
	assert_bool(bag.socket_stone(host.instance_id, second.instance_id)).is_true()
	assert_bool(bag.socket_stone(host.instance_id, third.instance_id)).is_false()
	assert_array(bag.stash).is_equal([third])


func test_crafting_hands_back_the_stones_a_component_was_carrying() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var badge: PlacedItem = bag.place(_def(catalogue, "badge"), Vector2i(4, 4))
	var stone: PlacedItem = bag.stash_item(_def(catalogue, "amplify_stone"))
	bag.socket_stone(badge.instance_id, stone.instance_id)
	var crafted: PlacedItem = bag.craft("blade", catalogue)
	assert_object(crafted).is_not_null()
	assert_array(bag.stash).is_equal([stone])
#endregion


#region Twists
## The point of the primary slot: the stone twists the item instead of replacing it. A blade's six
## damage becomes nine, and the operator never learns the word "blade".
func test_a_primary_stone_grows_the_items_own_numbers() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = _host(catalogue, bag, "blade")
	_socket(catalogue, bag, host, "amplify_stone", StoneEffect.SLOT_PRIMARY)
	var numbers: Dictionary = _numbers(catalogue, bag, host, "blade")
	assert_float(_amount(numbers, "damage_dealt_flat")).is_equal(9.0)


## The same stone, the same operator, a different item - and a different mechanic out the other end.
## That is the property an item-keyed table could never have: the magnitudes come from the skeleton.
func test_the_same_stone_twists_two_items_differently() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var blade: PlacedItem = _host(catalogue, bag, "blade")
	var aegis: PlacedItem = bag.place(_def(catalogue, "aegis"), Vector2i(3, 3))
	_socket(catalogue, bag, blade, "amplify_stone", StoneEffect.SLOT_PRIMARY)
	_socket(catalogue, bag, aegis, "amplify_stone", StoneEffect.SLOT_PRIMARY)
	var grown_blade: Dictionary = _numbers(catalogue, bag, blade, "blade")
	var grown_aegis: Dictionary = _numbers(catalogue, bag, aegis, "aegis")
	assert_float(_amount(grown_blade, "damage_dealt_flat")).is_equal(9.0)
	assert_float(_amount(grown_aegis, "shield_flat")).is_equal(5.0)
	assert_float(_amount(grown_aegis, "damage_taken_flat")).is_equal(-3.0)
	assert_bool(grown_aegis.has("damage_dealt_flat")).is_false()


## A convert stone turns the skeleton's weight into its own payload, so a heavier item converts into
## more of it: six damage of blade is six healing, five points of aegis is five.
func test_a_convert_stone_sizes_its_payload_from_the_host() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var blade: PlacedItem = _host(catalogue, bag, "blade")
	var aegis: PlacedItem = bag.place(_def(catalogue, "aegis"), Vector2i(3, 3))
	_socket(catalogue, bag, blade, "regen_stone", StoneEffect.SLOT_PRIMARY)
	_socket(catalogue, bag, aegis, "regen_stone", StoneEffect.SLOT_PRIMARY)
	assert_int(_heal_of(catalogue, bag, blade, "blade")).is_equal(6)
	assert_int(_heal_of(catalogue, bag, aegis, "aegis")).is_equal(5)
	assert_float(_amount(_numbers(catalogue, bag, blade, "blade"), "damage_dealt_flat")).is_equal(6.0)
#endregion


#region Support
## A support stone compounds: it grows what the row already built and then adds its own flat number,
## which is why socketing order is a build decision rather than a cosmetic one.
func test_a_support_stone_compounds_on_the_primary() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = _host(catalogue, bag, "blade")
	_socket(catalogue, bag, host, "amplify_stone", StoneEffect.SLOT_PRIMARY)
	_socket(catalogue, bag, host, "amplify_stone", StoneEffect.SLOT_PRIMARY + 1)
	assert_float(_amount(_numbers(catalogue, bag, host, "blade"), "damage_dealt_flat")).is_equal(13.0)


func test_three_stones_stack_in_socket_order() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = _host(catalogue, bag, "aegis")
	_socket(catalogue, bag, host, "amplify_stone", StoneEffect.SLOT_PRIMARY)
	_socket(catalogue, bag, host, "amplify_stone", StoneEffect.SLOT_PRIMARY + 1)
	_socket(catalogue, bag, host, "amplify_stone", StoneEffect.SLOT_PRIMARY + 2)
	var numbers: Dictionary = _numbers(catalogue, bag, host, "aegis")
	assert_float(_amount(numbers, "shield_flat")).is_equal(9.0)
	assert_float(_amount(numbers, "damage_taken_flat")).is_equal(-5.0)


## A rider rides: the regen stone in a later slot does not start a mechanic of its own, it lands on
## the proc the primary slot already installed.
func test_a_support_stone_rides_the_primary_mechanic() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = _host(catalogue, bag, "blade")
	_socket(catalogue, bag, host, "luck_stone", StoneEffect.SLOT_PRIMARY)
	_socket(catalogue, bag, host, "regen_stone", StoneEffect.SLOT_PRIMARY + 1)
	var compiled: CompiledItemEffect = StoneEffect.compile(
		_def(catalogue, "blade"), bag.socketed_definitions(host, catalogue)
	)
	assert_int(compiled.effects.size()).is_equal(1)
	if compiled.effects.is_empty():
		return
	assert_int(CompiledItemEffect.payloads_of(compiled.effects[0]).size()).is_equal(2)


## With nothing to ride, a support stone still has to do something: it opens the row's own round-start
## line instead of vanishing.
func test_a_support_stone_alone_opens_its_own_round_start_line() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = _host(catalogue, bag, "blade")
	_socket(catalogue, bag, host, "regen_stone", StoneEffect.SLOT_PRIMARY + 1)
	var compiled: CompiledItemEffect = StoneEffect.compile(
		_def(catalogue, "blade"), bag.socketed_definitions(host, catalogue)
	)
	assert_int(compiled.effects.size()).is_equal(1)
	if compiled.effects.is_empty():
		return
	var entry: Dictionary = compiled.effects[0]
	assert_str(str(entry.get(StoneEffect.KEY_TRIGGER, ""))).is_equal(StoneEffect.TRIGGER_TURN_START)
	assert_int(CompiledItemEffect.payloads_of(entry).size()).is_equal(1)


## An echo stone widens the proc it lands on and doubles down on it: the cap grows, and the same roll
## gets a second chance to fire.
func test_an_echo_stone_widens_the_rows_proc_and_its_cap() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = _host(catalogue, bag, "blade")
	_socket(catalogue, bag, host, "luck_stone", StoneEffect.SLOT_PRIMARY)
	_socket(catalogue, bag, host, "luck_stone", StoneEffect.SLOT_PRIMARY + 1)
	var compiled: CompiledItemEffect = StoneEffect.compile(
		_def(catalogue, "blade"), bag.socketed_definitions(host, catalogue)
	)
	assert_int(compiled.effects.size()).is_equal(1)
	if compiled.effects.is_empty():
		return
	var entry: Dictionary = compiled.effects[0]
	assert_int(ModifierKeys.count(entry.get(StoneEffect.KEY_ECHO_CHANCE, 0))).is_equal(100)
	var payloads: Array = CompiledItemEffect.payloads_of(entry)
	var first: Dictionary = payloads[0]
	assert_int(ModifierKeys.count(first.get(StoneEffect.KEY_CAP, 0))).is_equal(18)
#endregion


#region What a socketed stone does in combat
func test_a_convert_stone_heals_every_ally_at_round_start() -> void:
	var catalogue: Dictionary = _catalogue()
	var state: GameState = _board_with(catalogue, "blade", ["regen_stone"])
	for ally: Unit in state.allies:
		ally.take_damage(9)
	state.dispatch_hook(HookEvent.on_turn_start(state, 1))
	for ally: Unit in state.allies:
		assert_int(ally.current_hp).is_equal(17)


func test_a_convert_stone_puts_its_status_on_the_side_it_names() -> void:
	var catalogue: Dictionary = _catalogue()
	var state: GameState = _board_with(catalogue, "blade", ["gloom_stone"])
	state.dispatch_hook(HookEvent.on_turn_start(state, 1))
	assert_int(state.enemies[0].get_status_count(Unit.STATUS_GLOOM)).is_equal(3)
	assert_int(state.allies[0].get_status_count(Unit.STATUS_GLOOM)).is_equal(0)


## A growth proc turns hits into a permanent number, banked on the instance so the rebuild every bag
## change causes cannot eat it - and capped, so one item cannot grow without end.
func test_a_growth_proc_banks_a_permanent_stat_up_to_its_cap() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = _host(catalogue, bag, "blade")
	_socket(catalogue, bag, host, "luck_stone", StoneEffect.SLOT_PRIMARY)
	var row: Array[ItemDefinition] = bag.socketed_definitions(host, catalogue)
	var state: GameState = _board(ItemModifier.new(_def(catalogue, "blade"), host, row))
	var ally: Unit = state.allies[0]
	for hit: int in 9:
		state.dispatch_hook(HookEvent.on_attack_hit(state, ally, state.enemies[0], 4, true))
	assert_int(ModifierKeys.count(host.socket_gain.get("stat:damage_dealt_flat", 0))).is_equal(12)
	var numbers: Dictionary = StoneEffect.effective_modifiers(
		_def(catalogue, "blade"), row, host.socket_gain
	)
	assert_float(_amount(numbers, "damage_dealt_flat")).is_equal(18.0)


## The same proc can grow a unit instead of a stat: `max_hp` is the one entry that lands on the board,
## because a hit that grows a stat the item owns and a hit that grows the ally that took it are two
## different promises.
func test_a_growth_proc_on_max_hp_raises_the_unit_that_took_the_hit() -> void:
	var catalogue: Dictionary = _catalogue()
	var state: GameState = _board_with(catalogue, "blade", ["vigor_stone"])
	var ally: Unit = state.allies[0]
	for hit: int in 3:
		state.dispatch_hook(HookEvent.on_attack_hit(state, ally, state.enemies[0], 4, true))
	assert_int(ally.max_hp).is_equal(26)


## Two procs on one row are one proc plus an echo: the same roll fires twice, so one hit pays out
## twice as much. That is the support-slot payoff a "smaller bonus" could never deliver.
func test_an_echo_proc_pays_out_twice_on_one_hit() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = _host(catalogue, bag, "blade")
	_socket(catalogue, bag, host, "luck_stone", StoneEffect.SLOT_PRIMARY)
	_socket(catalogue, bag, host, "luck_stone", StoneEffect.SLOT_PRIMARY + 1)
	var row: Array[ItemDefinition] = bag.socketed_definitions(host, catalogue)
	var state: GameState = _board(ItemModifier.new(_def(catalogue, "blade"), host, row))
	state.dispatch_hook(HookEvent.on_attack_hit(state, state.allies[0], state.enemies[0], 4, true))
	assert_int(ModifierKeys.count(host.socket_gain.get("stat:damage_dealt_flat", 0))).is_equal(4)


## The trigger vocabulary is what a stone picks its beat from: the same growth block that fires on a
## wave start stays silent when the turn starts, with no branch anywhere for either case.
func test_a_proc_fires_only_on_the_beat_its_trigger_names() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = _host(catalogue, bag, "blade")
	_socket(catalogue, bag, host, "beat_stone", StoneEffect.SLOT_PRIMARY)
	var row: Array[ItemDefinition] = bag.socketed_definitions(host, catalogue)
	var state: GameState = _board(ItemModifier.new(_def(catalogue, "blade"), host, row))
	state.dispatch_hook(HookEvent.on_turn_start(state, 1))
	assert_bool(host.socket_gain.has("stat:damage_dealt_flat")).is_false()
	state.dispatch_hook(HookEvent.on_wave_start(state, 0))
	assert_int(ModifierKeys.count(host.socket_gain.get("stat:damage_dealt_flat", 0))).is_equal(1)


## A permanent number a proc banked is a number the item resolves with, so the squad strip and the
## damage the board actually deals cannot disagree.
func test_a_banked_number_reaches_the_squad_totals() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = _host(catalogue, bag, "blade")
	_socket(catalogue, bag, host, "luck_stone", StoneEffect.SLOT_PRIMARY)
	host.socket_gain["stat:damage_dealt_flat"] = 4
	var totals: Dictionary = bag.totals(catalogue)
	assert_float(_amount(totals, "damage_dealt_flat")).is_equal(10.0)
#endregion
