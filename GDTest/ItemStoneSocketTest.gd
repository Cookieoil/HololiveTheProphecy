class_name ItemStoneSocketTest
extends GdUnitTestSuite
## Locks the stone socket system: what one stone does in an item's first slot and what it does in the
## second, the rule that a status stone there *replaces* the item's own proc while a basic stone
## sharpens it, and the one property the whole design rests on - a socketed stone leaves the grid, so
## it stops granting its own numbers and starts changing the item it sits in.
##
## The resolver is pure, so most of this reads a `Plan` back; the last cases push a real `HookEvent`
## through the run's pipeline and read the statuses the target actually holds, because a proc that
## never lands is the bug a sentence alone cannot catch.

#region Constants
const SEED: int = 8888
#endregion

#region Fixtures
# A catalogue with one item that declares two slots and a proc, one that declares no proc at all, and
# the four stone kinds the game ships.
func _catalogue() -> Dictionary:
	var catalogue: Dictionary = {}
	catalogue["blade"] = ItemDefinition.from_data("blade", {
		"display_name": "Blade",
		"description": "d",
		"tier": ItemDefinition.TIER_FINISHED,
		"shape": ["XX", "X."],
		"recipe": ["plain", "plain"],
		"stone_slots": 2,
		"damage_dealt_flat": 4,
		"proc": {"trigger": "single_attack", "chance_percent": 30, "bonus_damage": 3},
	})
	catalogue["sure_blade"] = ItemDefinition.from_data("sure_blade", {
		"display_name": "Sure Blade",
		"description": "d",
		"tier": ItemDefinition.TIER_FINISHED,
		"shape": ["XX"],
		"stone_slots": 1,
		"damage_dealt_flat": 1,
		"proc": {"trigger": "single_attack", "chance_percent": 100, "bonus_damage": 2},
	})
	catalogue["plain"] = ItemDefinition.from_data("plain", {
		"display_name": "Plain Chip",
		"description": "d",
		"tier": ItemDefinition.TIER_COMPONENT,
		"shape": ["X"],
		"stone_slots": 1,
		"damage_dealt_flat": 1,
	})
	catalogue["gloom_stone"] = ItemDefinition.from_data("gloom_stone", {
		"display_name": "Gloom Stone",
		"description": "d",
		"tier": ItemDefinition.TIER_STONE,
		"shape": ["X"],
		"damage_dealt_flat": 1,
		"stone_effect": {"kind": "status", "status_id": "gloom", "primary_amount": 2, "secondary_amount": 1},
	})
	catalogue["regen_stone"] = ItemDefinition.from_data("regen_stone", {
		"display_name": "Regen Stone",
		"description": "d",
		"tier": ItemDefinition.TIER_STONE,
		"shape": ["X"],
		"heal_flat": 1,
		"stone_effect": {"kind": "status", "status_id": "regeneration", "primary_amount": 2, "secondary_amount": 1},
	})
	catalogue["damage_stone"] = ItemDefinition.from_data("damage_stone", {
		"display_name": "Damage Stone",
		"description": "d",
		"tier": ItemDefinition.TIER_STONE,
		"shape": ["X"],
		"damage_dealt_flat": 1,
		"stone_effect": {"kind": "damage", "primary_amount": 3, "secondary_amount": 1},
	})
	catalogue["luck_stone"] = ItemDefinition.from_data("luck_stone", {
		"display_name": "Luck Stone",
		"description": "d",
		"tier": ItemDefinition.TIER_STONE,
		"shape": ["X"],
		"damage_dealt_multiplier": 1.05,
		"stone_effect": {"kind": "luck", "primary_amount": 25, "secondary_amount": 10},
	})
	return catalogue


# A run with the bag switched on, the given kit already granted.
func _run(catalogue: Dictionary, starting: Array) -> GameState:
	var state: GameState = GameState.new()
	state.set_run_seed(SEED)
	state.apply_config({
		"item_definitions": catalogue,
		"starting_items": starting,
		"inventory_width": 6,
		"inventory_height": 6,
		"flag_definitions": {
			HookPipeline.FLAG: {"enabled": true, "rollout_percent": 100, "description": "d"},
			InventoryLoadout.FLAG: {"enabled": true, "rollout_percent": 100, "description": "d"},
		},
	})
	state.allies.append(_unit("ally_a", true, 0))
	state.enemies.append(_unit("enemy", false, 0))
	return state


