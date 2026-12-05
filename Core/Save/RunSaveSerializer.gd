class_name RunSaveSerializer
extends RefCounted
## Turns one run into a plain dictionary and a plain dictionary back into a run.
##
## ADR-0001 is what makes this a serializer rather than a scene dump: `GameState`, `Unit`,
## `Card`, `EnemyIntent` and `GridInventory` are `RefCounted` data with no nodes, so the whole
## of a run is values - the board, the two piles and the played pile, the merge table, the
## shared bag, the rolled intents, the turn counters and the exact position of every seeded
## generator. Nothing here reaches for the tree, the filesystem or a renderer, so a snapshot
## round-trips inside a headless test.
##
## Two rules the format keeps, because both were silent-corruption traps:
##
## - **64-bit values travel as decimal strings.** JSON numbers parse as IEEE-754 doubles, so a
##   `RandomNumberGenerator.state` above 2^53 would come back with its low bits rounded and the
##   resumed run would draw different rolls while still reporting the same seed.
## - **The merge table travels inside the cards.** A merged card *is* the tree of the base cards
##   it will unpack into, so each card carries its own `sources` and a hand saved mid-merge comes
##   back mid-merge. A tester-spawned card carries an empty `sources` list, which is exactly what
##   keeps it ephemeral after a resume.
##
## The flag assignment is deliberately *not* stored: it is derived from the run seed by
## `GameState.apply_config()`, so re-deriving it on restore reproduces the same assignment, and
## a balance change that re-rolls a cohort cannot be masked by a stale snapshot.
##
## The shape:
##
##     {schema_version, saved_at_unix, balance_hash, checkpoint, debug_tainted,
##      run: {run_seed, turn_number, current_wave, actions_left, merges_left, next_skill_bonus,
##            dice_size_modifier, max_hand_size, actions_per_turn, merges_per_turn,
##            wave_transition_mode, dice_progression, decklist},
##      rng: {single: {seed, state}, streams: {name: {seed, state}}},
##      units: {allies: [unit], enemies: [unit]},
##      card_sets: {deck: [card], hand: [card], discard: [card], played: [card]},
##      intents: [{enemy_index, raw_dice_value}],
##      inventory: {width, height, next_instance_id, placed: [item], stash: [item]}}


## A snapshot read back from disk: the run it describes, or why it was refused.
class RestoredRun extends RefCounted:
	## True once every block was read; `state` is safe to play when it is.
	var ok: bool = false
	## What refused the snapshot when `ok` is false - the line the offer surface logs.
	var error: String = ""
	## The rebuilt run, ready for `GameManager.resume_game()`.
	var state: GameState = null
	## The enemy intents that were showing when the snapshot was taken.
	var intents: Array[EnemyIntent] = []
	## True when the snapshot was written under different balance numbers.
	var balance_mismatch: bool = false
	## True when the run was already debug-tainted, so it stays out of the balance views.
	var debug_tainted: bool = false


#region Constants
## Bumped when the shape above changes in a way an older file cannot satisfy. A snapshot from
## another version is refused rather than half-read.
const SCHEMA_VERSION: int = 1
const KEY_SCHEMA_VERSION: String = "schema_version"
const KEY_SAVED_AT: String = "saved_at_unix"
const KEY_BALANCE_HASH: String = "balance_hash"
const KEY_CHECKPOINT: String = "checkpoint"
const KEY_DEBUG_TAINTED: String = "debug_tainted"
const KEY_RUN: String = "run"
const KEY_RNG: String = "rng"
const KEY_UNITS: String = "units"
const KEY_CARD_SETS: String = "card_sets"
const KEY_INTENTS: String = "intents"
const KEY_INVENTORY: String = "inventory"
## The only moment this build takes a checkpoint at: the player is deciding, so the board, the
## hand and the intents agree with each other.
const CHECKPOINT_PLAYER_PHASE: String = "player_phase"
## The locale key and the English source of the line the offer draws. A key with no translation
## draws the source, so an untranslated build reads exactly as it shipped.
const DETAIL_KEY: String = "ui.resume_run.detail"
const DETAIL_SOURCE: String = "Wave %d, turn %d, %d card(s) in hand."
#endregion


