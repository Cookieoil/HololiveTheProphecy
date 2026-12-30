class_name DeterminismTest
extends GdUnitTestSuite
## Locks the property the whole telemetry story rests on: a battle is reproducible from
## its run seed. If it is not, "replay this seed to see the bug" is a lie, and every
## balance number describes a game nobody can reproduce.
##
## Three kinds of check:
##
## - a scripted battle run twice must produce the same trace, and a plan recorded from
##   one run must replay against a fresh board. The seed alone is not enough: a path that
##   reached for the global RNG would drift while the seed stayed the same;
## - a sweep over many seeds asserting the board's invariants at every decision, so a
##   state-corrupting path fails loudly instead of quietly changing an outcome;
## - a source audit, so a new global-RNG call cannot creep in unnoticed.
##
## The harness lives in Tools/BattleSimulator.gd, shared with Tools/simulate_runs.tscn, so
## the seed replayed here is the seed that tool replays.


#region Constants
## The seed every determinism check starts from.
const SEED: int = 20260101
## How many seeds the invariant sweep covers.
const SWEEP_SEEDS: int = 24
## How many seeds the shipped-battle sweep covers: fewer, because these are real battles
## with real skills rather than a two-card fixture.
const SHIPPED_SEEDS: int = 12
## Shipped scripts that may draw from the global RNG, and why. A *seeded* member call
## (`generator.randi_range(...)`) is not one of these: the audit looks for bare calls, so
## the run generator seeding itself needs no entry. It is empty: every shipped script now
## draws from a generator it seeds itself (the death shatter included), so a battle is a
## function of its run seed alone.
const GLOBAL_RNG_ALLOWED: Dictionary = {}
## A *bare* global-RNG call (not `rng.randi_range(...)`) or a built-in shuffle.
const GLOBAL_RNG_PATTERN: String = "(?<![.\\w])(randi_range|randf_range|randi|randf|randomize)\\s*\\(|Array\\.shuffle|\\.shuffle\\("
## Directories whose scripts never ship, so their randomness cannot affect a replay.
const NON_SHIPPED_DIRS: PackedStringArray = [
	"res://GDTest", "res://Tools", "res://addons", "res://reports", "res://Trash",
	"res://bin", "res://.godot",
]
#endregion


#region Helpers
func _damage_skill(skill_id: String, target_mode: EffectBlock.TargetMode, amount: int) -> SkillData:
	var block: EffectBlock = EffectBlock.new()
	block.action_type = EffectBlock.Action.DEAL_DAMAGE
	block.target_mode = target_mode
	block.value_source = EffectBlock.ValueSource.FIXED
	block.fixed_amount = amount
	block.condition = EffectBlock.Condition.NONE
	var effects: Array[SkillEffect] = [block]
	var skill: SkillData = SkillData.new()
	skill.skill_id = skill_id
	skill.skill_name = skill_id
	skill.base_effects = effects
	return skill


func _ally_data(unit_id: String) -> UnitData:
	var data: UnitData = UnitData.new()
	data.unit_id = unit_id
	data.display_name = unit_id
	data.max_hp = 60
	data.max_moxie = 20
	data.skill_1 = _damage_skill("%s_1" % unit_id, EffectBlock.TargetMode.ALL_ENEMIES, 4)
	data.skill_2 = _damage_skill("%s_2" % unit_id, EffectBlock.TargetMode.ALL_ENEMIES, 4)
	data.ultimate = _damage_skill("%s_ult" % unit_id, EffectBlock.TargetMode.ALL_ENEMIES, 8)
	return data


func _enemy_data(unit_id: String, max_hp: int) -> UnitData:
	var data: UnitData = UnitData.new()
	data.unit_id = unit_id
	data.display_name = unit_id
	data.is_enemy = true
	data.max_hp = max_hp
	data.max_moxie = 20
	# INV: enemy caster ALL_ENEMIES -> player allies; intent die uses the run seed.
	data.skill_1 = _damage_skill("%s_1" % unit_id, EffectBlock.TargetMode.ALL_ENEMIES, 4)
	data.skill_2 = _damage_skill("%s_2" % unit_id, EffectBlock.TargetMode.ALL_ENEMIES, 9)
	data.ultimate = _damage_skill("%s_ult" % unit_id, EffectBlock.TargetMode.ALL_ENEMIES, 4)
	return data


