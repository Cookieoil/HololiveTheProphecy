class_name GridInventoryTest
extends GdUnitTestSuite
## Locks the shared bag in `Core/Inventory/`: the footprints a shape turns into, the overlap rules
## that decide whether a drop is allowed, the League-shaped recipes that consume components, and
## the one property the whole design rests on - a placed item changes every ally's number while a
## stashed one changes nothing.

#region Fixtures
# A four-item catalogue: two components, one recipe out of them, and one finished item whose
# footprint is bigger than the parts it eats.
func _catalogue() -> Dictionary:
	var catalogue: Dictionary = {}
	catalogue["shard"] = ItemDefinition.from_data("shard", {
		"display_name": "Shard",
		"description": "d",
		"tier": ItemDefinition.TIER_COMPONENT,
		"shape": ["X"],
		"damage_dealt_flat": 1,
	})
	catalogue["plate"] = ItemDefinition.from_data("plate", {
		"display_name": "Plate",
		"description": "d",
		"tier": ItemDefinition.TIER_COMPONENT,
		"shape": ["X", "X"],
		"shield_flat": 1,
	})
	catalogue["blade"] = ItemDefinition.from_data("blade", {
		"display_name": "Blade",
		"description": "d",
		"tier": ItemDefinition.TIER_FINISHED,
		"shape": ["XX", "X."],
		"recipe": ["shard", "shard", "plate"],
		"damage_dealt_flat": 4,
	})
	catalogue["crown"] = ItemDefinition.from_data("crown", {
		"display_name": "Crown",
		"description": "d",
		"tier": ItemDefinition.TIER_FINISHED,
		"scope": ItemDefinition.SCOPE_ENEMIES,
		"shape": ["XX", "XX"],
		"recipe": ["shard", "plate"],
		"damage_dealt_multiplier": 0.5,
	})
	return catalogue


func _bag(width: int = 5, height: int = 5) -> GridInventory:
	return GridInventory.new(width, height)


# A typed lookup, so a test reads like the code it exercises instead of carrying `Variant` around.
func _def(catalogue: Dictionary, item_id: String) -> ItemDefinition:
	return ItemDefinition.find(catalogue, item_id)
#endregion

#region Shapes
func test_a_shape_keeps_the_gaps_it_was_drawn_with() -> void:
	var shape: ItemShape = ItemShape.from_rows([".X", "XX"])
	assert_array(shape.cells).is_equal([Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)])


func test_a_shape_is_shifted_so_its_smallest_cell_sits_at_the_origin() -> void:
	var shape: ItemShape = ItemShape.from_rows(["..X"])
	assert_array(shape.cells).is_equal([Vector2i(0, 0)])


func test_a_quarter_turn_is_the_same_footprint_turned_once() -> void:
	var shape: ItemShape = ItemShape.from_rows(["XX", ".X"])
	var turned: ItemShape = shape.rotated(1)
	assert_array(turned.cells).is_equal([Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)])
	assert_vector(turned.bounds()).is_equal(Vector2i(2, 2))


func test_four_turns_return_the_shape_it_started_as() -> void:
	var shape: ItemShape = ItemShape.from_rows(["XXX", ".X."])
	assert_array(shape.rotated(4).cells).is_equal(shape.cells)


func test_a_negative_turn_turns_anticlockwise() -> void:
	var shape: ItemShape = ItemShape.from_rows(["XX", "X."])
	assert_array(shape.rotated(-1).cells).is_equal(shape.rotated(3).cells)


func test_a_shape_round_trips_through_its_authored_rows() -> void:
	var shape: ItemShape = ItemShape.from_rows(["XX", ".X"])
	assert_array(shape.to_rows()).is_equal(PackedStringArray(["XX", ".X"]))
#endregion

#region Placement
func test_a_drop_is_refused_when_it_overlaps_or_leaves_the_grid() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag(4, 4)
	var plate: ItemDefinition = _def(catalogue, "plate")
	assert_object(bag.place(plate, Vector2i(0, 0))).is_not_null()
	assert_bool(bag.can_place(plate, Vector2i(1, 0))).is_true()
	assert_bool(bag.can_place(plate, Vector2i(0, 1))).is_false()
	assert_bool(bag.can_place(plate, Vector2i(0, 3))).is_false()