#region Public Methods
## The snapshot for one run, as a dictionary `JSON.stringify()` can write.
static func serialize(
	state: GameState,
	intents: Array[EnemyIntent],
	balance_hash: String,
	debug_tainted: bool = false
) -> Dictionary:
	if state == null:
		return {}
	return {
		KEY_SCHEMA_VERSION: SCHEMA_VERSION,
		KEY_SAVED_AT: Time.get_unix_time_from_system(),
		KEY_BALANCE_HASH: balance_hash,
		KEY_CHECKPOINT: CHECKPOINT_PLAYER_PHASE,
		KEY_DEBUG_TAINTED: debug_tainted,
		KEY_RUN: _serialize_run(state),
		KEY_RNG: _serialize_rng(state),
		KEY_UNITS: {
			"allies": _serialize_units(state.allies),
			"enemies": _serialize_units(state.enemies),
		},
		KEY_CARD_SETS: {
			"deck": _serialize_cards(state.deck, state.merge_table()),
			"hand": _serialize_cards(state.hand, state.merge_table()),
			"discard": _serialize_cards(state.discard, state.merge_table()),
			"played": _serialize_cards(state.played_this_turn, state.merge_table()),
		},
		KEY_INTENTS: _serialize_intents(state, intents),
		KEY_INVENTORY: _serialize_inventory(state.inventory),
	}


## Rebuilds the run a snapshot describes against the *current* balance numbers and data.
##
## `config` is the same dictionary `setup_game()` applies, so a resumed run reads today's
## settings, items and flags; anything the snapshot pinned that a config edit has since moved
## (the hand limit, the dice progression) is restored on top of it. Returns a `RestoredRun`
## whose `ok` says whether the snapshot could be trusted at all.
static func deserialize(data: Dictionary, db: GameDatabase, config: Dictionary = {}) -> RestoredRun:
	var result: RestoredRun = RestoredRun.new()
	if data.is_empty():
		result.error = "the snapshot is empty"
		return result
	var version: int = _int_of(data.get(KEY_SCHEMA_VERSION, 0), 0)
	if version != SCHEMA_VERSION:
		result.error = "snapshot schema %d is not the %d this build reads" % [version, SCHEMA_VERSION]
		return result
	var run: Dictionary = _dict_of(data.get(KEY_RUN, {}))
	if run.is_empty():
		result.error = "the snapshot carries no run block"
		return result

	var state: GameState = GameState.new()
	state.set_run_seed(_int_of(run.get("run_seed", 0), 0))
	state.apply_config(_settings_for(db, config))
	_restore_run(state, run)
	if db != null:
		state.wave_definitions = db.waves

	_restore_units_into(state, _dict_of(data.get(KEY_UNITS, {})), db)
	if state.allies.is_empty() or state.enemies.is_empty():
		result.error = "the snapshot's board is empty"
		return result

	if not _restore_card_sets(state, _dict_of(data.get(KEY_CARD_SETS, {}))):
		result.error = "the snapshot's deck is unreadable"
		return result
	_restore_rng(state, _dict_of(data.get(KEY_RNG, {})))
	_restore_inventory(state, _dict_of(data.get(KEY_INVENTORY, {})), state.item_definitions())
	state.sync_inventory_modifiers()
	# Intents last: their effective value resolves through the modifier pipeline, so the bag
	# has to be back in place before they are rebuilt or the preview would promise a number the
	# board no longer uses.
	result.intents = _restore_intents(state, _array_of(data.get(KEY_INTENTS, [])))
	result.debug_tainted = _bool_of(data.get(KEY_DEBUG_TAINTED, false), false)
	result.balance_mismatch = _is_balance_mismatch(data, db)
	result.state = state
	result.ok = true
	return result


## One line naming the run a snapshot holds, for the offer surface. Empty when it holds none.
static func describe(snapshot: Dictionary) -> String:
	var run: Dictionary = _dict_of(snapshot.get(KEY_RUN, {}))
	if run.is_empty():
		return ""
	var wave: int = _int_of(run.get("current_wave", 0), 0) + 1
	var turn: int = _int_of(run.get("turn_number", 0), 0) + 1
	var sets: Dictionary = _dict_of(snapshot.get(KEY_CARD_SETS, {}))
	var hand: int = _array_of(sets.get("hand", [])).size()
	var line: String = TranslationLoader.translate_key(DETAIL_KEY, DETAIL_SOURCE)
	return line % [maxi(1, wave), maxi(1, turn), hand]


