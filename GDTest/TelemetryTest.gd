class_name TelemetryTest
extends GdUnitTestSuite
## Locks the gameplay recorder end to end: a real battle through GameManager must
## produce run / wave / turn / decision / run-ended events, every decision must
## carry the alternatives it was chosen over (the "pick rate" denominator), and
## tester tools must taint the run.

const TEMP_ROOT: String = "user://telemetry_test"
## Fixed run seed for the scripted battles, so every assertion is reproducible.
const SEED: int = 12345
var _temp_dir: String = ""


## In-memory sink so a test never writes a spool file.
class MemorySink extends TelemetrySink:
	var events: Array = []
	var opened: bool = false

	func open(_run_id: String) -> void:
		opened = true

	func write_event(event: Dictionary) -> void:
		events.append(event)

	func is_open() -> bool:
		return opened

	func close() -> void:
		opened = false


## A UI that plays a fixed script per turn: play, merge, convert, then Ultimate.
class ScriptedUI extends GameUI:
	var _seen: Dictionary = {}
	## When >= 0, turn `send_debug_on_turn` issues one tester command instead of
	## its scripted action, so the taint path is exercised through the real loop.
	var send_debug_on_turn: int = -1
	## When true the player never acts, so the enemies win: used to exercise the
	## defeat path and its `killed_by` attribution.
	var passive: bool = false

	func show_message(_msg: String) -> void:
		pass

	func show_game_state(_state: GameState) -> void:
		pass

	func show_enemy_intents(_intents: Array[EnemyIntent]) -> void:
		pass

	func show_hand_and_resources(_state: GameState) -> void:
		pass

	func play_unit_skill(
		_unit: Unit,
		_skill_index: int,
		_rank: int = 0,
		_lead: float = 1.0,
		_skill: SkillData = null,
		_targets: Array[Unit] = [],
		_is_merged: bool = false
	) -> void:
		pass

	func play_unit_ultimate(
		_unit: Unit, _targets: Array[Unit] = [], _skill: SkillData = null
	) -> void:
		pass

	func show_battle_result(_victory: bool) -> void:
		pass

	func get_player_action(state: GameState) -> Dictionary:
		if passive:
			return {"type": "end_turn"}
		var turn: int = state.turn_number
		var index: int = _seen.get(turn, 0)
		_seen[turn] = index + 1
		if index == 0:
			if turn == send_debug_on_turn:
				return {"type": "debug", "command": "grant_actions", "args": {"amount": 1}}
			match turn:
				0:
					return _play_first(state)
				1:
					return _merge_pair(state)
				2:
					return {"type": "convert"}
				3:
					return _cast_ultimate(state)
		return {"type": "end_turn"}

	func ask_pick_targets(units: Array[Unit], count: int) -> Array[Unit]:
		var picked: Array[Unit] = []
		for i: int in mini(count, units.size()):
			picked.append(units[i])
		return picked

	func ask_pick_cards(cards: Array[Card], count: int) -> Array[Card]:
		var picked: Array[Card] = []
		for i: int in mini(count, cards.size()):
			picked.append(cards[i])
		return picked

	func _play_first(state: GameState) -> Dictionary:
		var target: Unit = null
		for unit: Unit in state.allies:
			if not unit.is_dead:
				target = unit
				break
		if target != null and not state.hand.is_empty():
			return {"type": "play", "card": state.hand[0], "target_ally": target}
		return {"type": "end_turn"}

	func _merge_pair(state: GameState) -> Dictionary:
		if state.hand.size() >= 2:
			return {"type": "merge", "card_a": state.hand[0], "card_b": state.hand[1]}
		return {"type": "end_turn"}

	func _cast_ultimate(state: GameState) -> Dictionary:
		if state.allies.is_empty():
			return {"type": "end_turn"}
		var caster: Unit = state.allies[0]
		caster.set_moxie(caster.max_moxie)
		return {"type": "ultimate", "caster": caster}


#region Helpers
func before() -> void:
	_temp_dir = "%s/%s" % [TEMP_ROOT, TelemetrySchema.new_id()]


