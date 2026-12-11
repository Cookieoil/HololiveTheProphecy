class_name ItemSocketTest
extends GdUnitTestSuite
## Locks the compositional socket system in `Core/Inventory/`: a finished item is a skeleton, a stone
## is an operator on it, and the socket row is the program the two compile into.
##
## What these cases hold down is the property that makes the system worth having - one stone reads
## differently on a different item, a support stone compounds instead of replacing, and a stone that
## lands on a new beat of the turn needs no line of combat code to run there.

#region Fixtures
# A catalogue of completed items whose mechanics sit on four different beats, plus the stones that
# rewrite them - so "the same stone reads differently on two items" needs neither side to know the
# other, and neither fixture helper grows past a screen.
func _catalogue() -> Dictionary:
	var catalogue: Dictionary = _equipment()
	var stones: Dictionary = _stones()
	for raw_id: Variant in stones:
		catalogue[str(raw_id)] = stones[raw_id]
	return catalogue


func _equipment() -> Dictionary:
	var catalogue: Dictionary = {}
	catalogue["shard"] = ItemDefinition.from_data("shard", {
		"display_name": "Shard", "description": "d", "tier": ItemDefinition.TIER_COMPONENT,
		"shape": ["X"], "damage_dealt_flat": 1,
	})
	catalogue["badge"] = ItemDefinition.from_data("badge", {
		"display_name": "Badge", "description": "d", "tier": ItemDefinition.TIER_FINISHED,
		"shape": ["X"], "recipe": ["shard"], "stone_slots": 1, "damage_dealt_flat": 2,
		"item_effect": {
			"trigger": StoneEffect.TRIGGER_CARD_PLAYED, "action": StoneEffect.ACTION_PERMANENT_STAT,
			"stat": StoneEffect.STAT_PRIMARY, "step": 1, "cap": 4,
		},
	})
	catalogue["blade"] = ItemDefinition.from_data("blade", {
		"display_name": "Blade", "description": "d", "tier": ItemDefinition.TIER_FINISHED,
		"shape": ["XX"], "recipe": ["badge"], "stone_slots": 2, "damage_dealt_flat": 4,
		"item_effect": {
			"trigger": StoneEffect.TRIGGER_CARD_PLAYED, "action": StoneEffect.ACTION_PERMANENT_STAT,
			"stat": StoneEffect.STAT_PRIMARY, "step": 1, "cap": 8,
		},
	})
	catalogue["aegis"] = ItemDefinition.from_data("aegis", {
		"display_name": "Aegis", "description": "d", "tier": ItemDefinition.TIER_FINISHED,
		"shape": ["XX", "XX"], "recipe": ["badge"], "stone_slots": 3,
		"shield_flat": 2, "damage_taken_flat": -1,
		"item_effect": {
			"trigger": StoneEffect.TRIGGER_ON_DAMAGE_TAKEN, "action": StoneEffect.ACTION_SHIELD,
			"amount": 2, "side": ItemDefinition.SCOPE_ALLIES,
		},
	})
	catalogue["choir"] = ItemDefinition.from_data("choir", {
		"display_name": "Choir", "description": "d", "tier": ItemDefinition.TIER_FINISHED,
		"shape": ["XXX"], "recipe": ["badge"], "stone_slots": 3, "heal_flat": 3,
		"item_effect": {
			"trigger": StoneEffect.TRIGGER_TURN_START, "action": StoneEffect.ACTION_HEAL,
			"amount": 3, "side": ItemDefinition.SCOPE_ALLIES,
		},
	})
	catalogue["idol"] = ItemDefinition.from_data("idol", {
		"display_name": "Idol", "description": "d", "tier": ItemDefinition.TIER_FINISHED,
		"shape": ["XX", "XX"], "recipe": ["badge"], "stone_slots": 3, "damage_dealt_flat": 3,
		"item_effect": {
			"trigger": StoneEffect.TRIGGER_ON_DAMAGE_DEALT, "action": StoneEffect.ACTION_STATUS,
			"status_id": Unit.STATUS_GLOOM, "amount": 1, "side": ItemDefinition.SCOPE_ENEMIES,
		},
	})
	catalogue["vigor"] = ItemDefinition.from_data("vigor", {
		"display_name": "Vigor", "description": "d", "tier": ItemDefinition.TIER_FINISHED,
		"shape": ["X"], "recipe": ["badge"], "stone_slots": 1, "damage_dealt_flat": 1,
		"item_effect": {
			"trigger": StoneEffect.TRIGGER_ON_DAMAGE_TAKEN,
			"action": StoneEffect.ACTION_PERMANENT_MAX_HP, "step": 2, "cap": 6,
		},
	})
	catalogue["tide"] = ItemDefinition.from_data("tide", {
		"display_name": "Tide", "description": "d", "tier": ItemDefinition.TIER_FINISHED,
		"shape": ["X"], "recipe": ["badge"], "stone_slots": 1, "damage_dealt_flat": 1,
		"item_effect": {
			"trigger": StoneEffect.TRIGGER_WAVE_START, "action": StoneEffect.ACTION_PERMANENT_STAT,
			"stat": StoneEffect.STAT_PRIMARY, "step": 1, "cap": 4,
		},
	})
	catalogue["plain"] = ItemDefinition.from_data("plain", {
		"display_name": "Plain", "description": "d", "tier": ItemDefinition.TIER_FINISHED,
		"shape": ["X"], "recipe": ["badge"], "stone_slots": 2, "damage_dealt_flat": 1,
	})
	return catalogue


