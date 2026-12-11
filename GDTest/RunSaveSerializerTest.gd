class_name RunSaveSerializerTest
extends GdUnitTestSuite
## Locks the run snapshot (Core/Save/RunSaveSerializer.gd) against the property that makes it
## useful: a run read back from its dictionary *is* the run that was written.
##
## Three kinds of check, because three different failures were possible:
##
## - **fidelity** - the board, both piles, the merge table, the bag, the counters and the rolled
##   intents all come back, so a resume does not quietly hand the player a different fight;
## - **bits** - a generator state above 2^53 survives the trip through JSON text. A snapshot that
##   rounds it comes back claiming the same seed while drawing different numbers, which is the one
##   corruption nothing would ever report;
## - **refusal** - a file from another schema, with no board or with no deck is refused instead of
##   being half-read into a playable-looking run.

#region Constants
const SEED: int = 20260214
## 2^53: the first value a JSON number cannot represent as an integer, so the first one a
## snapshot has to carry as text.
const JSON_SAFE_LIMIT: int = 9007199254740992
## The shipped bag cell an item is moved to, so the round trip has a turned piece to prove.
const MOVED_ORIGIN: Vector2i = Vector2i(3, 4)
const MOVED_ROTATION: int = 1
#endregion


#region Harness
func _db() -> GameDatabase:
	return DataLoader.db()


func _config() -> Dictionary:
	var config: Dictionary = _db().config.duplicate()
	config["flag_definitions"] = _db().flags
	config["flag_overrides"] = {RunRng.FLAG: true}
	config["seed"] = SEED
	return config


func _ally_units() -> Array[UnitData]:
	var units: Array[UnitData] = []
	for unit_id: String in ["striker", "healer", "buff"]:
		var unit: UnitData = _db().get_unit(unit_id)
		if unit != null:
			units.append(unit)
	return units


func _enemy_units_for(wave_index: int) -> Array[UnitData]:
	var units: Array[UnitData] = []
	var raw: Variant = _db().waves[wave_index]
	if raw is Array:
		var entries: Array = raw
		for entry: Variant in entries:
			if entry is UnitData:
				var unit: UnitData = entry
				units.append(unit)
	return units


# A run in the middle of a turn: cards in every pile, a merge on the table, a spawned token, a
# turned item in the bag, statuses on both sides and a roll already made for each enemy.
func _mid_turn_run() -> GameState:
	var state: GameState = GameState.new()
	state.set_run_seed(SEED)
	state.apply_config(_config())
	state.wave_definitions = _db().waves
	state.initialize_allies(_ally_units())
	state.initialize_enemies(_enemy_units_for(0))
	state.build_deck()
	state.turn_number = 3
	state.actions_left = 2
	state.merges_left = 1
	state.next_skill_bonus = 2
	state.dice_size_modifier = 1
	state.draw_cards_to_limit()
	state.try_merge(state.hand[0], state.hand[1])
	var token: Card = state.spawn_debug_card(9)
	state.hand.append(token)
	state.allies[0].current_hp = 7
	state.allies[0].shield = 4
	state.allies[0].moxie = 11
	state.allies[0].ult_used_this_turn = true
	state.allies[0].value_modifier = -2
	state.allies[0].apply_status(Unit.STATUS_REGENERATION, 2)
	state.enemies[0].apply_status(Unit.STATUS_GLOOM, 3)
	state.enemies[0].current_hp = 3
	state.grant_item("whetstone")
	var moved: PlacedItem = state.grant_item("banner")
	if moved != null:
		state.move_inventory_item(moved.instance_id, MOVED_ORIGIN, MOVED_ROTATION)
	state.grant_item("luck_stone")
	state.rng_for(RunRng.STREAM_ENEMY_INTENT).randi()
	state.rng_for(RunRng.STREAM_ENEMY_TARGET).randi()
	return state


func _intents_for(state: GameState) -> Array[EnemyIntent]:
	var intents: Array[EnemyIntent] = []
	var sides: int = maxi(1, state.get_dice_size(state.turn_number))
	for enemy: Unit in state.enemies:
		var roll: int = DiceRoller.roll(sides, state.rng_for(RunRng.STREAM_ENEMY_INTENT))
		intents.append(EnemyIntent.new(enemy, roll, state))
	return intents