func _waves() -> Array:
	var first: Array[UnitData] = [_enemy_data("wave0_enemy", 40)]
	var second: Array[UnitData] = [_enemy_data("wave1_boss", 55)]
	var waves: Array = [first, second]
	return waves


func _config(seed_value: int) -> Dictionary:
	return {
		"hand_size": 7,
		"actions_per_turn": 3,
		"merges_per_turn": 2,
		"decklist": [[3, 8], [5, 7]],
		"dice_progression": [6, 8, 10, 12],
		"wave_transition_mode": "full_turn",
		"seed": seed_value,
	}


func _fixture_state() -> GameState:
	var state: GameState = GameState.new()
	var ally: Unit = Unit.new(_ally_data("fixture"), 0)
	state.allies.append(ally)
	return state


func _simulator() -> BattleSimulator:
	var sim: BattleSimulator = BattleSimulator.new()
	add_child(sim)
	auto_free(sim)
	return sim


func _run(seed_value: int, sim: BattleSimulator, plan: Array = []) -> void:
	var allies: Array[UnitData] = [_ally_data("striker"), _ally_data("healer")]
	await sim.run(allies, _waves(), _config(seed_value), plan)


# SWEEP: count battles from seed_value; shipped reads Data/json, else fixture.
func _sweep_seeds(seed_value: int, count: int, shipped: bool) -> PackedStringArray:
	var broken: PackedStringArray = PackedStringArray()
	for offset: int in count:
		var run_seed: int = seed_value + offset
		var sim: BattleSimulator = _simulator()
		if shipped:
			await sim.run_shipped(run_seed)
		else:
			await _run(run_seed, sim)
		if not sim.recorder.violation.is_empty():
			broken.append("seed %d: %s" % [run_seed, sim.recorder.violation])
		if not sim.recorder.card_leak.is_empty():
			broken.append("seed %d: %s" % [run_seed, sim.recorder.card_leak])
		if sim.manager.game_running:
			broken.append("seed %d never finished" % run_seed)
		if sim.recorder.trace.is_empty():
			broken.append("seed %d produced no decisions" % run_seed)
	return broken


func _shipped_scripts() -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	_collect_scripts("res://", found)
	return found


func _collect_scripts(dir_path: String, found: PackedStringArray) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	for file_name: String in dir.get_files():
		if file_name.ends_with(".gd"):
			found.append(dir_path.path_join(file_name))
	for sub_name: String in dir.get_directories():
		var child: String = dir_path.path_join(sub_name)
		if NON_SHIPPED_DIRS.has(child):
			continue
		_collect_scripts(child, found)


func _rng_calls(rel: String, path: String) -> PackedStringArray:
	var offenders: PackedStringArray = PackedStringArray()
	var regex: RegEx = RegEx.create_from_string(GLOBAL_RNG_PATTERN)
	var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
	for index: int in lines.size():
		var line: String = lines[index]
		if line.strip_edges().begins_with("#"):
			continue
		if regex.search(line) != null:
			offenders.append("%s:%d: %s" % [rel, index + 1, line.strip_edges()])
	return offenders
#endregion


#region The same seed, the same battle
## The core promise: the same seed and the same decisions produce the same battle. Both
## runs are fingerprinted at every decision, so a divergence is caught at the step it
## happens rather than only at the end.
func test_the_same_seed_replays_the_same_battle() -> void:
	var first: BattleSimulator = _simulator()
	await _run(SEED, first)
	var second: BattleSimulator = _simulator()
	await _run(SEED, second)

	assert_int(first.recorder.decisions.size()).is_greater(0)
	assert_str("|".join(first.recorder.trace)).is_equal("|".join(second.recorder.trace))
	assert_array(first.recorder.decisions).is_equal(second.recorder.decisions)
	assert_bool(first.manager.game_running).is_false()
	assert_bool(second.manager.game_running).is_false()
	assert_str(BattleSimulator.Recorder.fingerprint(first.manager.state)).is_equal(
		BattleSimulator.Recorder.fingerprint(second.manager.state)
	)