func _stones() -> Dictionary:
	var catalogue: Dictionary = {}
	catalogue["damage_stone"] = _stone("damage_stone", {
		"primary": {"op": StoneEffect.OP_EMPOWER, "scale": 1.5},
		"secondary": {"op": StoneEffect.OP_EMPOWER, "percent": 25},
	})
	catalogue["regen_stone"] = _stone("regen_stone", {
		"primary": {
			"op": StoneEffect.OP_TWIST,
			"action": StoneEffect.ACTION_HEAL, "amount": 3,
		},
		"secondary": {
			"op": StoneEffect.OP_RIDE, "action": StoneEffect.ACTION_HEAL, "amount": 1,
		},
	})
	catalogue["gloom_stone"] = _stone("gloom_stone", {
		"primary": {
			"op": StoneEffect.OP_TWIST,
			"action": StoneEffect.ACTION_STATUS, "status_id": Unit.STATUS_GLOOM,
			"amount": 3, "side": ItemDefinition.SCOPE_ENEMIES,
		},
		"secondary": {
			"op": StoneEffect.OP_RIDE, "action": StoneEffect.ACTION_STATUS,
			"status_id": Unit.STATUS_GLOOM, "amount": 1, "side": ItemDefinition.SCOPE_ENEMIES,
		},
	})
	catalogue["luck_stone"] = _stone("luck_stone", {
		"primary": {"op": StoneEffect.OP_ECHO, "twice_percent": 50, "cap_percent": 50},
		"secondary": {"op": StoneEffect.OP_ECHO, "twice_percent": 25, "cap_percent": 25},
	})
	catalogue["certain_stone"] = _stone("certain_stone", {
		"primary": {"op": StoneEffect.OP_ECHO, "twice_percent": 100},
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


# The shipped catalogue as definitions, so a case can read the pairs the game actually ships rather
# than a fixture that has drifted away from it.
func _shipped_catalogue() -> Dictionary:
	var catalogue: Dictionary = {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DataLoader.ITEMS_PATH))
	if not (parsed is Dictionary):
		return catalogue
	var shipped: Dictionary = parsed
	for raw_id: Variant in shipped:
		var entry: Variant = shipped[raw_id]
		if entry is Dictionary:
			var fields: Dictionary = entry
			catalogue[str(raw_id)] = ItemDefinition.from_data(str(raw_id), fields)
	return catalogue


# What one item compiles to with `stone` in the primary slot and with the same stone in a support
# slot, as one comparable string: the numbers it resolves with, then the sentence it draws.
func _signature(host: ItemDefinition, stone: ItemDefinition, primary: bool) -> String:
	var row: Array[ItemDefinition] = []
	row.append(stone if primary else null)
	row.append(stone if not primary else null)
	var compiled: CompiledItemEffect = StoneEffect.compile(host, row)
	return "%s|%s" % [JSON.stringify(compiled.passive), StoneText.describe_effect(host, row)]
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
	var stone: PlacedItem = bag.stash_item(_def(catalogue, "damage_stone"))
	assert_bool(bag.socket_stone(host.instance_id, stone.instance_id)).is_true()
	assert_array(bag.stash).is_empty()
	assert_int(host.slot_at(0)).is_equal(stone.instance_id)
	assert_object(bag.find(stone.instance_id)).is_same(stone)
	assert_object(bag.host_of(stone.instance_id)).is_same(host)


func test_a_socketed_stone_is_not_a_free_component() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = _host(catalogue, bag, "blade")
	var stone: PlacedItem = bag.stash_item(_def(catalogue, "damage_stone"))
	bag.socket_stone(host.instance_id, stone.instance_id)
	assert_int(bag.owned_count("damage_stone")).is_equal(0)
	assert_array(bag.all_instances()).is_equal([host])


func test_a_socketed_stone_cannot_be_moved_or_stashed_on_its_own() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = _host(catalogue, bag, "blade")
	var stone: PlacedItem = bag.stash_item(_def(catalogue, "damage_stone"))
	bag.socket_stone(host.instance_id, stone.instance_id)
	assert_bool(bag.move_instance(stone.instance_id, Vector2i(4, 4), 0)).is_false()
	assert_object(bag.unplace(stone.instance_id)).is_null()


func test_taking_a_stone_back_returns_it_to_the_tray() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = _host(catalogue, bag, "blade")
	var stone: PlacedItem = bag.stash_item(_def(catalogue, "damage_stone"))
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
	var first: PlacedItem = bag.stash_item(_def(catalogue, "damage_stone"))
	var second: PlacedItem = bag.stash_item(_def(catalogue, "damage_stone"))
	var third: PlacedItem = bag.stash_item(_def(catalogue, "damage_stone"))
	assert_bool(bag.socket_stone(host.instance_id, first.instance_id)).is_true()
	assert_bool(bag.socket_stone(host.instance_id, second.instance_id)).is_true()
	assert_bool(bag.socket_stone(host.instance_id, third.instance_id)).is_false()
	assert_array(bag.stash).is_equal([third])


func test_crafting_hands_back_the_stones_a_component_was_carrying() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var badge: PlacedItem = bag.place(_def(catalogue, "badge"), Vector2i(4, 4))
	var stone: PlacedItem = bag.stash_item(_def(catalogue, "damage_stone"))
	bag.socket_stone(badge.instance_id, stone.instance_id)
	var crafted: PlacedItem = bag.craft("blade", catalogue)
	assert_object(crafted).is_not_null()
	assert_array(bag.stash).is_equal([stone])
#endregion


#region Mechanics
## The point of the primary slot: the stone rewrites the mechanic the item already had, so a blade's
## four damage becomes six and its climb gets steeper, and the operator never learns the word "blade".
func test_a_primary_stone_grows_the_items_own_numbers() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = _host(catalogue, bag, "blade")
	_socket(catalogue, bag, host, "damage_stone", StoneEffect.SLOT_PRIMARY)
	var numbers: Dictionary = _numbers(catalogue, bag, host, "blade")
	assert_float(_amount(numbers, "damage_dealt_flat")).is_equal(6.0)
	var compiled: CompiledItemEffect = StoneEffect.compile(
		_def(catalogue, "blade"), bag.socketed_definitions(host, catalogue)
	)
	assert_int(compiled.effects.size()).is_equal(1)
	if compiled.effects.is_empty():
		return
	var payload: Dictionary = CompiledItemEffect.payloads_of(compiled.effects[0])[0]
	assert_int(ModifierKeys.count(payload.get(StoneEffect.KEY_CAP, 0))).is_equal(12)


## The same stone, the same operator, a different item - and a different mechanic out the other end,
## because the mechanism it found there was a different one.
func test_the_same_stone_rewrites_two_items_differently() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var blade: PlacedItem = _host(catalogue, bag, "blade")
	var aegis: PlacedItem = bag.place(_def(catalogue, "aegis"), Vector2i(3, 3))
	_socket(catalogue, bag, blade, "damage_stone", StoneEffect.SLOT_PRIMARY)
	_socket(catalogue, bag, aegis, "damage_stone", StoneEffect.SLOT_PRIMARY)
	var grown_blade: Dictionary = _numbers(catalogue, bag, blade, "blade")
	var grown_aegis: Dictionary = _numbers(catalogue, bag, aegis, "aegis")
	assert_float(_amount(grown_blade, "damage_dealt_flat")).is_equal(6.0)
	assert_float(_amount(grown_aegis, "shield_flat")).is_equal(3.0)
	assert_float(_amount(grown_aegis, "damage_taken_flat")).is_equal(-2.0)
	assert_bool(grown_aegis.has("damage_dealt_flat")).is_false()


## A twist swaps what the mechanic pays and keeps the beat it paid on: the blade still answers a card
## being played, and it pays the stone's heal instead of the damage climb it shipped with.
func test_a_twist_stone_keeps_the_items_beat_and_replaces_its_payoff() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = _host(catalogue, bag, "blade")
	_socket(catalogue, bag, host, "regen_stone", StoneEffect.SLOT_PRIMARY)
	var compiled: CompiledItemEffect = StoneEffect.compile(
		_def(catalogue, "blade"), bag.socketed_definitions(host, catalogue)
	)
	assert_int(compiled.effects.size()).is_equal(1)
	if compiled.effects.is_empty():
		return
	var entry: Dictionary = compiled.effects[0]
	assert_str(str(entry.get(StoneEffect.KEY_TRIGGER, ""))).is_equal(
		StoneEffect.TRIGGER_CARD_PLAYED
	)
	assert_int(CompiledItemEffect.payloads_of(entry).size()).is_equal(1)
	assert_int(_heal_of(catalogue, bag, host, "blade")).is_equal(3)


## An item with no mechanic of its own leaves the rider nowhere to land, so the rider opens the row's
## own round-start line instead of vanishing.
func test_a_ride_stone_alone_opens_its_own_line() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = _host(catalogue, bag, "plain")
	_socket(catalogue, bag, host, "regen_stone", StoneEffect.SLOT_PRIMARY + 1)
	var compiled: CompiledItemEffect = StoneEffect.compile(
		_def(catalogue, "plain"), bag.socketed_definitions(host, catalogue)
	)
	assert_int(compiled.effects.size()).is_equal(1)
	if compiled.effects.is_empty():
		return
	var entry: Dictionary = compiled.effects[0]
	assert_str(str(entry.get(StoneEffect.KEY_TRIGGER, ""))).is_equal(StoneEffect.TRIGGER_TURN_START)
	assert_int(CompiledItemEffect.payloads_of(entry).size()).is_equal(1)


## Two riders that pay the same thing are one clause with their amounts added, so a second Gloom
## stone deepens the debuff instead of naming it twice.
func test_two_riders_of_one_kind_add_up() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = _host(catalogue, bag, "idol")
	_socket(catalogue, bag, host, "gloom_stone", StoneEffect.SLOT_PRIMARY + 1)
	_socket(catalogue, bag, host, "gloom_stone", StoneEffect.SLOT_PRIMARY + 2)
	var compiled: CompiledItemEffect = StoneEffect.compile(
		_def(catalogue, "idol"), bag.socketed_definitions(host, catalogue)
	)
	assert_int(compiled.effects.size()).is_equal(1)
	if compiled.effects.is_empty():
		return
	var payloads: Array = CompiledItemEffect.payloads_of(compiled.effects[0])
	assert_int(payloads.size()).is_equal(1)
	var gloom: Dictionary = payloads[0]
	assert_int(ModifierKeys.count(gloom.get(StoneEffect.KEY_AMOUNT, 0))).is_equal(3)
#endregion


#region Support
## A support stone compounds on whatever the row already built, which is why socketing order is a
## build decision rather than a cosmetic one: the blade's grown six becomes eight.
func test_a_support_stone_compounds_on_the_primary() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = _host(catalogue, bag, "blade")
	_socket(catalogue, bag, host, "damage_stone", StoneEffect.SLOT_PRIMARY)
	_socket(catalogue, bag, host, "damage_stone", StoneEffect.SLOT_PRIMARY + 1)
	assert_float(_amount(_numbers(catalogue, bag, host, "blade"), "damage_dealt_flat")).is_equal(8.0)


func test_three_stones_stack_in_socket_order() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = _host(catalogue, bag, "aegis")
	_socket(catalogue, bag, host, "damage_stone", StoneEffect.SLOT_PRIMARY)
	_socket(catalogue, bag, host, "damage_stone", StoneEffect.SLOT_PRIMARY + 1)
	_socket(catalogue, bag, host, "damage_stone", StoneEffect.SLOT_PRIMARY + 2)
	var numbers: Dictionary = _numbers(catalogue, bag, host, "aegis")
	assert_float(_amount(numbers, "shield_flat")).is_equal(5.0)
	assert_float(_amount(numbers, "damage_taken_flat")).is_equal(-4.0)


## An echo stone widens the mechanic it lands on and doubles down on it: the ceiling grows, and the
## same roll gets a second chance to fire.
func test_an_echo_stone_widens_the_rows_ceiling_and_its_second_roll() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = _host(catalogue, bag, "blade")
	_socket(catalogue, bag, host, "luck_stone", StoneEffect.SLOT_PRIMARY)
	var once: CompiledItemEffect = StoneEffect.compile(
		_def(catalogue, "blade"), bag.socketed_definitions(host, catalogue)
	)
	if once.effects.is_empty():
		return
	assert_int(ModifierKeys.count(once.effects[0].get(StoneEffect.KEY_ECHO_CHANCE, 0))).is_equal(50)
	_socket(catalogue, bag, host, "luck_stone", StoneEffect.SLOT_PRIMARY + 1)
	var twice: CompiledItemEffect = StoneEffect.compile(
		_def(catalogue, "blade"), bag.socketed_definitions(host, catalogue)
	)
	if twice.effects.is_empty():
		return
	var entry: Dictionary = twice.effects[0]
	assert_int(ModifierKeys.count(entry.get(StoneEffect.KEY_ECHO_CHANCE, 0))).is_equal(75)
	var payload: Dictionary = CompiledItemEffect.payloads_of(entry)[0]
	assert_int(ModifierKeys.count(payload.get(StoneEffect.KEY_CAP, 0))).is_equal(15)


## The two slots grow different depths, which is what makes them two slots: a support empower turns the
## item's always-on numbers and leaves its mechanic paying exactly what it paid before.
func test_a_support_empower_grows_the_numbers_and_leaves_the_payoff_alone() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = _host(catalogue, bag, "aegis")
	_socket(catalogue, bag, host, "damage_stone", StoneEffect.SLOT_PRIMARY + 1)
	assert_float(_amount(_numbers(catalogue, bag, host, "aegis"), "shield_flat")).is_equal(3.0)
	var compiled: CompiledItemEffect = StoneEffect.compile(
		_def(catalogue, "aegis"), bag.socketed_definitions(host, catalogue)
	)
	assert_int(compiled.effects.size()).is_equal(1)
	if compiled.effects.is_empty():
		return
	var payload: Dictionary = CompiledItemEffect.payloads_of(compiled.effects[0])[0]
	assert_int(ModifierKeys.count(payload.get(StoneEffect.KEY_AMOUNT, 0))).is_equal(2)


## The defect this holds down: `damage_stone` promised +50% from the primary slot and +25% from a
## support slot, and on a one- or two-point number both round up to the same integer - so a player
## spent the twist on nothing. No shipped stone may buy the same thing from either slot of any
## shipped item, read off the catalogue rather than off this file's fixtures.
func test_no_shipped_stone_buys_the_same_thing_from_either_slot() -> void:
	var catalogue: Dictionary = _shipped_catalogue()
	assert_int(catalogue.size()).is_greater(0)
	var ties: PackedStringArray = PackedStringArray()
	for raw_item: Variant in catalogue:
		var host: ItemDefinition = _def(catalogue, str(raw_item))
		if host == null or host.is_stone() or not host.has_stone_slots():
			continue
		for raw_stone: Variant in catalogue:
			var stone: ItemDefinition = _def(catalogue, str(raw_stone))
			if stone == null or not stone.is_stone():
				continue
			if _signature(host, stone, true) == _signature(host, stone, false):
				ties.append("%s + %s" % [host.item_id, stone.item_id])
	assert_array(ties).override_failure_message(
		"these pairs pay the same in both slots, so the primary slot buys nothing: %s"
		% ", ".join(ties)
	).is_empty()
#endregion


#region What a completed item does in combat
## A completed item's mechanic runs through the same pipeline with no stone in it at all: the choir's
## round-start heal is the reason a player buys the choir.
func test_a_completed_item_reacts_on_its_own_beat() -> void:
	var catalogue: Dictionary = _catalogue()
	var state: GameState = _board_with(catalogue, "choir", [])
	for ally: Unit in state.allies:
		ally.take_damage(9)
	state.dispatch_hook(HookEvent.on_turn_start(state, 1))
	for ally: Unit in state.allies:
		assert_int(ally.current_hp).is_equal(14)


## A support stone pays out on the beat its host owns: the choir's heal and the stone's Gloom both
## land at round start, because a support slot adds and moves nothing.
func test_a_support_stone_pays_out_on_the_items_own_beat() -> void:
	var catalogue: Dictionary = _catalogue()
	var state: GameState = _board_with(catalogue, "choir", ["", "gloom_stone"])
	for ally: Unit in state.allies:
		ally.take_damage(9)
	state.dispatch_hook(HookEvent.on_turn_start(state, 1))
	assert_int(state.allies[0].current_hp).is_equal(14)
	assert_int(state.enemies[0].get_status_count(Unit.STATUS_GLOOM)).is_equal(1)


## A twist keeps the beat, so the choir still pays out at round start - with the stone's Gloom instead
## of its heal, and nothing at all on a beat the stone would otherwise have imposed. The beat is the
## item's, and no branch anywhere has to know which stone landed.
func test_a_twist_stone_pays_its_effect_on_the_beat_the_item_already_owned() -> void:
	var catalogue: Dictionary = _catalogue()
	var state: GameState = _board_with(catalogue, "choir", ["gloom_stone"])
	for ally: Unit in state.allies:
		ally.take_damage(9)
	state.dispatch_hook(HookEvent.on_turn_start(state, 1))
	assert_int(state.allies[0].current_hp).is_equal(11)
	assert_int(state.enemies[0].get_status_count(Unit.STATUS_GLOOM)).is_equal(3)
	state.dispatch_hook(HookEvent.on_attack_hit(state, state.enemies[0], state.allies[0], 1, true))
	assert_int(state.enemies[0].get_status_count(Unit.STATUS_GLOOM)).is_equal(3)


## A growth mechanic turns the beat into a permanent number, banked on the instance so the rebuild
## every bag change causes cannot eat it - and capped, so one item cannot grow without end.
func test_a_growth_mechanic_banks_a_permanent_stat_up_to_its_cap() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = _host(catalogue, bag, "blade")
	var row: Array[ItemDefinition] = bag.socketed_definitions(host, catalogue)
	var state: GameState = _board(ItemModifier.new(_def(catalogue, "blade"), host, row))
	for played: int in 10:
		state.dispatch_hook(HookEvent.on_card_played(state, null, state.allies[0]))
	assert_int(ModifierKeys.count(host.socket_gain.get("stat:damage_dealt_flat", 0))).is_equal(8)
	var numbers: Dictionary = StoneEffect.effective_modifiers(
		_def(catalogue, "blade"), row, host.socket_gain
	)
	assert_float(_amount(numbers, "damage_dealt_flat")).is_equal(12.0)


## `max_hp` is the one growth that lands on the board instead of on the item, because a hit that
## grows a number the item owns and a hit that grows the ally that took it are two different promises.
func test_a_growth_mechanic_on_max_hp_raises_the_unit_that_took_the_hit() -> void:
	var catalogue: Dictionary = _catalogue()
	var state: GameState = _board_with(catalogue, "vigor", [])
	var ally: Unit = state.allies[0]
	for hit: int in 3:
		state.dispatch_hook(HookEvent.on_attack_hit(state, ally, state.enemies[0], 4, true))
	assert_int(ally.max_hp).is_equal(26)


## An echo stone makes the mechanic fire twice on one roll, which is the payoff a support slot has to
## deliver: the blade's climb gains two on the one card instead of one.
func test_an_echo_stone_pays_the_mechanic_out_twice_on_one_beat() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = _host(catalogue, bag, "blade")
	_socket(catalogue, bag, host, "certain_stone", StoneEffect.SLOT_PRIMARY)
	var row: Array[ItemDefinition] = bag.socketed_definitions(host, catalogue)
	var state: GameState = _board(ItemModifier.new(_def(catalogue, "blade"), host, row))
	state.dispatch_hook(HookEvent.on_card_played(state, null, state.allies[0]))
	assert_int(ModifierKeys.count(host.socket_gain.get("stat:damage_dealt_flat", 0))).is_equal(2)


## The beat is the item's, not the stone's: a mechanic that grew on a wave start stays silent when
## the turn starts, with no branch anywhere for either case.
func test_a_mechanic_fires_only_on_the_beat_its_item_names() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = _host(catalogue, bag, "tide")
	var row: Array[ItemDefinition] = bag.socketed_definitions(host, catalogue)
	var state: GameState = _board(ItemModifier.new(_def(catalogue, "tide"), host, row))
	state.dispatch_hook(HookEvent.on_turn_start(state, 1))
	assert_bool(host.socket_gain.has("stat:damage_dealt_flat")).is_false()
	state.dispatch_hook(HookEvent.on_wave_start(state, 0))
	assert_int(ModifierKeys.count(host.socket_gain.get("stat:damage_dealt_flat", 0))).is_equal(1)


## A permanent number a mechanic banked is a number the item resolves with, so the squad strip and
## the damage the board actually deals cannot disagree.
func test_a_banked_number_reaches_the_squad_totals() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var host: PlacedItem = _host(catalogue, bag, "blade")
	host.socket_gain["stat:damage_dealt_flat"] = 4
	var totals: Dictionary = bag.totals(catalogue)
	assert_float(_amount(totals, "damage_dealt_flat")).is_equal(8.0)
#endregion