func test_the_first_fit_reports_when_the_bag_is_full() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag(1, 1)
	assert_object(bag.place_first_fit(_def(catalogue, "shard"))).is_not_null()
	assert_object(bag.place_first_fit(_def(catalogue, "plate"))).is_null()


func test_moving_an_item_releases_the_cells_it_left() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag(4, 4)
	var plate: PlacedItem = bag.place(_def(catalogue, "plate"), Vector2i(0, 0))
	assert_bool(bag.move_instance(plate.instance_id, Vector2i(2, 2), 0)).is_true()
	assert_object(bag.item_at(Vector2i(0, 0))).is_null()
	assert_object(bag.item_at(Vector2i(2, 3))).is_same(plate)


func test_a_refused_move_leaves_the_item_where_it_was() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag(4, 4)
	var plate: PlacedItem = bag.place(_def(catalogue, "plate"), Vector2i(0, 0))
	assert_bool(bag.move_instance(plate.instance_id, Vector2i(0, 3), 0)).is_false()
	assert_object(bag.item_at(Vector2i(0, 0))).is_same(plate)


func test_an_item_handed_back_to_the_stash_grants_nothing() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	var shard: PlacedItem = bag.place(_def(catalogue, "shard"), Vector2i(0, 0))
	assert_object(bag.unplace(shard.instance_id)).is_same(shard)
	assert_bool(shard.is_placed()).is_false()
	assert_bool(bag.totals(catalogue).is_empty()).is_true()


func test_the_summary_reads_each_side_of_the_exchange_apart() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	bag.place(_def(catalogue, "shard"), Vector2i(0, 0))
	bag.place(_def(catalogue, "crown"), Vector2i(1, 0))
	var allies: Dictionary = bag.totals_for_scope(catalogue, ItemDefinition.SCOPE_ALLIES)
	var enemies: Dictionary = bag.totals_for_scope(catalogue, ItemDefinition.SCOPE_ENEMIES)
	assert_float(ModifierKeys.number(allies.get("damage_dealt_flat", 0.0))).is_equal(1.0)
	assert_bool(allies.has("damage_dealt_multiplier")).is_false()
	assert_float(ModifierKeys.number(enemies.get("damage_dealt_multiplier", 0.0))).is_equal(0.5)
	assert_bool(enemies.has("damage_dealt_flat")).is_false()
	assert_float(ModifierKeys.number(bag.totals(catalogue).get("damage_dealt_flat", 0.0))).is_equal(1.0)
#endregion

#region Crafting
func test_a_recipe_needs_every_component_including_duplicates() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	bag.place(_def(catalogue, "shard"), Vector2i(0, 0))
	bag.place(_def(catalogue, "plate"), Vector2i(1, 0))
	assert_bool(bag.can_craft("blade", catalogue)).is_false()
	assert_array(bag.missing_components("blade", catalogue)).is_equal(PackedStringArray(["shard"]))
	bag.place(_def(catalogue, "shard"), Vector2i(2, 0))
	assert_bool(bag.can_craft("blade", catalogue)).is_true()
	assert_array(bag.craftable(catalogue)).is_equal(PackedStringArray(["blade", "crown"]))


func test_crafting_consumes_the_parts_and_builds_the_upgrade() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	bag.place(_def(catalogue, "plate"), Vector2i(0, 0))
	bag.place(_def(catalogue, "shard"), Vector2i(3, 0))
	bag.place(_def(catalogue, "shard"), Vector2i(4, 0))
	var crafted: PlacedItem = bag.craft("blade", catalogue)
	assert_object(crafted).is_not_null()
	assert_str(crafted.item_id).is_equal("blade")
	assert_int(bag.owned_count("shard")).is_equal(0)
	assert_int(bag.owned_count("plate")).is_equal(0)
	assert_bool(crafted.is_placed()).is_true()
	assert_object(bag.item_at(crafted.origin)).is_same(crafted)