func after() -> void:
	TelemetryConsent.reset_launch_flag()
	TelemetryConsentPopup.reset_launch_flag()
	_remove_tree(_temp_dir)
	_remove_tree(TEMP_ROOT)


func _remove_tree(path: String) -> void:
	var dir: DirAccess = DirAccess.open(path)
	if dir != null:
		for file_name: String in dir.get_files():
			dir.remove(file_name)
		for sub_name: String in dir.get_directories():
			_remove_tree(path + "/" + sub_name)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _nuke_skill(skill_id: String, target_mode: EffectBlock.TargetMode, amount: int) -> SkillData:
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


func _ally_data() -> UnitData:
	var data: UnitData = UnitData.new()
	data.unit_id = "striker"
	data.display_name = "Striker"
	data.is_enemy = false
	data.max_hp = 100
	data.max_moxie = 20
	data.skill_1 = _nuke_skill("striker_1", EffectBlock.TargetMode.ALL_ENEMIES, 99)
	data.skill_2 = _nuke_skill("striker_2", EffectBlock.TargetMode.ALL_ENEMIES, 99)
	data.ultimate = _nuke_skill("striker_ult", EffectBlock.TargetMode.ALL_ENEMIES, 99)
	return data


func _enemy_data(unit_id: String) -> UnitData:
	var data: UnitData = UnitData.new()
	data.unit_id = unit_id
	data.display_name = unit_id
	data.is_enemy = true
	data.max_hp = 10
	data.max_moxie = 20
	data.skill_1 = _nuke_skill("normal_enemy_1", EffectBlock.TargetMode.ALL_ENEMIES, 2)
	data.skill_2 = _nuke_skill("normal_enemy_2", EffectBlock.TargetMode.ALL_ENEMIES, 2)
	data.ultimate = _nuke_skill("normal_enemy_ult", EffectBlock.TargetMode.ALL_ENEMIES, 2)
	return data


func _events_of(sink: MemorySink, type_name: String) -> Array:
	var rows: Array = []
	for event: Dictionary in sink.events:
		if str(event.get("type", "")) == type_name:
			rows.append(event)
	return rows


func _first_decision(sink: MemorySink, decision_type: String) -> Dictionary:
	for event: Dictionary in _events_of(sink, "decision"):
		if str(event.get("decision_type", "")) == decision_type:
			return event
	return {}


func _turn_ended(sink: MemorySink, turn_number: int) -> Dictionary:
	for event: Dictionary in _events_of(sink, "turn_ended"):
		var number: int = event.get("turn_number", -1)
		if number == turn_number:
			return event
	return {}


func _prepare(sink: MemorySink, ui: ScriptedUI, run_id: String) -> GameManager:
	var consent_path: String = "%s/consent_%s.json" % [_temp_dir, run_id]
	var player_path: String = "%s/player_%s.txt" % [_temp_dir, run_id]
	TelemetryConsent.new(consent_path).decide(true)

	var manager: GameManager = GameManager.new()
	add_child(manager)
	auto_free(manager)
	manager.telemetry = TelemetryManager.new(consent_path, _temp_dir, player_path, sink)
	add_child(ui)
	auto_free(ui)
	manager.ui = ui
	return manager


func _waves() -> Array:
	var wave0: Array[UnitData] = [_enemy_data("wave0_enemy")]
	var wave1: Array[UnitData] = [_enemy_data("boss_enemy")]
	var waves: Array = [wave0, wave1]
	return waves


func _config() -> Dictionary:
	return {
		"hand_size": 7,
		"actions_per_turn": 3,
		"merges_per_turn": 2,
		"decklist": [[3, 8], [5, 7]],
		"dice_progression": [6, 8, 10, 12],
		"wave_transition_mode": "full_turn",
		# DET: fixed seed -> reproducible assertions + seed-replay check.
		"seed": SEED,
	}
#endregion