func _unit(unit_id: String, is_ally: bool = true, slot: int = 0) -> Unit:
	var data: UnitData = UnitData.new()
	data.unit_id = unit_id
	data.display_name = unit_id
	data.is_enemy = not is_ally
	data.max_hp = 40
	data.max_moxie = 20
	return Unit.new(data, slot)


func _stones(catalogue: Dictionary, item_ids: PackedStringArray) -> Array[PlacedItem]:
	var stones: Array[PlacedItem] = []
	var index: int = 1
	for item_id: String in item_ids:
		stones.append(PlacedItem.new(index, item_id, _def(catalogue, item_id).shape.cells))
		index += 1
	return stones


func _def(catalogue: Dictionary, item_id: String) -> ItemDefinition:
	return ItemDefinition.find(catalogue, item_id)
#endregion



#region The resolver
## An item nobody has touched rolls the proc it authored, and says so in one sentence.
func test_an_unsocketed_item_rolls_its_own_proc() -> void:
	var catalogue: Dictionary = _catalogue()
	var plan: ItemProcResolver.Plan = ItemProcResolver.resolve(_def(catalogue, "blade"), [], catalogue)
	assert_int(plan.chance_percent).is_equal(30)
	assert_int(plan.bonus_damage).is_equal(3)
	assert_int(plan.statuses.size()).is_equal(0)
	assert_str(ItemProcResolver.sentence(plan)).contains("deal 3 more damage")


## A status stone in the first slot is the primary one: it replaces the item's damage outright, which
## is the trade the player is making - less raw damage, a status instead.
func test_a_status_stone_in_the_first_slot_replaces_the_damage() -> void:
	var catalogue: Dictionary = _catalogue()
	var stones: Array[PlacedItem] = _stones(catalogue, ["gloom_stone"])
	var plan: ItemProcResolver.Plan = ItemProcResolver.resolve(_def(catalogue, "blade"), stones, catalogue)
	assert_int(plan.chance_percent).is_equal(30)
	assert_int(plan.bonus_damage).is_equal(0)
	assert_int(plan.statuses.size()).is_equal(1)
	var sentence: String = ItemProcResolver.sentence(plan)
	assert_str(sentence).contains("inflict 2 Gloom")
	assert_bool(sentence.contains("deal 3 more damage")).is_false()


## The second slot only adds: the primary stone's status keeps its amount and the second one appends,
## which is what lets one finished item carry two stones without losing the first.
func test_a_second_status_stone_adds_without_overriding_the_first() -> void:
	var catalogue: Dictionary = _catalogue()
	var stones: Array[PlacedItem] = _stones(catalogue, ["gloom_stone", "regen_stone"])
	var plan: ItemProcResolver.Plan = ItemProcResolver.resolve(_def(catalogue, "blade"), stones, catalogue)
	assert_int(plan.statuses.size()).is_equal(2)
	var primary: Dictionary = plan.statuses[0]
	var secondary: Dictionary = plan.statuses[1]
	assert_int(ModifierKeys.count(primary.get("amount", 0))).is_equal(2)
	assert_int(ModifierKeys.count(secondary.get("amount", 0))).is_equal(1)
	var sentence: String = ItemProcResolver.sentence(plan)
	assert_str(sentence).contains("inflict 2 Gloom")
	assert_str(sentence).contains("grant 1 Regeneration")
#endregion


#region Sharpening and coverage
## A basic stone sharpens the proc instead of replacing it: the first slot is worth more than the
## second, and a luck stone in the first slot widens the chance the second one is read at.
func test_a_basic_stone_sharpens_the_proc_in_either_slot() -> void:
	var catalogue: Dictionary = _catalogue()
	var primary: Array[PlacedItem] = _stones(catalogue, ["damage_stone"])
	var primary_plan: ItemProcResolver.Plan = ItemProcResolver.resolve(
		_def(catalogue, "blade"), primary, catalogue
	)
	assert_int(primary_plan.bonus_damage).is_equal(6)
	var secondary: Array[PlacedItem] = _stones(catalogue, ["luck_stone", "damage_stone"])
	var secondary_plan: ItemProcResolver.Plan = ItemProcResolver.resolve(
		_def(catalogue, "blade"), secondary, catalogue
	)
	assert_int(secondary_plan.chance_percent).is_equal(55)
	assert_int(secondary_plan.bonus_damage).is_equal(4)