## True when a snapshot was written under different balance numbers than `balance_hash`. The
## caller decides what to say about it; resuming is still allowed, because losing the run is the
## worse answer.
static func is_stale(snapshot: Dictionary, balance_hash: String) -> bool:
	if balance_hash.is_empty():
		return false
	var stored: String = _string_of(snapshot.get(KEY_BALANCE_HASH, ""))
	return not stored.is_empty() and stored != balance_hash
#endregion


#region Private Methods
static func _settings_for(db: GameDatabase, config: Dictionary) -> Dictionary:
	if not config.is_empty():
		return config
	if db != null:
		return db.config
	return {}


static func _serialize_run(state: GameState) -> Dictionary:
	return {
		"run_seed": str(state.run_seed),
		"turn_number": state.turn_number,
		"current_wave": state.current_wave,
		"actions_left": state.actions_left,
		"merges_left": state.merges_left,
		"next_skill_bonus": state.next_skill_bonus,
		"dice_size_modifier": state.dice_size_modifier,
		"max_hand_size": state.max_hand_size,
		"actions_per_turn": state.actions_per_turn,
		"merges_per_turn": state.merges_per_turn,
		"wave_transition_mode": _wave_mode_name(state.wave_transition_mode),
		"dice_progression": state.turn_dice_progression.duplicate(),
		"decklist": state.CURRENT_DECKLIST.duplicate(true),
	}


static func _restore_run(state: GameState, run: Dictionary) -> void:
	state.turn_number = maxi(0, _int_of(run.get("turn_number", 0), 0))
	state.current_wave = maxi(0, _int_of(run.get("current_wave", 0), 0))
	state.actions_left = maxi(0, _int_of(run.get("actions_left", 0), 0))
	state.merges_left = maxi(0, _int_of(run.get("merges_left", 0), 0))
	state.next_skill_bonus = _int_of(run.get("next_skill_bonus", 0), 0)
	state.dice_size_modifier = _int_of(run.get("dice_size_modifier", 0), 0)
	state.max_hand_size = maxi(1, _int_of(run.get("max_hand_size", state.max_hand_size), state.max_hand_size))
	state.actions_per_turn = maxi(0, _int_of(run.get("actions_per_turn", state.actions_per_turn), state.actions_per_turn))
	state.merges_per_turn = maxi(0, _int_of(run.get("merges_per_turn", state.merges_per_turn), state.merges_per_turn))
	state.wave_transition_mode = _wave_mode_from_name(_string_of(run.get("wave_transition_mode", ""), ""))

	var progression: Array[int] = []
	for entry: Variant in _array_of(run.get("dice_progression", [])):
		progression.append(_int_of(entry, 0))
	if not progression.is_empty():
		state.set_dice_progression(progression)

	var decklist: Array = _array_of(run.get("decklist", []))
	if not decklist.is_empty():
		state.CURRENT_DECKLIST = decklist.duplicate(true)


static func _wave_mode_name(mode: int) -> String:
	for key: Variant in GameState.WAVE_MODE_MAP.keys():
		var name: String = str(key)
		var mapped: int = GameState.WAVE_MODE_MAP[key]
		if mapped == mode:
			return name
	return "full_turn"


static func _wave_mode_from_name(name: String) -> int:
	var mode: Variant = GameState.WAVE_MODE_MAP.get(name, null)
	if mode is int:
		var found: int = mode
		return found
	return GameState.WaveTransition.FULL_TURN


static func _serialize_rng(state: GameState) -> Dictionary:
	var streams: Dictionary = {}
	for key: Variant in state.rng_streams().keys():
		var raw: Variant = state.rng_streams()[key]
		if raw is RandomNumberGenerator:
			var generator: RandomNumberGenerator = raw
			streams[str(key)] = _serialize_generator(generator)
	var position: Array[int] = state.single_rng_position()
	return {
		"single": {
			"seed": str(position[0]),
			"state": str(position[1]),
		},
		"streams": streams,
	}