#region Run events
func test_a_full_battle_records_run_wave_turn_and_decision_events() -> void:
	var sink: MemorySink = MemorySink.new()
	var ui: ScriptedUI = ScriptedUI.new()
	var manager: GameManager = _prepare(sink, ui, "full")
	var allies: Array[UnitData] = [_ally_data()]

	await manager.setup_game(allies, _waves(), ui, _config())

	var run_started: Array = _events_of(sink, "run_started")
	assert_int(run_started.size()).is_equal(1)
	var started_event: Dictionary = run_started[0]
	assert_int(str(started_event.get("balance_hash", "")).length()).is_equal(64)
	var lineup: Array = started_event.get("ally_lineup", [])
	assert_int(lineup.size()).is_equal(1)
	assert_str(str(lineup[0])).is_equal("striker")

	var run_ended: Array = _events_of(sink, "run_ended")
	assert_int(run_ended.size()).is_equal(1)
	var end_event: Dictionary = run_ended[0]
	var victory: bool = end_event.get("victory", false)
	var tainted: bool = end_event.get("was_debug_tainted", true)
	var total_decisions: int = end_event.get("total_decisions", 0)
	assert_bool(victory).is_true()
	assert_str(str(end_event.get("end_reason", ""))).is_equal(TelemetryManager.REASON_FINAL_WAVE)
	assert_bool(tainted).is_false()
	assert_int(total_decisions).is_greater(3)

	assert_int(_events_of(sink, "wave_started").size()).is_equal(2)
	assert_int(_events_of(sink, "turn_started").size()).is_greater(1)
	assert_int(_events_of(sink, "turn_ended").size()).is_greater(1)

	assert_bool(_first_decision(sink, TelemetryManager.DECISION_PLAY).is_empty()).is_false()
	assert_bool(_first_decision(sink, TelemetryManager.DECISION_MERGE).is_empty()).is_false()
	assert_bool(_first_decision(sink, TelemetryManager.DECISION_CONVERT).is_empty()).is_false()
	assert_bool(_first_decision(sink, TelemetryManager.DECISION_ULTIMATE).is_empty()).is_false()


## A staged flag has to reach the report, or the experiment cannot be read at all:
## the run records the flags that were ON, and nothing else.
func test_the_run_records_the_flags_that_were_on() -> void:
	var sink: MemorySink = MemorySink.new()
	var ui: ScriptedUI = ScriptedUI.new()
	var manager: GameManager = _prepare(sink, ui, "full")
	var config: Dictionary = _config()
	config["flag_definitions"] = {
		"staged_experiment": {"enabled": true, "rollout_percent": 50, "description": "under test"},
		"switched_off": {"enabled": false, "description": "staged off"},
	}
	config["flag_overrides"] = {"staged_experiment": true}

	await manager.setup_game([_ally_data()], _waves(), ui, config)

	var started: Dictionary = _events_of(sink, "run_started")[0]
	var raw_flags: Variant = started.get("flags", {})
	assert_bool(raw_flags is Dictionary).is_true()
	if raw_flags is Dictionary:
		var flags: Dictionary = raw_flags
		assert_bool(flags.has("staged_experiment")).is_true()
		assert_bool(flags.has("switched_off")).is_false()