## Guards against the failure mode where the test above passes because nothing in the
## battle is random at all.
func test_a_different_seed_deals_a_different_battle() -> void:
	var distinct: Dictionary = {}
	for offset: int in 4:
		var sim: BattleSimulator = _simulator()
		await _run(SEED + offset, sim)
		distinct["|".join(sim.recorder.trace)] = true

	assert_int(distinct.size()).is_greater(1)


## The seed alone is not enough: if any path reached for the global RNG, the decisions
## recorded from one run would not fit a fresh board. Replaying them is what proves the
## run really is a function of the seed.
func test_a_recorded_plan_replays_against_a_fresh_board() -> void:
	var recorded: BattleSimulator = _simulator()
	await _run(SEED, recorded)

	var replayed: BattleSimulator = _simulator()
	await _run(SEED, replayed, recorded.recorder.decisions)

	assert_int(recorded.recorder.decisions.size()).is_greater(0)
	assert_bool(replayed.recorder.diverged).is_false()
	assert_str("|".join(replayed.recorder.trace)).is_equal("|".join(recorded.recorder.trace))
	assert_array(replayed.recorder.decisions).is_empty()


## The split-generator rollout must not cost the property above: with `named_rng_streams`
## forced on, the shipped battle still replays from its seed. The draws now come from four
## named streams instead of one, and each is still a function of the seed alone - which is
## what makes the flag safe to canary rather than a second source of nondeterminism.
## (That the split really decouples the draws is GDTest/RunRngTest.gd's job.)
func test_the_random_policy_replays_from_the_same_seed() -> void:
	var first: BattleSimulator = _simulator()
	first.recorder.configure_policy(true, SEED)
	await _run(SEED, first)
	var second: BattleSimulator = _simulator()
	second.recorder.configure_policy(true, SEED)
	await _run(SEED, second)
	var greedy: BattleSimulator = _simulator()
	await _run(SEED, greedy)

	assert_bool(first.manager.game_running).is_false()
	assert_int(first.recorder.decisions.size()).is_greater(0)
	assert_str("|".join(first.recorder.trace)).is_equal("|".join(second.recorder.trace))
	assert_bool("|".join(first.recorder.trace) != "|".join(greedy.recorder.trace)).is_true()
	assert_str(BattleSimulator.Recorder.invariant_break(first.manager.state)).is_equal("")


func test_the_named_streams_flag_replays_the_shipped_battle() -> void:
	var first: BattleSimulator = _simulator()
	await first.run_shipped(SEED, {RunRng.FLAG: true})
	var second: BattleSimulator = _simulator()
	await second.run_shipped(SEED, {RunRng.FLAG: true})

	assert_int(first.recorder.decisions.size()).is_greater(0)
	assert_bool(FeatureFlags.is_active(first.manager.state.flags, RunRng.FLAG)).is_true()
	assert_bool(second.manager.state.flags.has(RunRng.FLAG)).is_true()
	assert_str("|".join(first.recorder.trace)).is_equal("|".join(second.recorder.trace))
	assert_str(BattleSimulator.Recorder.fingerprint(first.manager.state)).is_equal(
		BattleSimulator.Recorder.fingerprint(second.manager.state)
	)
#endregion


#region Invariants under a sweep
## A sweep rather than a single battle, because an invariant that only breaks on one
## deck order is exactly the bug a single scripted run would miss.
func test_the_board_holds_its_invariants_across_many_seeds() -> void:
	var broken: PackedStringArray = await _sweep_seeds(SEED, SWEEP_SEEDS, false)

	assert_str("\n".join(broken)).is_equal("")


## The same invariants against the battle the game actually ships, not just the fixture:
## real skills draw cards, buff values and pick targets in ways a two-card deck never
## does. This sweep is what showed `max_hand_size` to be a draw *target* rather than a cap
## (a "Draw 2 cards" skill legitimately ends a turn holding nine), which is why the hand's
## size is not asserted anywhere.
func test_the_shipped_battle_holds_its_invariants_across_seeds() -> void:
	var broken: PackedStringArray = await _sweep_seeds(SEED, SHIPPED_SEEDS, true)

	assert_str("\n".join(broken)).is_equal("")


