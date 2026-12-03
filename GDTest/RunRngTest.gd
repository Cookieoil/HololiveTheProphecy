class_name RunRngTest
extends GdUnitTestSuite
## Locks the named-stream split (Core/RunRng.gd): a purpose's stream advances only when that
## purpose draws, so an extra shuffle or a spawned tester card no longer moves an enemy's die
## further down the run.
##
## The flag-off cases replay the same scenario on the single generator, where the draws must
## still couple - that is what proves the flag-on cases measure the separation rather than a
## coincidence.

const SEED: int = 20260101


#region Helpers
func _state(seed_value: int, streams_on: bool) -> GameState:
	var state: GameState = GameState.new()
	state.set_run_seed(seed_value)
	state.apply_config({
		"flag_definitions": {
			RunRng.FLAG: {"enabled": true, "rollout_percent": 100, "description": "test"},
		},
		"flag_overrides": {RunRng.FLAG: streams_on},
	})
	return state


func _cards() -> Array[Card]:
	return [Card.new(2), Card.new(3), Card.new(4), Card.new(5), Card.new(6)]


func _intent_rolls(state: GameState, count: int) -> PackedStringArray:
	var rolls: PackedStringArray = PackedStringArray()
	for _i: int in count:
		rolls.append(str(DiceRoller.roll(10, state.rng_for(RunRng.STREAM_ENEMY_INTENT))))
	return rolls
#endregion


#region The derivation
func test_the_same_seed_and_stream_give_the_same_seed() -> void:
	assert_int(RunRng.seed_for(SEED, RunRng.STREAM_DECK)).is_equal(
		RunRng.seed_for(SEED, RunRng.STREAM_DECK)
	)
	var first: RandomNumberGenerator = RunRng.make_stream(SEED, RunRng.STREAM_DECK)
	var second: RandomNumberGenerator = RunRng.make_stream(SEED, RunRng.STREAM_DECK)
	assert_str("%d|%d|%d" % [first.randi(), first.randi(), first.randi()]).is_equal(
		"%d|%d|%d" % [second.randi(), second.randi(), second.randi()]
	)


func test_every_stream_gets_its_own_seed() -> void:
	var seen: Dictionary = {}
	for stream: String in RunRng.ALL_STREAMS:
		assert_bool(stream.is_empty()).is_false()
		var derived: int = RunRng.seed_for(SEED, stream)
		assert_bool(seen.has(derived)).is_false()
		seen[derived] = stream
	# A stream seed that equalled the run seed would fold no name in at all.
	for stream: String in RunRng.ALL_STREAMS:
		assert_int(RunRng.seed_for(SEED, stream)).is_not_equal(SEED)


func test_a_different_seed_moves_every_stream() -> void:
	for stream: String in RunRng.ALL_STREAMS:
		assert_int(RunRng.seed_for(SEED, stream)).is_not_equal(
			RunRng.seed_for(SEED + 1, stream)
		)
#endregion


#region The flag
func test_the_flag_off_keeps_the_single_generator() -> void:
	var state: GameState = _state(SEED, false)
	assert_bool(FeatureFlags.is_active(state.flags, RunRng.FLAG)).is_false()
	for stream: String in RunRng.ALL_STREAMS:
		assert_object(state.rng_for(stream)).is_same(state.rng)


func test_the_flag_on_gives_each_stream_its_own_generator() -> void:
	var state: GameState = _state(SEED, true)
	assert_bool(FeatureFlags.is_active(state.flags, RunRng.FLAG)).is_true()
	for stream: String in RunRng.ALL_STREAMS:
		assert_object(state.rng_for(stream)).is_not_same(state.rng)
	# Asking twice hands back the stream already in flight, not a generator rewound to the
	# top of its sequence.
	assert_object(state.rng_for(RunRng.STREAM_DECK)).is_same(state.rng_for(RunRng.STREAM_DECK))
	assert_object(state.rng_for(RunRng.STREAM_DECK)).is_not_same(
		state.rng_for(RunRng.STREAM_ENEMY_INTENT)
	)


func test_a_new_seed_reseeds_every_stream() -> void:
	var state: GameState = _state(SEED, true)
	var before: PackedStringArray = _intent_rolls(state, 3)
	state.set_run_seed(SEED + 1)
	assert_str("|".join(_intent_rolls(state, 3))).is_not_equal("|".join(before))
	# And the original seed reproduces them, from a state that never drew in between.
	assert_str("|".join(_intent_rolls(_state(SEED, true), 3))).is_equal("|".join(before))
#endregion


#region What the split buys
func test_a_deck_shuffle_does_not_move_the_enemy_intent_stream() -> void:
	var quiet: GameState = _state(SEED, true)
	var busy: GameState = _state(SEED, true)
	for _round: int in 5:
		var cards: Array[Card] = _cards()
		busy.shuffle_cards(cards)

	assert_str("|".join(_intent_rolls(quiet, 6))).is_equal("|".join(_intent_rolls(busy, 6)))


func test_a_debug_spawn_does_not_move_the_enemy_intent_stream() -> void:
	var quiet: GameState = _state(SEED, true)
	var busy: GameState = _state(SEED, true)
	for _card: int in 5:
		busy.spawn_debug_card(busy.rng_for(RunRng.STREAM_DEBUG).randi_range(1, 6))

	assert_str("|".join(_intent_rolls(quiet, 6))).is_equal("|".join(_intent_rolls(busy, 6)))


## The same two scenarios on the single generator. Both must diverge, or the cases above
## would pass on a build where the flag does nothing.
func test_the_single_generator_still_couples_the_draws() -> void:
	var quiet: GameState = _state(SEED, false)
	var busy: GameState = _state(SEED, false)
	for _round: int in 5:
		var cards: Array[Card] = _cards()
		busy.shuffle_cards(cards)
	assert_str("|".join(_intent_rolls(quiet, 6))).is_not_equal("|".join(_intent_rolls(busy, 6)))

	var spawning: GameState = _state(SEED, false)
	for _card: int in 5:
		spawning.spawn_debug_card(spawning.rng_for(RunRng.STREAM_DEBUG).randi_range(1, 6))
	assert_str("|".join(_intent_rolls(quiet, 6))).is_not_equal(
		"|".join(_intent_rolls(spawning, 6))
	)
#endregion


#region The whole board
func test_the_same_seed_replays_the_shuffles_and_the_rolls() -> void:
	var first: GameState = _state(SEED, true)
	var second: GameState = _state(SEED, true)
	var first_order: PackedStringArray = PackedStringArray()
	var second_order: PackedStringArray = PackedStringArray()
	for _round: int in 3:
		var a: Array[Card] = _cards()
		var b: Array[Card] = _cards()
		first.shuffle_cards(a)
		second.shuffle_cards(b)
		for card: Card in a:
			first_order.append(str(card.base_value))
		for card: Card in b:
			second_order.append(str(card.base_value))

	assert_str("|".join(first_order)).is_equal("|".join(second_order))
	assert_str("|".join(_intent_rolls(first, 8))).is_equal("|".join(_intent_rolls(second, 8)))
#endregion