static func _restore_rng(state: GameState, data: Dictionary) -> void:
	var single: Dictionary = _dict_of(data.get("single", {}))
	if not single.is_empty():
		state.restore_single_rng(
			_int_of(single.get("seed", 0), 0),
			_int_of(single.get("state", 0), 0)
		)
	var streams: Dictionary = _dict_of(data.get("streams", {}))
	for key: Variant in streams.keys():
		var generator: RandomNumberGenerator = RandomNumberGenerator.new()
		_restore_generator(generator, _dict_of(streams[key]))
		state.store_rng_stream(str(key), generator)


static func _serialize_generator(generator: RandomNumberGenerator) -> Dictionary:
	return {"seed": str(generator.seed), "state": str(generator.state)}


# Seed *then* state: assigning a seed is what resets the state the engine derives from it, so
# the reverse order would silently restart the stream at the top of its sequence.
static func _restore_generator(generator: RandomNumberGenerator, data: Dictionary) -> void:
	if data.is_empty():
		return
	generator.seed = _int_of(data.get("seed", 0), 0)
	generator.state = _int_of(data.get("state", 0), 0)


static func _serialize_units(units: Array[Unit]) -> Array:
	var serialized: Array = []
	for unit: Unit in units:
		if unit == null:
			continue
		serialized.append(_serialize_unit(unit))
	return serialized


static func _serialize_unit(unit: Unit) -> Dictionary:
	var statuses: Dictionary = {}
	for key: Variant in unit.statuses.keys():
		var entry: Dictionary = _dict_of(unit.statuses[key])
		statuses[str(key)] = {
			"count": _int_of(entry.get("count", 0), 0),
			"count_mode": _string_of(entry.get("count_mode", "")),
			"is_debuff": _bool_of(entry.get("is_debuff", false), false),
		}
	var unit_id: String = ""
	var display_name: String = ""
	if unit.data != null:
		unit_id = unit.data.unit_id
		display_name = unit.data.display_name
	return {
		"unit_id": unit_id,
		"display_name": display_name,
		"is_ally": unit.is_ally,
		"slot_index": unit.slot_index,
		"current_hp": unit.current_hp,
		"max_hp": unit.max_hp,
		"shield": unit.shield,
		"moxie": unit.moxie,
		"max_moxie": unit.max_moxie,
		"ult_used_this_turn": unit.ult_used_this_turn,
		"value_modifier": unit.value_modifier,
		"statuses": statuses,
	}


static func _restore_units_into(state: GameState, units: Dictionary, db: GameDatabase) -> void:
	state.allies = _restore_units(_array_of(units.get("allies", [])), true, db)
	state.enemies = _restore_units(_array_of(units.get("enemies", [])), false, db)


static func _restore_units(entries: Array, is_ally: bool, db: GameDatabase) -> Array[Unit]:
	var units: Array[Unit] = []
	for raw: Variant in entries:
		if not (raw is Dictionary):
			continue
		var entry: Dictionary = raw
		var data: UnitData = _unit_data_for(entry, is_ally, db)
		var unit: Unit = Unit.new(data, _int_of(entry.get("slot_index", units.size()), units.size()))
		_restore_unit_fields(unit, entry)
		units.append(unit)
	return units


# Every unit gets its own copy of its template: a wave override (a renamed, tougher variant) lives
# on the template the wave built, so writing a restored name onto the shared one would leak.
static func _unit_data_for(entry: Dictionary, is_ally: bool, db: GameDatabase) -> UnitData:
	var unit_id: String = _string_of(entry.get("unit_id", ""))
	var template: UnitData = null
	if db != null and not unit_id.is_empty():
		template = db.get_unit(unit_id)
	if template == null:
		var fallback: UnitData = UnitData.new()
		fallback.unit_id = unit_id
		fallback.display_name = _string_of(entry.get("display_name", unit_id), unit_id)
		fallback.max_hp = maxi(1, _int_of(entry.get("max_hp", 1), 1))
		fallback.max_moxie = maxi(1, _int_of(entry.get("max_moxie", 20), 20))
		fallback.is_enemy = not is_ally
		return fallback
	var clone: UnitData = _clone_unit(template)
	clone.display_name = _string_of(entry.get("display_name", clone.display_name), clone.display_name)
	return clone


static func _clone_unit(original: UnitData) -> UnitData:
	var clone: UnitData = UnitData.new()
	clone.unit_id = original.unit_id
	clone.display_name = original.display_name
	clone.max_hp = original.max_hp
	clone.portrait = original.portrait
	clone.skill_1 = original.skill_1
	clone.skill_2 = original.skill_2
	clone.ultimate = original.ultimate
	clone.max_moxie = original.max_moxie
	clone.is_enemy = original.is_enemy
	return clone