## A merge made while a play was still playing opens its own decision window: the merge lands as a
## decision of its own, and the play that was on screen keeps the snapshot it opened with.
func test_a_merge_during_playback_records_its_own_decision_and_leaves_the_play_alone() -> void:
	var sink: MemorySink = MemorySink.new()
	var consent_path: String = "%s/consent_instant.json" % _temp_dir
	var player_path: String = "%s/player_instant.txt" % _temp_dir
	TelemetryConsent.new(consent_path).decide(true)
	var recorder: TelemetryManager = TelemetryManager.new(consent_path, _temp_dir, player_path, sink)

	var state: GameState = GameState.new()
	state.turn_number = 3
	state.merges_left = 2
	var hand: Array[Card] = [Card.new(2), Card.new(3)]
	state.hand = hand
	recorder.start_run(state)
	recorder.begin_decision(state, [])
	recorder.begin_instant_merge(state, [])
	var card_a: Card = hand[0]
	var card_b: Card = hand[1]
	var merged: Card = state.try_merge(card_a, card_b)
	assert_object(merged).is_not_null()
	state.merges_left -= 1
	recorder.end_instant_merge({"type": "merge", "card_a": card_a, "card_b": card_b}, merged)
	recorder.end_decision({"type": "play"}, state)

	var merge_event: Dictionary = _first_decision(sink, TelemetryManager.DECISION_MERGE)
	assert_bool(merge_event.is_empty()).is_false()
	var merge_chosen: Dictionary = merge_event.get("chosen", {})
	assert_bool(merge_chosen.get("applied", false)).is_true()
	var merge_ctx: Dictionary = merge_event.get("context", {})
	assert_int(merge_ctx.get("merges_left", -1)).is_equal(2)
	var result: Dictionary = merge_chosen.get("result", {})
	assert_int(result.get("effective_value", 0)).is_equal(5)

	var play_event: Dictionary = _first_decision(sink, TelemetryManager.DECISION_PLAY)
	assert_bool(play_event.is_empty()).is_false()
	var play_ctx: Dictionary = play_event.get("context", {})
	assert_int(play_ctx.get("merges_left", -1)).is_equal(2)
	var play_hand: Array = play_ctx.get("hand", [])
	assert_int(play_hand.size()).is_equal(2)
	assert_int(_events_of(sink, "decision").size()).is_equal(2)


## A merge the cast window refuses is written down like any other decision, and counts against the
## turn exactly as little as one the decision window refuses: not at all.
func test_an_instant_merge_that_did_not_apply_does_not_count_against_the_turn() -> void:
	var sink: MemorySink = MemorySink.new()
	var consent_path: String = "%s/consent_instant_refused.json" % _temp_dir
	var player_path: String = "%s/player_instant_refused.txt" % _temp_dir
	TelemetryConsent.new(consent_path).decide(true)
	var recorder: TelemetryManager = TelemetryManager.new(consent_path, _temp_dir, player_path, sink)

	var state: GameState = GameState.new()
	state.turn_number = 1
	state.merges_left = 2
	recorder.start_run(state)
	recorder.record_turn_started(state, [], 6)
	recorder.begin_instant_merge(state, [])
	recorder.end_instant_merge({"type": "merge"}, null)
	recorder.record_turn_ended(state)

	var merge_event: Dictionary = _first_decision(sink, TelemetryManager.DECISION_MERGE)
	assert_bool(merge_event.is_empty()).is_false()
	var chosen: Dictionary = merge_event.get("chosen", {})
	assert_bool(chosen.get("applied", true)).is_false()

	var turn: Dictionary = _turn_ended(sink, 1)
	assert_bool(turn.is_empty()).is_false()
	var outcome: Dictionary = turn.get("outcome", {})
	assert_int(outcome.get("merges_made", -1)).is_equal(0)