# Through the text a real save goes through, because that is where a 64-bit value loses its bits and
# where an `int` becomes a `float`.
func _round_trip(state: GameState, intents: Array[EnemyIntent]) -> RunSaveSerializer.RestoredRun:
	var snapshot: Dictionary = RunSaveSerializer.serialize(state, intents, _db().balance_hash)
	return RunSaveSerializer.deserialize(_through_text(snapshot), _db(), _config())


func _through_text(snapshot: Dictionary) -> Dictionary:
	var parsed: Variant = JSON.parse_string(JSON.stringify(snapshot))
	assert_bool(parsed is Dictionary).is_true()
	var reloaded: Dictionary = parsed
	return reloaded


func _unit_signature(unit: Unit) -> String:
	var statuses: PackedStringArray = PackedStringArray()
	for key: Variant in unit.statuses.keys():
		var entry: Variant = unit.statuses[key]
		var count: int = 0
		if entry is Dictionary:
			var fields: Dictionary = entry
			count = fields.get("count", 0)
		statuses.append("%s=%d" % [str(key), count])
	statuses.sort()
	return "%s|%d/%d|sh%d|mx%d/%d|ult%d|mod%d|%s" % [
		unit.data.unit_id, unit.current_hp, unit.max_hp, unit.shield,
		unit.moxie, unit.max_moxie, 1 if unit.ult_used_this_turn else 0,
		unit.value_modifier, ",".join(statuses),
	]


func _pile_signature(cards: Array[Card]) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for card: Card in cards:
		parts.append("%d:%d:%d%d:%d:%d" % [
			card.id, card.current_value,
			1 if card.is_merged else 0, 1 if card.is_double_merged else 0,
			card.value_buff, card.value_debuff,
		])
	return ",".join(parts)


func _value_signature(cards: Array[Card]) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for card: Card in cards:
		parts.append(str(card.current_value))
	return ",".join(parts)


func _merge_signature(state: GameState) -> String:
	var parts: PackedStringArray = PackedStringArray()
	var table: Dictionary = state.merge_table()
	for key: Variant in table.keys():
		if not (key is Card):
			continue
		var merged: Card = key
		var sources: PackedStringArray = PackedStringArray()
		var raw: Variant = table[key]
		if raw is Array:
			var entries: Array = raw
			for entry: Variant in entries:
				if entry is Card:
					var source: Card = entry
					sources.append(str(source.current_value))
		parts.append("%d->[%s]" % [merged.current_value, ",".join(sources)])
	parts.sort()
	return "|".join(parts)


func _bag_signature(state: GameState) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for instance: PlacedItem in state.inventory.placed:
		parts.append("placed:%s:%d,%d:%d" % [
			instance.item_id, instance.origin.x, instance.origin.y, instance.rotation,
		])
	for instance: PlacedItem in state.inventory.stash:
		parts.append("stash:%s:%d" % [instance.item_id, instance.rotation])
	return "|".join(parts)


func _rng_signature(state: GameState) -> String:
	var parts: PackedStringArray = PackedStringArray()
	parts.append("single:%d" % state.rng.state)
	var streams: Dictionary = state.rng_streams()
	var names: Array = streams.keys()
	names.sort()
	for key: Variant in names:
		var raw: Variant = streams[key]
		if raw is RandomNumberGenerator:
			var generator: RandomNumberGenerator = raw
			parts.append("%s:%d" % [str(key), generator.state])
	return "|".join(parts)


func _instance_of(state: GameState, item_id: String) -> PlacedItem:
	for instance: PlacedItem in state.inventory.all_instances():
		if instance.item_id == item_id:
			return instance
	return null