static func _restore_unit_fields(unit: Unit, entry: Dictionary) -> void:
	unit.max_hp = maxi(1, _int_of(entry.get("max_hp", unit.max_hp), unit.max_hp))
	unit.current_hp = clampi(_int_of(entry.get("current_hp", unit.max_hp), unit.max_hp), 0, unit.max_hp)
	unit.shield = maxi(0, _int_of(entry.get("shield", 0), 0))
	unit.max_moxie = maxi(1, _int_of(entry.get("max_moxie", unit.max_moxie), unit.max_moxie))
	unit.moxie = clampi(_int_of(entry.get("moxie", 0), 0), 0, unit.max_moxie)
	unit.ult_used_this_turn = _bool_of(entry.get("ult_used_this_turn", false), false)
	unit.value_modifier = _int_of(entry.get("value_modifier", 0), 0)
	unit.statuses.clear()
	var statuses: Dictionary = _dict_of(entry.get("statuses", {}))
	for key: Variant in statuses.keys():
		var saved: Dictionary = _dict_of(statuses[key])
		var count: int = _int_of(saved.get("count", 0), 0)
		if count <= 0:
			continue
		unit.statuses[str(key)] = {
			"count": count,
			"count_mode": _string_of(saved.get("count_mode", Unit.DEFAULT_COUNT_MODE), Unit.DEFAULT_COUNT_MODE),
			"is_debuff": _bool_of(saved.get("is_debuff", false), false),
		}


static func _serialize_cards(cards: Array[Card], merge_table: Dictionary) -> Array:
	var serialized: Array = []
	for card: Card in cards:
		if card == null:
			continue
		serialized.append(_serialize_card(card, merge_table))
	return serialized


# One card, plus the tree of base cards it unpacks into when it leaves the hand. `sources` present
# with an empty list is the ephemeral card a tester spawns: it decomposes into nothing, on purpose.
static func _serialize_card(card: Card, merge_table: Dictionary) -> Dictionary:
	var entry: Dictionary = {
		"id": card.id,
		"base_value": card.base_value,
		"current_value": card.current_value,
		"is_merged": card.is_merged,
		"is_double_merged": card.is_double_merged,
		"value_buff": card.value_buff,
		"value_debuff": card.value_debuff,
	}
	if not merge_table.has(card):
		return entry
	var sources: Array = []
	var raw: Variant = merge_table[card]
	if raw is Array:
		var entries: Array = raw
		for source: Variant in entries:
			if source is Card:
				var source_card: Card = source
				sources.append(_serialize_card(source_card, merge_table))
	entry["sources"] = sources
	return entry


static func _restore_card_sets(state: GameState, sets: Dictionary) -> bool:
	var merge_table: Dictionary = {}
	state.deck = _restore_cards(_array_of(sets.get("deck", [])), merge_table)
	state.hand = _restore_cards(_array_of(sets.get("hand", [])), merge_table)
	state.discard = _restore_cards(_array_of(sets.get("discard", [])), merge_table)
	state.played_this_turn = _restore_cards(_array_of(sets.get("played", [])), merge_table)
	# A hand that emptied every pile it owns into `played_this_turn` is a real snapshot: the turn
	# cleanup has not run yet, so those cards are the run's only ones. Refusing it would drop a
	# legitimate save, which is worse than any of the corruptions this guard is here for.
	if state.deck.is_empty() and state.hand.is_empty() and state.discard.is_empty() \
			and state.played_this_turn.is_empty():
		return false
	state.restore_merge_table(merge_table)
	Card.advance_id_counter_past(_highest_card_id(state, merge_table))
	return true


static func _restore_cards(entries: Array, merge_table: Dictionary) -> Array[Card]:
	var cards: Array[Card] = []
	for raw: Variant in entries:
		if not (raw is Dictionary):
			continue
		var entry: Dictionary = raw
		if entry.is_empty():
			continue
		cards.append(_restore_card(entry, merge_table))
	return cards