## The round-trip check only guards a shipped run if the shipped runner turns it on, and a board
## that survives it says so by staying quiet.
func test_a_shipped_run_checks_the_save_round_trip() -> void:
	var sim: BattleSimulator = _simulator()
	await sim.run_shipped(SEED)

	assert_bool(sim.recorder.check_save_round_trip).is_true()
	assert_str(sim.recorder.violation).is_equal("")


## The sweep is only meaningful if the runs are real: a battle that ended on turn one
## would satisfy every invariant above by never reaching the interesting states.
func test_a_swept_battle_is_a_real_battle() -> void:
	var sim: BattleSimulator = _simulator()
	await _run(SEED, sim)

	assert_bool(sim.manager.state.all_allies_dead()).is_false()
	assert_int(sim.manager.state.turn_number).is_greater(2)
	assert_int(sim.recorder.trace.size()).is_greater(8)
	assert_str(BattleSimulator.Recorder.invariant_break(sim.manager.state)).is_equal("")
#endregion


#region What the fingerprint has to describe
## The fingerprint is only worth comparing if it covers what a later decision depends on. A
## status that ticks at the end of the round changes the board as much as a hit does, and
## the bonus a merged Buff is holding changes the next card's value; both used to be
## invisible here, so a replay that differed only in them looked identical.
func test_a_status_shows_up_in_the_fingerprint() -> void:
	var state: GameState = _fixture_state()
	var fingerprint_before: String = BattleSimulator.Recorder.fingerprint(state)

	state.allies[0].apply_status("gloom")

	var fingerprint_after: String = BattleSimulator.Recorder.fingerprint(state)
	assert_str(fingerprint_after).is_not_equal(fingerprint_before)
	assert_str(fingerprint_after).contains("gloom1")


func test_a_pending_skill_bonus_shows_up_in_the_fingerprint() -> void:
	var state: GameState = _fixture_state()
	var fingerprint_before: String = BattleSimulator.Recorder.fingerprint(state)

	state.next_skill_bonus = 4

	assert_str(BattleSimulator.Recorder.fingerprint(state)).is_not_equal(fingerprint_before)


## The order two statuses arrived in is not part of the board, so the digest sorts them:
## two units holding the same badges must fingerprint the same either way.
func test_the_status_order_does_not_change_the_fingerprint() -> void:
	var first: GameState = _fixture_state()
	first.allies[0].apply_status("gloom")
	first.allies[0].apply_status("regeneration")
	var second: GameState = _fixture_state()
	second.allies[0].apply_status("regeneration")
	second.allies[0].apply_status("gloom")

	assert_str(BattleSimulator.Recorder.fingerprint(first)).is_equal(
		BattleSimulator.Recorder.fingerprint(second)
	)


## A badge with nothing left on it is a leak, not a state: it would render, and tick,
## forever. `tick_round_end_statuses` erases a spent duration status, so 0 is unreachable
## through play - which is exactly why it is worth asserting.
func test_a_status_at_zero_stacks_is_a_broken_invariant() -> void:
	var state: GameState = _fixture_state()
	state.allies[0].statuses = {"gloom": {"count": 0, "count_mode": "stacks", "is_debuff": true}}

	assert_str(BattleSimulator.Recorder.invariant_break(state)).contains("gloom")


func test_a_negative_skill_bonus_is_a_broken_invariant() -> void:
	var state: GameState = _fixture_state()
	state.next_skill_bonus = -1

	assert_str(BattleSimulator.Recorder.invariant_break(state)).contains("next_skill_bonus")


## The two checks above are only meaningful if the healthy case is quiet, and if a statusless
## unit says so rather than being assumed healthy.
func test_a_unit_without_statuses_reads_as_healthy() -> void:
	var state: GameState = _fixture_state()

	assert_str(BattleSimulator.Recorder.status_digest(state.allies[0])).is_equal("-")
	assert_str(BattleSimulator.Recorder.invariant_break(state)).is_equal("")


func test_a_unit_with_no_max_hp_is_a_broken_invariant() -> void:
	var data: UnitData = _ally_data("hollow")
	data.max_hp = 0
	var unit: Unit = Unit.new(data, 0)

	assert_str(BattleSimulator.Recorder.unit_break(unit)).contains("max HP")


func test_a_board_that_does_not_round_trip_is_reported() -> void:
	assert_str(BattleSimulator.Recorder.save_round_trip_break(_fixture_state())).contains(
		"refused the board"
	)