# What each socketed item resolves with, read the way the pipeline reads it. A banked growth that
# failed to travel shows up here as a different item, where comparing the bag's book-keeping alone
# would only prove a dictionary key survived.
func _socket_numbers(state: GameState) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for instance: PlacedItem in state.inventory.all_instances():
		if instance.socket_count() <= 0 or not instance.has_stone_in(0):
			continue
		var definition: ItemDefinition = state.item_definition(instance.item_id)
		if definition == null:
			continue
		var stones: Array[ItemDefinition] = state.inventory.socketed_definitions(
			instance, state.item_definitions()
		)
		var numbers: Dictionary = StoneEffect.effective_modifiers(
			definition, stones, instance.socket_gain
		)
		var keys: Array = numbers.keys()
		keys.sort()
		for raw_key: Variant in keys:
			parts.append("%s.%s=%d" % [
				instance.item_id, str(raw_key), ModifierKeys.count(numbers[raw_key]),
			])
	return ",".join(parts)
#endregion


#region Fidelity
func test_round_trip_restores_every_counter_and_the_board() -> void:
	var state: GameState = _mid_turn_run()
	var intents: Array[EnemyIntent] = _intents_for(state)

	var restored: RunSaveSerializer.RestoredRun = _round_trip(state, intents)

	assert_bool(restored.ok).is_true()
	assert_str(restored.error).is_equal("")
	var copy: GameState = restored.state
	assert_object(copy).is_not_null()
	assert_int(copy.run_seed).is_equal(SEED)
	assert_int(copy.turn_number).is_equal(state.turn_number)
	assert_int(copy.actions_left).is_equal(state.actions_left)
	assert_int(copy.merges_left).is_equal(state.merges_left)
	assert_int(copy.next_skill_bonus).is_equal(state.next_skill_bonus)
	assert_int(copy.dice_size_modifier).is_equal(state.dice_size_modifier)
	assert_int(copy.current_wave).is_equal(state.current_wave)
	assert_int(copy.wave_transition_mode).is_equal(state.wave_transition_mode)
	assert_int(copy.deck.size()).is_equal(state.deck.size())
	assert_int(copy.hand.size()).is_equal(state.hand.size())
	assert_str(_pile_signature(copy.deck)).is_equal(_pile_signature(state.deck))
	assert_str(_pile_signature(copy.hand)).is_equal(_pile_signature(state.hand))
	assert_str(_pile_signature(copy.discard)).is_equal(_pile_signature(state.discard))
	assert_int(copy.allies.size()).is_equal(state.allies.size())
	assert_int(copy.enemies.size()).is_equal(state.enemies.size())
	for index: int in state.allies.size():
		assert_str(_unit_signature(copy.allies[index])).is_equal(_unit_signature(state.allies[index]))
	for index: int in state.enemies.size():
		assert_str(_unit_signature(copy.enemies[index])).is_equal(_unit_signature(state.enemies[index]))


func test_round_trip_keeps_the_rolled_intents() -> void:
	var state: GameState = _mid_turn_run()
	var intents: Array[EnemyIntent] = _intents_for(state)

	var restored: RunSaveSerializer.RestoredRun = _round_trip(state, intents)

	assert_int(restored.intents.size()).is_equal(intents.size())
	for index: int in intents.size():
		assert_int(restored.intents[index].raw_dice_value).is_equal(intents[index].raw_dice_value)
		assert_int(restored.intents[index].effective_value).is_equal(intents[index].effective_value)
		assert_object(restored.intents[index].enemy).is_same(restored.state.enemies[index])


func test_round_trip_keeps_the_merge_table() -> void:
	var state: GameState = _mid_turn_run()
	var restored: RunSaveSerializer.RestoredRun = _round_trip(state, _intents_for(state))

	assert_bool(_merge_signature(state).is_empty()).is_false()
	assert_str(_merge_signature(restored.state)).is_equal(_merge_signature(state))


func test_discarding_a_merged_card_unpacks_it_after_a_restore() -> void:
	var state: GameState = _mid_turn_run()
	var restored: RunSaveSerializer.RestoredRun = _round_trip(state, _intents_for(state))
	var merged: Card = null
	for card: Card in restored.state.hand:
		if card.is_merged:
			merged = card
	assert_object(merged).is_not_null()

	var before: int = restored.state.discard.size()
	restored.state.discard_card(merged)

	assert_int(restored.state.discard.size()).is_greater(before)
	assert_bool(restored.state.hand.has(merged)).is_false()