func test_a_play_decision_carries_its_alternatives_and_outcome() -> void:
	var sink: MemorySink = MemorySink.new()
	var ui: ScriptedUI = ScriptedUI.new()
	var manager: GameManager = _prepare(sink, ui, "play")
	var allies: Array[UnitData] = [_ally_data()]

	await manager.setup_game(allies, _waves(), ui, _config())

	var play: Dictionary = _first_decision(sink, TelemetryManager.DECISION_PLAY)
	assert_bool(play.is_empty()).is_false()

	var offered: Dictionary = play.get("offered", {})
	var cards_offered: Array = offered.get("cards_in_hand", [])
	assert_int(cards_offered.size()).is_greater(0)
	assert_bool(offered.has("legal_merge_pairs")).is_true()
	var pairs: Array = offered.get("legal_merge_pairs", [])
	assert_int(pairs.size()).is_greater(0)
	var pair: Dictionary = pairs[0]
	assert_bool(pair.has("kind")).is_true()
	var living: Array = offered.get("living_ally_ids", [])
	assert_int(living.size()).is_equal(1)
	assert_str(str(living[0])).is_equal("striker")
	assert_bool(offered.has("dead_ally_ids")).is_true()
	var card_keys: Array = offered.get("offered_card_keys", [])
	assert_int(card_keys.size()).is_equal(cards_offered.size())
	var playable_ids: Array = offered.get("playable_skill_ids", [])
	assert_bool(playable_ids.has("striker_1")).is_true()
	var playable: Array = offered.get("playable_skills", [])
	assert_int(playable.size()).is_greater(0)
	var option: Dictionary = playable[0]
	assert_str(str(option.get("ally_id", ""))).is_equal("striker")
	assert_bool(str(option.get("skill_id", "")).is_empty()).is_false()
	var facing: Array = offered.get("active_enemy_ids", [])
	assert_int(facing.size()).is_greater(0)
	assert_bool(offered.has("intent_max_roll")).is_true()

	var chosen: Dictionary = play.get("chosen", {})
	var applied: bool = chosen.get("applied", false)
	var skill_slot: int = chosen.get("skill_slot", 0)
	assert_bool(applied).is_true()
	assert_str(str(chosen.get("target_ally_id", ""))).is_equal("striker")
	assert_str(str(chosen.get("skill_id", ""))).is_equal("striker_1")
	assert_int(skill_slot).is_equal(1)
	var card: Dictionary = chosen.get("card", {})
	assert_str(str(card.get("parity", ""))).is_equal(TelemetrySchema.PARITY_ODD)

	var context: Dictionary = play.get("context", {})
	var metrics: Dictionary = context.get("metrics", {})
	assert_bool(metrics.has("ally_hp_pct")).is_true()
	var hp_pct: float = metrics.get("ally_hp_pct", 0.0)
	assert_bool(absf(hp_pct - 1.0) < 0.01).is_true()
	var intents: Array = context.get("intents", [])
	assert_int(intents.size()).is_greater(0)

	var outcome: Dictionary = play.get("outcome", {})
	var damage: int = outcome.get("damage_dealt", 0)
	assert_int(damage).is_greater(0)
	var damage_events: Array = outcome.get("damage_events", [])
	assert_int(damage_events.size()).is_greater(0)
	var first_damage: Dictionary = damage_events[0]
	assert_str(str(first_damage.get("source_id", ""))).is_equal("striker")


func test_a_merge_decision_names_the_result_card() -> void:
	var sink: MemorySink = MemorySink.new()
	var ui: ScriptedUI = ScriptedUI.new()
	var manager: GameManager = _prepare(sink, ui, "merge")
	var allies: Array[UnitData] = [_ally_data()]

	await manager.setup_game(allies, _waves(), ui, _config())

	var merge: Dictionary = _first_decision(sink, TelemetryManager.DECISION_MERGE)
	assert_bool(merge.is_empty()).is_false()
	var chosen: Dictionary = merge.get("chosen", {})
	var applied: bool = chosen.get("applied", false)
	assert_bool(applied).is_true()
	var result: Dictionary = chosen.get("result", {})
	assert_bool(result.is_empty()).is_false()
	var rank: int = result.get("merge_rank", 0)
	assert_int(rank).is_equal(1)
	var offered: Dictionary = merge.get("offered", {})
	var pairs: Array = offered.get("legal_merge_pairs", [])
	assert_int(pairs.size()).is_greater(0)
#endregion


#region Tester tools taint the run
func test_a_debug_command_taints_the_run() -> void:
	var sink: MemorySink = MemorySink.new()
	var ui: ScriptedUI = ScriptedUI.new()
	ui.send_debug_on_turn = 1
	var manager: GameManager = _prepare(sink, ui, "debug")
	var allies: Array[UnitData] = [_ally_data()]

	await manager.setup_game(allies, _waves(), ui, _config())

	var run_ended: Array = _events_of(sink, "run_ended")
	assert_int(run_ended.size()).is_equal(1)
	var end_event: Dictionary = run_ended[0]
	var tainted: bool = end_event.get("was_debug_tainted", false)
	assert_bool(tainted).is_true()
	assert_bool(_first_decision(sink, TelemetryManager.DECISION_DEBUG).is_empty()).is_false()
#endregion