static func _restore_card(entry: Dictionary, merge_table: Dictionary) -> Card:
	var base_value: int = maxi(1, _int_of(entry.get("base_value", 1), 1))
	var card: Card = Card.new(base_value)
	card.id = _int_of(entry.get("id", card.id), card.id)
	card.base_value = base_value
	card.current_value = _int_of(entry.get("current_value", base_value), base_value)
	card.is_merged = _bool_of(entry.get("is_merged", false), false)
	card.is_double_merged = _bool_of(entry.get("is_double_merged", false), false)
	card.value_buff = _int_of(entry.get("value_buff", 0), 0)
	card.value_debuff = _int_of(entry.get("value_debuff", 0), 0)
	if not entry.has("sources"):
		return card
	var sources: Array[Card] = []
	for raw: Variant in _array_of(entry.get("sources", [])):
		if raw is Dictionary:
			var source_entry: Dictionary = raw
			if not source_entry.is_empty():
				sources.append(_restore_card(source_entry, merge_table))
	merge_table[card] = sources
	return card


static func _highest_card_id(state: GameState, merge_table: Dictionary) -> int:
	var highest: int = -1
	for card: Card in state.deck:
		highest = maxi(highest, card.id)
	for card: Card in state.hand:
		highest = maxi(highest, card.id)
	for card: Card in state.discard:
		highest = maxi(highest, card.id)
	for card: Card in state.played_this_turn:
		highest = maxi(highest, card.id)
	for key: Variant in merge_table.keys():
		if key is Card:
			var packed: Card = key
			highest = maxi(highest, packed.id)
			highest = maxi(highest, _highest_source_id(merge_table[packed]))
	return highest


# A source card lives nowhere but the merge table, so it is counted on its own: it carries its
# id back onto the board the moment the merge it belongs to is unpacked, and a counter left
# below it would hand the next fresh card an id one of those sources already owns.
static func _highest_source_id(raw: Variant) -> int:
	var highest: int = -1
	if not (raw is Array):
		return highest
	var entries: Array = raw
	for entry: Variant in entries:
		if entry is Card:
			var source: Card = entry
			highest = maxi(highest, source.id)
	return highest


# The intent list as the board showed it. Only the roll is stored: the effective value, the skill it
# picks and whether its condition is met are derived, so a stale one could not disagree with the
# modifiers currently in force.
static func _serialize_intents(state: GameState, intents: Array[EnemyIntent]) -> Array:
	var serialized: Array = []
	for intent: EnemyIntent in intents:
		if intent == null or intent.enemy == null:
			continue
		var index: int = state.enemies.find(intent.enemy)
		if index < 0:
			continue
		serialized.append({
			"enemy_index": index,
			"raw_dice_value": intent.raw_dice_value,
		})
	return serialized


static func _restore_intents(state: GameState, entries: Array) -> Array[EnemyIntent]:
	var intents: Array[EnemyIntent] = []
	for raw: Variant in entries:
		if not (raw is Dictionary):
			continue
		var entry: Dictionary = raw
		var index: int = _int_of(entry.get("enemy_index", -1), -1)
		if index < 0 or index >= state.enemies.size():
			continue
		var enemy: Unit = state.enemies[index]
		if enemy == null or enemy.is_dead:
			continue
		var intent: EnemyIntent = EnemyIntent.new(enemy, _int_of(entry.get("raw_dice_value", 0), 0), state)
		intents.append(intent)
	return intents


static func _serialize_inventory(inventory: GridInventory) -> Dictionary:
	if inventory == null:
		return {}
	return {
		"width": inventory.width,
		"height": inventory.height,
		"next_instance_id": inventory.next_instance_id(),
		"placed": _serialize_instances(inventory, inventory.placed),
		"stash": _serialize_instances(inventory, inventory.stash),
	}


static func _serialize_instances(inventory: GridInventory, instances: Array[PlacedItem]) -> Array:
	var serialized: Array = []
	for instance: PlacedItem in instances:
		if instance == null:
			continue
		serialized.append({
			"instance_id": instance.instance_id,
			"item_id": instance.item_id,
			"origin": [instance.origin.x, instance.origin.y],
			"rotation": instance.rotation,
			"sockets": _serialize_sockets(inventory, instance),
			"socket_gain": instance.socket_gain.duplicate(),
		})
	return serialized