func test_a_spawned_token_stays_ephemeral_after_a_restore() -> void:
	var state: GameState = _mid_turn_run()
	var restored: RunSaveSerializer.RestoredRun = _round_trip(state, _intents_for(state))
	var token: Card = null
	for card: Card in restored.state.hand:
		if card.base_value == 9:
			token = card
	assert_object(token).is_not_null()

	var before: int = restored.state.discard.size()
	restored.state.discard_card(token)

	assert_int(restored.state.discard.size()).is_equal(before)


func test_round_trip_keeps_the_bag_cell_for_cell() -> void:
	var state: GameState = _mid_turn_run()
	var restored: RunSaveSerializer.RestoredRun = _round_trip(state, _intents_for(state))

	assert_str(_bag_signature(restored.state)).is_equal(_bag_signature(state))
	assert_int(restored.state.inventory.width).is_equal(state.inventory.width)
	assert_int(restored.state.inventory.height).is_equal(state.inventory.height)
	assert_int(restored.state.modifiers.size()).is_equal(state.modifiers.size())


func test_a_run_saved_after_a_play_keeps_the_played_pile() -> void:
	var state: GameState = _mid_turn_run()
	assert_bool(state.play_card_on_ally(state.hand[0], state.allies[0])).is_true()
	assert_int(state.played_this_turn.size()).is_equal(1)

	var restored: RunSaveSerializer.RestoredRun = _round_trip(state, _intents_for(state))

	assert_bool(restored.ok).is_true()
	assert_str(_pile_signature(restored.state.played_this_turn)).is_equal(
		_pile_signature(state.played_this_turn)
	)
	assert_int(restored.state.actions_left).is_equal(state.actions_left)


func test_the_turn_cleanup_after_a_restore_unpacks_what_was_played() -> void:
	var state: GameState = _mid_turn_run()
	var merged: Card = null
	for card: Card in state.hand:
		if card.is_merged:
			merged = card
	assert_object(merged).is_not_null()
	assert_bool(state.play_card_on_ally(merged, state.allies[0])).is_true()
	var before_discard: int = state.discard.size()

	var restored: RunSaveSerializer.RestoredRun = _round_trip(state, _intents_for(state))
	assert_bool(restored.ok).is_true()

	restored.state.end_player_turn_cleanup()

	assert_int(restored.state.played_this_turn.size()).is_equal(0)
	assert_int(restored.state.discard.size()).is_greater(before_discard)


func test_a_socketed_stone_and_its_banked_growth_survive_the_trip() -> void:
	var state: GameState = _mid_turn_run()
	var host: PlacedItem = state.grant_item("warblade")
	var stone: PlacedItem = state.grant_item("luck_stone")
	assert_object(host).is_not_null()
	assert_object(stone).is_not_null()
	assert_bool(InventorySockets.socket(state, host.instance_id, stone.instance_id, 0)).is_true()
	# A capped proc that has already grown the item. The growth is part of the run, so the number
	# the resumed item resolves with has to carry it - and through `StoneEffect`, not just the
	# dictionary the instance keeps it in.
	host.socket_gain[StoneEffect.BANK_STAT + "damage_dealt_flat"] = 3
	var numbers: String = _socket_numbers(state)
	assert_bool(numbers.is_empty()).is_false()

	var restored: RunSaveSerializer.RestoredRun = _round_trip(state, _intents_for(state))

	assert_bool(restored.ok).is_true()
	var copy: PlacedItem = _instance_of(restored.state, "warblade")
	assert_object(copy).is_not_null()
	assert_int(copy.slot_at(0)).is_equal(stone.instance_id)
	var held: PlacedItem = restored.state.inventory.find(copy.slot_at(0))
	assert_object(held).is_not_null()
	assert_str(held.item_id).is_equal("luck_stone")
	assert_str(_socket_numbers(restored.state)).is_equal(numbers)
#endregion