#region Turn strategy and enemy attribution
## Every turn records what the player did (skills / Ultimates / merges / converts)
## and the damage the enemy dealt back, attributed to the enemy *and* its skill.
func test_turn_ended_records_strategy_and_enemy_damage() -> void:
	var sink: MemorySink = MemorySink.new()
	var ui: ScriptedUI = ScriptedUI.new()
	var manager: GameManager = _prepare(sink, ui, "turns")
	var allies: Array[UnitData] = [_ally_data()]

	await manager.setup_game(allies, _waves(), ui, _config())

	assert_int(_events_of(sink, "turn_ended").size()).is_equal(_events_of(sink, "turn_started").size())

	var merge_turn: Dictionary = _turn_ended(sink, 1)
	assert_bool(merge_turn.is_empty()).is_false()
	var merge_outcome: Dictionary = merge_turn.get("outcome", {})
	var merges_made: int = merge_outcome.get("merges_made", 0)
	assert_int(merges_made).is_equal(1)

	var enemy_rows: Array = merge_outcome.get("enemy_damage_events", [])
	assert_int(enemy_rows.size()).is_greater(0)
	var row: Dictionary = enemy_rows[0]
	assert_str(str(row.get("enemy_unit_id", ""))).is_equal("boss_enemy")
	assert_bool(str(row.get("enemy_skill_id", "")).is_empty()).is_false()
	assert_str(str(row.get("target_id", ""))).is_equal("striker")
	var target_is_ally: bool = row.get("target_is_ally", false)
	var hp_lost: int = row.get("hp_lost", 0)
	assert_bool(target_is_ally).is_true()
	assert_int(hp_lost).is_greater(0)

	var convert_outcome: Dictionary = _turn_ended(sink, 2).get("outcome", {})
	var converts_made: int = convert_outcome.get("converts_made", 0)
	assert_int(converts_made).is_equal(1)

	var ult_turn: Dictionary = _turn_ended(sink, 3)
	assert_bool(ult_turn.is_empty()).is_false()
	var ult_outcome: Dictionary = ult_turn.get("outcome", {})
	var ults: Array = ult_outcome.get("player_ultimates_cast", [])
	assert_bool(ults.has("striker_ult")).is_true()
#endregion


#region Abandoned runs
func test_an_abandoned_run_is_flagged_and_closed_once() -> void:
	var sink: MemorySink = MemorySink.new()
	var consent_path: String = "%s/consent_abandon.json" % _temp_dir
	var player_path: String = "%s/player_abandon.txt" % _temp_dir
	TelemetryConsent.new(consent_path).decide(true)
	var recorder: TelemetryManager = TelemetryManager.new(consent_path, _temp_dir, player_path, sink)
	var state: GameState = GameState.new()

	recorder.start_run(state)
	assert_bool(recorder.enabled).is_true()
	assert_bool(FileAccess.file_exists(player_path)).is_true()

	recorder.abandon_run(state)
	var ended: Array = _events_of(sink, "run_ended")
	assert_int(ended.size()).is_equal(1)
	assert_int(_events_of(sink, "turn_ended").size()).is_equal(1)
	var end_event: Dictionary = ended[0]
	var abandoned: bool = end_event.get("abandoned", false)
	var victory: bool = end_event.get("victory", true)
	assert_bool(abandoned).is_true()
	assert_bool(victory).is_false()
	assert_str(str(end_event.get("end_reason", ""))).is_equal(TelemetryManager.REASON_ABANDONED)

	# Idempotent: closing again must not write a second run_ended.
	recorder.abandon_run(state)
	assert_int(_events_of(sink, "run_ended").size()).is_equal(1)


## Leaving the tree while the battle is still running (a restart or a quit) closes
## the run instead of losing it.
func test_leaving_the_tree_mid_battle_abandons_the_run() -> void:
	var sink: MemorySink = MemorySink.new()
	var ui: ScriptedUI = ScriptedUI.new()
	var manager: GameManager = _prepare(sink, ui, "quit")
	manager.state = GameState.new()
	manager.game_running = true
	manager.telemetry.start_run(manager.state)
	assert_bool(manager.telemetry.enabled).is_true()

	remove_child(manager)

	var ended: Array = _events_of(sink, "run_ended")
	assert_int(ended.size()).is_equal(1)
	var end_event: Dictionary = ended[0]
	var abandoned: bool = end_event.get("abandoned", false)
	assert_bool(abandoned).is_true()
	assert_bool(manager.telemetry.enabled).is_false()