## A board that restores but comes back different is the drift the saved state alone never shows.
func test_a_restored_board_that_changed_is_reported() -> void:
	var saved: GameState = _fixture_state()
	var weakened: GameState = _fixture_state()
	weakened.allies[0].current_hp -= 5

	assert_str(BattleSimulator.Recorder.round_trip_drift(saved, weakened)).contains("changed the board")
	assert_str(BattleSimulator.Recorder.round_trip_drift(saved, _fixture_state())).is_equal("")


## A restored board missing a card keeps every unit it had, so only the card count sees it.
func test_a_restored_board_that_lost_a_card_is_reported() -> void:
	var saved: GameState = _fixture_state()
	saved.deck.append(Card.new(3))
	var restored: GameState = _fixture_state()

	assert_str(BattleSimulator.Recorder.round_trip_drift(saved, restored)).contains("changed the card count")


## A pile of the same size that came back with a different card is drift the count and the
## fingerprint both miss, so the pile digest is the check that sees it.
func test_a_restored_pile_that_changed_is_reported() -> void:
	var saved: GameState = _fixture_state()
	saved.deck.append(Card.new(3))
	var restored: GameState = _fixture_state()
	restored.deck.append(Card.new(5))

	assert_str(BattleSimulator.Recorder.round_trip_drift(saved, restored)).contains("changed a pile")
	assert_str(BattleSimulator.Recorder.round_trip_drift(saved, saved)).is_equal("")


## The static helper above proves the check refuses the board; this proves the recorder's own
## per-step observation runs it, which is the wiring a shipped run depends on.
func test_a_recorder_observing_a_broken_board_reports_the_round_trip() -> void:
	var recorder: BattleSimulator.Recorder = BattleSimulator.Recorder.new()
	add_child(recorder)
	auto_free(recorder)
	recorder.check_save_round_trip = true

	recorder._observe(_fixture_state())

	assert_str(recorder.violation).contains("save round trip refused the board")
#endregion


#region The generator itself
func test_a_roll_is_reproducible_from_its_generator() -> void:
	var first: RandomNumberGenerator = RandomNumberGenerator.new()
	first.seed = SEED
	var second: RandomNumberGenerator = RandomNumberGenerator.new()
	second.seed = SEED
	var first_rolls: PackedStringArray = PackedStringArray()
	var second_rolls: PackedStringArray = PackedStringArray()
	for _roll: int in 20:
		first_rolls.append(str(DiceRoller.roll(6, first)))
		second_rolls.append(str(DiceRoller.roll(6, second)))

	assert_str("|".join(first_rolls)).is_equal("|".join(second_rolls))
	for roll_text: String in first_rolls:
		assert_int(roll_text.to_int()).is_between(1, 6)
	assert_int(DiceRoller.roll(0, first)).is_equal(1)
#endregion



#region The audit
## The check that keeps this file honest over time: a new global-RNG call in shipped code
## would break replays without failing any other test, so it fails this one instead.
func test_no_shipped_script_reaches_for_the_global_rng() -> void:
	var offenders: PackedStringArray = PackedStringArray()
	var scripts: PackedStringArray = _shipped_scripts()
	for path: String in scripts:
		var rel: String = path.trim_prefix("res://")
		if GLOBAL_RNG_ALLOWED.has(rel):
			continue
		offenders.append_array(_rng_calls(rel, path))

	assert_int(scripts.size()).is_greater(20)
	assert_str("\n".join(offenders)).is_equal("")


## The allowlist is a decision, so it is checked rather than trusted: every entry must
## name a script that exists and really does use the global RNG. A stale entry would
## silently exempt a file again if it were ever reintroduced.
func test_every_rng_allowlist_entry_is_still_needed() -> void:
	var stale: PackedStringArray = PackedStringArray()
	for rel: String in GLOBAL_RNG_ALLOWED:
		var path: String = "res://" + rel
		if not FileAccess.file_exists(path):
			stale.append("%s: no such script" % rel)
			continue
		if _rng_calls(rel, path).is_empty():
			stale.append("%s: no global RNG call left, drop the entry" % rel)

	assert_str("\n".join(stale)).is_equal("")
#endregion