#region Bits
func test_round_trip_keeps_a_generator_state_json_cannot_hold() -> void:
	var state: GameState = _mid_turn_run()
	var guard: int = 0
	while absi(state.rng.state) < JSON_SAFE_LIMIT and guard < 8192:
		state.rng.randi()
		guard += 1
	assert_bool(absi(state.rng.state) >= JSON_SAFE_LIMIT).is_true()

	var restored: RunSaveSerializer.RestoredRun = _round_trip(state, _intents_for(state))

	assert_int(restored.state.rng.state).is_equal(state.rng.state)


func test_a_restored_generator_draws_the_same_numbers() -> void:
	var state: GameState = _mid_turn_run()
	var guard: int = 0
	while absi(state.rng.state) < JSON_SAFE_LIMIT and guard < 8192:
		state.rng.randi()
		guard += 1
	var restored: RunSaveSerializer.RestoredRun = _round_trip(state, _intents_for(state))

	for _i: int in 16:
		assert_int(restored.state.rng.randi()).is_equal(state.rng.randi())


func test_round_trip_keeps_every_named_stream_in_place() -> void:
	var state: GameState = _mid_turn_run()
	var intents: Array[EnemyIntent] = _intents_for(state)
	state.rng_for(RunRng.STREAM_DECK).randi()
	state.rng_for(RunRng.STREAM_DEBUG).randi()
	var original: String = _rng_signature(state)
	assert_int(state.rng_streams().size()).is_greater(0)

	var restored: RunSaveSerializer.RestoredRun = _round_trip(state, intents)

	assert_str(_rng_signature(restored.state)).is_equal(original)


func test_a_restored_run_continues_the_same_draw_sequence() -> void:
	var state: GameState = _mid_turn_run()
	var restored: RunSaveSerializer.RestoredRun = _round_trip(state, _intents_for(state))

	var original_draw: Array[Card] = state.draw_cards_to_limit()
	var resumed_draw: Array[Card] = restored.state.draw_cards_to_limit()

	assert_int(resumed_draw.size()).is_equal(original_draw.size())
	assert_str(_value_signature(resumed_draw)).is_equal(_value_signature(original_draw))
	assert_str(_value_signature(restored.state.deck)).is_equal(_value_signature(state.deck))


func test_a_card_built_after_a_restore_never_reuses_a_loaded_id() -> void:
	var state: GameState = _mid_turn_run()
	var restored: RunSaveSerializer.RestoredRun = _round_trip(state, _intents_for(state))
	var taken: Dictionary = {}
	for card: Card in restored.state.hand:
		taken[card.id] = true
	for card: Card in restored.state.deck:
		taken[card.id] = true
	for card: Card in restored.state.discard:
		taken[card.id] = true

	var fresh: Card = Card.new(2)

	assert_bool(taken.has(fresh.id)).is_false()


func test_an_id_held_only_by_a_merge_source_is_not_handed_out_again() -> void:
	var state: GameState = _mid_turn_run()
	var merged: Card = null
	for key: Variant in state.merge_table().keys():
		if key is Card:
			merged = key
			break
	assert_object(merged).is_not_null()
	var sources: Array = state.merge_table()[merged]
	assert_int(sources.size()).is_greater(1)
	var source: Card = sources[0]
	# The source sits in nothing but the merge table, and it outranks every card on the board -
	# what a save from a build whose newest card had just been merged into it looks like.
	source.id = Card.new(1).id + 1000

	var restored: RunSaveSerializer.RestoredRun = _round_trip(state, _intents_for(state))

	assert_bool(restored.ok).is_true()
	assert_int(Card.new(2).id).is_greater(source.id)
#endregion


#region Refusal
func test_an_empty_snapshot_is_refused() -> void:
	var restored: RunSaveSerializer.RestoredRun = RunSaveSerializer.deserialize({}, _db(), _config())

	assert_bool(restored.ok).is_false()
	assert_bool(restored.error.is_empty()).is_false()
	assert_object(restored.state).is_null()