#endregion



#region Stage 2 upload plumbing
## A finished run is promoted from the local spool into the upload outbox only when
## it is closed, so the uploader can never list a half-written battle, never upload
## one without its run_ended, and never rename a file that is still open.
func test_http_batch_sink_promotes_only_after_close() -> void:
	var sink: HttpBatchSink = HttpBatchSink.new("test-run-%s" % TelemetrySchema.new_id())
	assert_bool(sink.file_path.begins_with(JsonlFileSink.DEFAULT_DIR)).is_true()
	var spool_path: String = sink.file_path
	sink.write_event({"type": "run_ended", "schema_version": 1})
	assert_int(sink.event_count).is_equal(1)
	assert_bool(sink.is_open()).is_true()
	assert_bool(FileAccess.file_exists(spool_path)).is_true()

	sink.close()

	assert_bool(sink.last_promotion_ok).is_true()
	assert_bool(sink.file_path.begins_with(HttpBatchSink.OUTBOX_DIR)).is_true()
	assert_bool(FileAccess.file_exists(sink.file_path)).is_true()
	assert_bool(FileAccess.file_exists(spool_path)).is_false()
	var events: Array = sink.read_all()
	assert_int(events.size()).is_equal(1)

	DirAccess.remove_absolute(ProjectSettings.globalize_path(sink.file_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(HttpBatchSink.OUTBOX_DIR))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://telemetry"))


## With no endpoint configured the uploader must be completely inert: a local-only
## build never opens a socket. The overrides are made authoritative so "no endpoint"
## is stated by the case rather than inherited from the shipped project.godot, which
## now names a server.
func test_uploader_is_inert_without_an_endpoint() -> void:
	var uploader: TelemetryUploader = TelemetryUploader.new()
	uploader.name = "TestTelemetryUploader"
	uploader.overrides_are_authoritative = true
	add_child(uploader)
	auto_free(uploader)
	assert_bool(uploader.endpoint().is_empty()).is_true()
	assert_bool(uploader.is_enabled()).is_false()
#endregion



#region Seeds, run numbers, direction, defeat cause
## A run must be reproducible from its seed: the same seed has to give the same deck
## order and the same rolls, which is what makes a telemetry outlier replayable.
func test_the_run_seed_reproduces_shuffle_and_rolls() -> void:
	var first: GameState = GameState.new()
	first.set_run_seed(4242)
	first.build_deck()
	var second: GameState = GameState.new()
	second.set_run_seed(4242)
	second.build_deck()

	var first_order: Array[int] = []
	for card: Card in first.deck:
		first_order.append(card.base_value)
	var second_order: Array[int] = []
	for card: Card in second.deck:
		second_order.append(card.base_value)
	assert_array(first_order).is_equal(second_order)

	var first_roll: int = DiceRoller.roll(20, first.rng)
	var second_roll: int = DiceRoller.roll(20, second.rng)
	assert_int(first_roll).is_equal(second_roll)
	assert_int(first.run_seed).is_equal(4242)


## The seed is recorded on the run, so a designer can reload any flagged battle.
func test_the_seed_is_recorded_on_the_run() -> void:
	var sink: MemorySink = MemorySink.new()
	var ui: ScriptedUI = ScriptedUI.new()
	var manager: GameManager = _prepare(sink, ui, "seed")
	var allies: Array[UnitData] = [_ally_data()]

	await manager.setup_game(allies, _waves(), ui, _config())

	var started: Dictionary = _events_of(sink, "run_started")[0]
	var seed_value: int = started.get("run_seed", -1)
	assert_int(seed_value).is_equal(SEED)
	var ended: Dictionary = _events_of(sink, "run_ended")[0]
	assert_int(ended.get("run_seed", -1)).is_equal(SEED)


## How many battles this player has started, so reports can slice new from veteran.
func test_the_run_number_increments_per_battle() -> void:
	var sink: MemorySink = MemorySink.new()
	var consent_path: String = "%s/consent_runs.json" % _temp_dir
	var player_path: String = "%s/player_runs.txt" % _temp_dir
	TelemetryConsent.new(consent_path).decide(true)
	var recorder: TelemetryManager = TelemetryManager.new(consent_path, _temp_dir, player_path, sink)
	assert_int(recorder.player_run_number).is_equal(0)

	recorder.start_run(GameState.new())
	var first_number: int = recorder.player_run_number
	assert_int(first_number).is_greater(0)
	recorder.start_run(GameState.new())
	assert_int(recorder.player_run_number).is_equal(first_number + 1)
	recorder.shutdown()


## Turn totals must split by direction, so a report never has to guess which side a
## "hp_lost" belongs to.
func test_turn_totals_split_damage_by_direction() -> void:
	var sink: MemorySink = MemorySink.new()
	var ui: ScriptedUI = ScriptedUI.new()
	var manager: GameManager = _prepare(sink, ui, "direction")
	var allies: Array[UnitData] = [_ally_data()]

	await manager.setup_game(allies, _waves(), ui, _config())

	var player_turn: Dictionary = _turn_ended(sink, 0).get("outcome", {})
	var dealt: int = player_turn.get("enemy_hp_lost", -1)
	var taken: int = player_turn.get("ally_hp_lost", -1)
	assert_int(dealt).is_greater(0)
	assert_int(taken).is_equal(0)

	var enemy_turn: Dictionary = _turn_ended(sink, 1).get("outcome", {})
	var dealt_1: int = enemy_turn.get("enemy_hp_lost", -1)
	var taken_1: int = enemy_turn.get("ally_hp_lost", -1)
	assert_int(dealt_1).is_equal(0)
	assert_int(taken_1).is_greater(0)


## A defeat must name the enemy and skill that killed the last ally: the single most
## useful stat for finding an overtuned encounter.
func test_a_defeat_records_what_killed_the_run() -> void:
	var sink: MemorySink = MemorySink.new()
	var ui: ScriptedUI = ScriptedUI.new()
	ui.passive = true
	var manager: GameManager = _prepare(sink, ui, "defeat")
	var fragile: UnitData = _ally_data()
	fragile.max_hp = 6
	var allies: Array[UnitData] = [fragile]

	await manager.setup_game(allies, _waves(), ui, _config())

	var ended: Array = _events_of(sink, "run_ended")
	assert_int(ended.size()).is_equal(1)
	var end_event: Dictionary = ended[0]
	var victory: bool = end_event.get("victory", true)
	assert_bool(victory).is_false()

	var killed_by: Dictionary = end_event.get("killed_by", {})
	assert_bool(killed_by.is_empty()).is_false()
	assert_str(str(killed_by.get("kind", ""))).is_equal("enemy_skill")
	assert_str(str(killed_by.get("unit_id", ""))).is_equal("striker")
	assert_bool(str(killed_by.get("source_skill_id", "")).begins_with("normal_enemy_")).is_true()
	var deaths: Array = end_event.get("ally_deaths", [])
	assert_int(deaths.size()).is_greater(0)


## A victory has nothing that killed the run, so killed_by stays empty.
func test_a_victory_has_no_killed_by() -> void:
	var sink: MemorySink = MemorySink.new()
	var ui: ScriptedUI = ScriptedUI.new()
	var manager: GameManager = _prepare(sink, ui, "victed")
	var allies: Array[UnitData] = [_ally_data()]

	await manager.setup_game(allies, _waves(), ui, _config())

	var end_event: Dictionary = _events_of(sink, "run_ended")[0]
	assert_bool(end_event.get("victory", false)).is_true()
	var killed_by: Dictionary = end_event.get("killed_by", {})
	assert_bool(killed_by.is_empty()).is_true()
#endregion