func test_a_finished_item_that_cannot_fit_goes_to_the_stash_rather_than_vanishing() -> void:
	var catalogue: Dictionary = _catalogue()
	# The bag is already full, so the parts wait in the stash and the upgrade has nowhere to land.
	var bag: GridInventory = _bag(2, 2)
	bag.place(_def(catalogue, "crown"), Vector2i(0, 0))
	bag.stash_item(_def(catalogue, "shard"))
	bag.stash_item(_def(catalogue, "plate"))
	var crafted: PlacedItem = bag.craft("crown", catalogue)
	assert_object(crafted).is_not_null()
	assert_bool(crafted.is_placed()).is_false()
	assert_int(bag.stash.size()).is_equal(1)
	assert_int(bag.owned_count("crown")).is_equal(2)


func test_a_craft_the_parts_cannot_pay_for_changes_nothing() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = _bag()
	bag.place(_def(catalogue, "shard"), Vector2i(0, 0))
	assert_object(bag.craft("blade", catalogue)).is_null()
	assert_int(bag.owned_count("shard")).is_equal(1)
#endregion

#region Combat
# A run with both staged flags on and `starting` in the bag: `apply_config` is what resolves the
# flags and hands the definitions to the state, so a grant has to go through it.
func _run(catalogue: Dictionary, starting: Array, bag_size: int = 5, flags_on: bool = true) -> GameState:
	var state: GameState = GameState.new()
	state.set_run_seed(7)
	var config: Dictionary = {
		"item_definitions": catalogue,
		"starting_items": starting,
		"inventory_width": bag_size,
		"inventory_height": bag_size,
	}
	if flags_on:
		config["flag_definitions"] = {
			HookPipeline.FLAG: {"enabled": true, "rollout_percent": 100, "description": "d"},
			InventoryLoadout.FLAG: {"enabled": true, "rollout_percent": 100, "description": "d"},
		}
	state.apply_config(config)
	state.allies.append(_unit("ally_a", true, 0))
	state.allies.append(_unit("ally_b", true, 1))
	state.enemies.append(_unit("enemy", false, 0))
	return state


func _unit(unit_id: String, is_ally: bool = true, slot: int = 0) -> Unit:
	var data: UnitData = UnitData.new()
	data.unit_id = unit_id
	data.display_name = unit_id
	data.is_enemy = not is_ally
	data.max_hp = 20
	data.max_moxie = 20
	return Unit.new(data, slot)


func test_a_placed_item_reaches_both_allies() -> void:
	var catalogue: Dictionary = _catalogue()
	var state: GameState = _run(catalogue, ["shard"])
	var enemy: Unit = state.enemies[0]
	assert_int(state.modified_value(ModifierQuery.DAMAGE, 5, state.allies[0], enemy)).is_equal(6)
	assert_int(state.modified_value(ModifierQuery.DAMAGE, 5, state.allies[1], enemy)).is_equal(6)


func test_a_stashed_item_changes_nothing() -> void:
	var catalogue: Dictionary = _catalogue()
	# A one-cell bag cannot hold the two-cell plate, so the grant lands in the stash.
	var state: GameState = _run(catalogue, ["plate"], 1)
	assert_int(state.inventory.stash.size()).is_equal(1)
	var ally: Unit = state.allies[0]
	assert_int(state.modified_value(ModifierQuery.SHIELD, 3, ally, ally)).is_equal(3)


func test_an_enemy_scoped_item_touches_the_other_side() -> void:
	var catalogue: Dictionary = _catalogue()
	var state: GameState = _run(catalogue, ["crown"])
	var enemy: Unit = state.enemies[0]
	var ally: Unit = state.allies[0]
	assert_int(state.modified_value(ModifierQuery.DAMAGE, 6, enemy, ally)).is_equal(3)
	assert_int(state.modified_value(ModifierQuery.DAMAGE, 6, ally, enemy)).is_equal(6)


func test_with_the_flag_off_the_bag_carries_nothing() -> void:
	var catalogue: Dictionary = _catalogue()
	var state: GameState = _run(catalogue, ["shard"], 5, false)
	var enemy: Unit = state.enemies[0]
	assert_int(state.inventory.placed.size()).is_equal(1)
	assert_int(state.modified_value(ModifierQuery.DAMAGE, 5, state.allies[0], enemy)).is_equal(5)
#endregion