static func _serialize_sockets(inventory: GridInventory, instance: PlacedItem) -> Array:
	var row: Array = []
	for slot: int in instance.socket_count():
		var stone: PlacedItem = inventory.find(instance.slot_at(slot)) if inventory != null else null
		if stone == null:
			row.append({})
			continue
		row.append({"instance_id": stone.instance_id, "item_id": stone.item_id})
	return row


# Rebuilds the bag cell for cell. An instance whose `item_id` this build no longer ships is dropped
# rather than crashing the launch: there is nothing to place and nothing for the pipeline to read.
static func _restore_inventory(state: GameState, data: Dictionary, definitions: Dictionary) -> void:
	if data.is_empty() or state.inventory == null:
		return
	var inventory: GridInventory = state.inventory
	inventory.resize(
		_int_of(data.get("width", GridInventory.DEFAULT_WIDTH), GridInventory.DEFAULT_WIDTH),
		_int_of(data.get("height", GridInventory.DEFAULT_HEIGHT), GridInventory.DEFAULT_HEIGHT)
	)
	inventory.clear()
	_restore_instances(inventory, _array_of(data.get("placed", [])), definitions, true)
	_restore_instances(inventory, _array_of(data.get("stash", [])), definitions, false)
	inventory.restore_next_instance_id(_int_of(data.get("next_instance_id", 1), 1))


static func _restore_instances(
	inventory: GridInventory,
	entries: Array,
	definitions: Dictionary,
	is_placed: bool
) -> void:
	for raw: Variant in entries:
		if not (raw is Dictionary):
			continue
		var entry: Dictionary = raw
		var item_id: String = _string_of(entry.get("item_id", ""))
		var definition: ItemDefinition = ItemDefinition.find(definitions, item_id)
		if definition == null:
			continue
		var instance: PlacedItem = PlacedItem.new(
			_int_of(entry.get("instance_id", 0), 0),
			item_id,
			definition.shape.cells
		)
		instance.rotation = posmod(_int_of(entry.get("rotation", 0), 0), 4)
		var origin: Array = _array_of(entry.get("origin", []))
		if is_placed and origin.size() >= 2:
			instance.origin = Vector2i(_int_of(origin[0], -1), _int_of(origin[1], -1))
		instance.socket_gain = _dict_of(entry.get("socket_gain", {}))
		instance.resize_slots(definition.stone_slots)
		inventory.restore_instance(instance, is_placed)
		_restore_sockets(inventory, instance, _array_of(entry.get("sockets", [])), definitions)


static func _restore_sockets(
	inventory: GridInventory, host: PlacedItem, entries: Array, definitions: Dictionary
) -> void:
	for slot: int in entries.size():
		var raw: Variant = entries[slot]
		if not (raw is Dictionary):
			continue
		var entry: Dictionary = raw
		var item_id: String = _string_of(entry.get("item_id", ""))
		var definition: ItemDefinition = ItemDefinition.find(definitions, item_id)
		if definition == null or not definition.is_stone():
			continue
		var stone: PlacedItem = PlacedItem.new(
			_int_of(entry.get("instance_id", 0), 0), item_id, definition.shape.cells
		)
		inventory.restore_socketed(host, slot, stone)


static func _is_balance_mismatch(data: Dictionary, db: GameDatabase) -> bool:
	if db == null:
		return false
	return is_stale(data, db.balance_hash)


static func _int_of(value: Variant, fallback: int) -> int:
	if value is int:
		var int_value: int = value
		return int_value
	if value is float:
		var float_value: float = value
		return int(float_value)
	if value is bool:
		var bool_value: bool = value
		return 1 if bool_value else 0
	if value is String:
		var text: String = value
		if text.is_valid_int():
			return text.to_int()
		if text.is_valid_float():
			return int(text.to_float())
	return fallback


static func _bool_of(value: Variant, fallback: bool) -> bool:
	if value is bool:
		var bool_value: bool = value
		return bool_value
	if value is int:
		var int_value: int = value
		return int_value != 0
	if value is float:
		var float_value: float = value
		return float_value != 0.0
	return fallback


static func _string_of(value: Variant, fallback: String = "") -> String:
	if value is String:
		var text: String = value
		return text
	return fallback


static func _dict_of(value: Variant) -> Dictionary:
	if value is Dictionary:
		var dictionary: Dictionary = value
		return dictionary
	return {}


static func _array_of(value: Variant) -> Array:
	if value is Array:
		var array: Array = value
		return array
	return []
#endregion