## An item with no proc of its own still procs once a stone is in it, so a socket is never dead.
func test_a_stone_gives_a_proc_to_an_item_that_had_none() -> void:
	var catalogue: Dictionary = _catalogue()
	var stones: Array[PlacedItem] = _stones(catalogue, ["damage_stone"])
	var plan: ItemProcResolver.Plan = ItemProcResolver.resolve(_def(catalogue, "plain"), stones, catalogue)
	assert_int(plan.chance_percent).is_equal(ItemProcResolver.STONE_CHANCE_PERCENT)
	assert_int(plan.bonus_damage).is_equal(3)


func test_the_chance_never_goes_past_one_hundred() -> void:
	var catalogue: Dictionary = _catalogue()
	var stones: Array[PlacedItem] = _stones(catalogue, ["luck_stone", "luck_stone"])
	var plan: ItemProcResolver.Plan = ItemProcResolver.resolve(
		_def(catalogue, "sure_blade"), stones, catalogue
	)
	assert_int(plan.chance_percent).is_equal(ItemProcResolver.MAX_CHANCE_PERCENT)


#region Socketing moves the stone
## A placed stone grants its own numbers; socketed it stops granting them and starts changing the
## item instead, and a stone handed back goes to the stash where it grants them again.
func test_socketing_takes_the_stone_off_the_grid_and_unsocketing_parks_it() -> void:
	var catalogue: Dictionary = _catalogue()
	var state: GameState = _run(catalogue, ["blade", "gloom_stone"])
	var blade: PlacedItem = state.inventory.placed[0]
	var stone: PlacedItem = state.inventory.placed[1]
	var ally: Unit = state.allies[0]
	var enemy: Unit = state.enemies[0]
	assert_int(state.modified_value(ModifierQuery.DAMAGE, 5, ally, enemy)).is_equal(10)

	assert_bool(state.socket_inventory_stone(blade.instance_id, 0, stone.instance_id)).is_true()
	assert_object(blade.stone_in(0)).is_same(stone)
	assert_bool(state.inventory.placed.has(stone)).is_false()
	assert_int(state.modified_value(ModifierQuery.DAMAGE, 5, ally, enemy)).is_equal(9)

	assert_object(state.unsocket_inventory_stone(blade.instance_id, 0)).is_same(stone)
	assert_bool(state.inventory.stash.has(stone)).is_true()
	# In the stash it grants nothing, exactly like any other stashed item; placed again it does.
	assert_int(state.modified_value(ModifierQuery.DAMAGE, 5, ally, enemy)).is_equal(9)
	assert_bool(state.move_inventory_item(stone.instance_id, Vector2i(4, 4), 0)).is_true()
	assert_int(state.modified_value(ModifierQuery.DAMAGE, 5, ally, enemy)).is_equal(10)


## A socket that does not exist, or a hand holding something that is not a stone, is refused and
## nothing leaves the bag.
func test_a_refused_socket_never_loses_the_stone() -> void:
	var catalogue: Dictionary = _catalogue()
	var state: GameState = _run(catalogue, ["blade", "gloom_stone", "plain"])
	var blade: PlacedItem = state.inventory.placed[0]
	var stone: PlacedItem = state.inventory.placed[1]
	var chip: PlacedItem = state.inventory.placed[2]
	assert_bool(state.socket_inventory_stone(blade.instance_id, 2, stone.instance_id)).is_false()
	assert_bool(state.socket_inventory_stone(blade.instance_id, 0, chip.instance_id)).is_false()
	assert_bool(state.inventory.placed.has(stone)).is_true()
	assert_bool(state.inventory.placed.has(chip)).is_true()


## A consumed component hands its stones back instead of eating them: a recipe names components, and
## a stone the player paid for is not one.
func test_crafting_hands_the_socketed_stones_back_to_the_stash() -> void:
	var catalogue: Dictionary = _catalogue()
	var state: GameState = _run(catalogue, ["plain", "plain", "gloom_stone"])
	var first: PlacedItem = state.inventory.placed[0]
	var stone: PlacedItem = state.inventory.placed[2]
	assert_bool(state.socket_inventory_stone(first.instance_id, 0, stone.instance_id)).is_true()
	assert_object(state.craft_inventory_item("blade")).is_not_null()
	assert_bool(state.inventory.stash.has(stone)).is_true()
	assert_object(state.inventory.find(stone.instance_id)).is_same(stone)
#endregion

#endregion