func test_a_snapshot_from_another_schema_is_refused() -> void:
	var state: GameState = _mid_turn_run()
	var snapshot: Dictionary = RunSaveSerializer.serialize(state, _intents_for(state), _db().balance_hash)
	snapshot[RunSaveSerializer.KEY_SCHEMA_VERSION] = RunSaveSerializer.SCHEMA_VERSION + 1

	var restored: RunSaveSerializer.RestoredRun = \
		RunSaveSerializer.deserialize(_through_text(snapshot), _db(), _config())

	assert_bool(restored.ok).is_false()
	assert_bool(restored.error.contains("schema")).is_true()


func test_a_snapshot_with_no_run_block_is_refused() -> void:
	var state: GameState = _mid_turn_run()
	var snapshot: Dictionary = RunSaveSerializer.serialize(state, _intents_for(state), _db().balance_hash)
	snapshot.erase(RunSaveSerializer.KEY_RUN)

	var restored: RunSaveSerializer.RestoredRun = \
		RunSaveSerializer.deserialize(_through_text(snapshot), _db(), _config())

	assert_bool(restored.ok).is_false()


func test_a_snapshot_with_an_empty_board_is_refused() -> void:
	var state: GameState = _mid_turn_run()
	var snapshot: Dictionary = RunSaveSerializer.serialize(state, _intents_for(state), _db().balance_hash)
	snapshot[RunSaveSerializer.KEY_UNITS] = {"allies": [], "enemies": []}

	var restored: RunSaveSerializer.RestoredRun = \
		RunSaveSerializer.deserialize(_through_text(snapshot), _db(), _config())

	assert_bool(restored.ok).is_false()
	assert_bool(restored.error.contains("board")).is_true()


func test_a_snapshot_with_no_cards_is_refused() -> void:
	var state: GameState = _mid_turn_run()
	var snapshot: Dictionary = RunSaveSerializer.serialize(state, _intents_for(state), _db().balance_hash)
	snapshot[RunSaveSerializer.KEY_CARD_SETS] = {"deck": [], "hand": [], "discard": []}

	var restored: RunSaveSerializer.RestoredRun = \
		RunSaveSerializer.deserialize(_through_text(snapshot), _db(), _config())

	assert_bool(restored.ok).is_false()
	assert_bool(restored.error.contains("deck")).is_true()


func test_a_snapshot_whose_only_cards_were_played_is_read() -> void:
	var state: GameState = _mid_turn_run()
	assert_bool(state.play_card_on_ally(state.hand[0], state.allies[0])).is_true()
	var snapshot: Dictionary = RunSaveSerializer.serialize(state, _intents_for(state), _db().balance_hash)
	var sets: Dictionary = snapshot[RunSaveSerializer.KEY_CARD_SETS]
	# Every pile the turn cleanup has not reached yet is empty, so the played table holds the only
	# cards this run has left. That is a legitimate save, and the guard must not refuse it.
	snapshot[RunSaveSerializer.KEY_CARD_SETS] = {
		"deck": [], "hand": [], "discard": [],
		"played": sets.get("played", []),
	}

	var restored: RunSaveSerializer.RestoredRun = \
		RunSaveSerializer.deserialize(_through_text(snapshot), _db(), _config())

	assert_bool(restored.ok).is_true()
	assert_int(restored.state.played_this_turn.size()).is_greater(0)
	assert_int(restored.state.deck.size()).is_equal(0)
	assert_int(restored.state.hand.size()).is_equal(0)


func test_a_snapshot_from_another_balance_patch_is_read_and_flagged() -> void:
	var state: GameState = _mid_turn_run()
	var snapshot: Dictionary = RunSaveSerializer.serialize(state, _intents_for(state), "some-other-balance")

	var restored: RunSaveSerializer.RestoredRun = \
		RunSaveSerializer.deserialize(_through_text(snapshot), _db(), _config())

	assert_bool(restored.ok).is_true()
	assert_bool(restored.balance_mismatch).is_true()
	assert_bool(RunSaveSerializer.is_stale(snapshot, _db().balance_hash)).is_true()
	assert_bool(RunSaveSerializer.is_stale(snapshot, "some-other-balance")).is_false()
	assert_bool(RunSaveSerializer.describe(snapshot).is_empty()).is_false()
#endregion

