class_name GameManager
extends Node
## Orchestrates the full game loop. Holds GameState + GameUI references.
## All player interaction flows through async callables injected into SkillContext.

var state: GameState
var ui: GameUI
var current_intents: Array[EnemyIntent] = []
var game_running: bool = false
## Passive gameplay recorder (see Managers/TelemetryManager.gd). It is a no-op
## until the player has agreed to telemetry, so every hook below is safe to call
## unconditionally.
var telemetry: TelemetryManager = TelemetryManager.new()
var _debug: DebugCommandRunner = DebugCommandRunner.new()
## The run-checkpoint seam (Core/Save/RunCheckpoint.gd): where a run in progress is written so
## the next launch can offer to continue it. Null in a headless test and in any scene that never
## attached one, so the turn loop writes nothing to disk unless a player is offered a resume.
var checkpoints: RunCheckpoint = null
var _deciding: bool = false
var _can_merge_during_playback: bool = false

#region Enums
## What a round step decided about what happens next. The loop reads one of these per step
## so every exit stays visible on its own line (see _run_game_loop).
enum StepOutcome {
	CONTINUE_ROUND, ## run the next step of this round
	NEXT_TURN,      ## this round is done; the next one starts fresh
	BATTLE_OVER,    ## the run ended; the loop stops
}
#endregion


#region Constants
## Fraction of an enemy's skill animation that plays before the next enemy may
## start its own. Below 1.0 the previous enemy's wind-down overlaps the next
## one's wind-up (the "fast mode" feel), so a three-enemy phase no longer costs
## three full animation tails back to back. 1.0 restores strictly sequential
## turns. Enemy Ultimates always play in full, so the dramatic beat stays intact.
const ENEMY_SKILL_OVERLAP_LEAD: float = 0.6
#endregion


#region Lifecycle Methods
func _ready() -> void:
	_debug.intents_reroll_requested.connect(_reroll_and_show_intents)
	_debug.wave_respawn_requested.connect(_respawn_wave_and_show)
#endregion


#region Setup
## Kickoff: seeds the run, applies config, wires allies/enemies and the wave roster, sets up
## the UI and deck, then runs the loop. `ally_data` supplies the allies (enemies spawn in
## _spawn_wave); `wave_defs` is an array of Array[UnitData]; `p_ui` is the game UI scene.
func setup_game(
	ally_data: Array[UnitData],
	wave_defs: Array,
	p_ui: GameUI,
	config: Dictionary = {}
) -> void:
	state = GameState.new()
	ui = p_ui
	# ORDER: seed before apply_config; rollout keyed on seed, replay+telemetry need it.
	state.set_run_seed(GameState.seed_from_config(config))
	state.apply_config(config)

	state.wave_definitions = wave_defs
	state.initialize_allies(ally_data)
	telemetry.start_run(state)
	_spawn_wave(0)
	state.build_deck() # the decklist was already applied by state.apply_config(config)

	game_running = true
	await _run_game_loop()

func _spawn_wave(wave_index: int) -> void:
	state.current_wave = wave_index
	if wave_index < state.wave_definitions.size():
		var enemy_data: Array[UnitData] = []
		var wave_units: Array = state.wave_definitions[wave_index]
		for ud: UnitData in wave_units:
			enemy_data.append(ud)
		state.initialize_enemies(enemy_data)
		EventBus.wave_started.emit(wave_index)
		_run_hook(HookEvent.on_wave_start(state, wave_index))


## Restores a run from a checkpoint and rejoins the turn loop where it stopped: the board, both
## piles, the merge table, the bag, the rolled intents and the exact position of every seeded
## stream come back as they were, so the run *continues* rather than replays. Intents were rolled
## before the snapshot, so the loop rejoins the player phase without rolling them again.
## @param snapshot - what `Core/Save/RunSaveStore.gd` read back; `db` is this build's data, `p_ui`
## the scene that draws the resumed board, `config` what setup_game() was given
## @return false when the snapshot cannot be trusted, leaving this manager untouched
func resume_game(
	snapshot: Dictionary,
	db: GameDatabase,
	p_ui: GameUI,
	config: Dictionary = {}
) -> bool:
	var restored: RunSaveSerializer.RestoredRun = RunSaveSerializer.deserialize(snapshot, db, config)
	if not restored.ok or restored.state == null:
		return false
	state = restored.state
	ui = p_ui
	current_intents = restored.intents
	game_running = true
	telemetry.start_run(state)
	telemetry.was_debug_tainted = restored.debug_tainted
	await _run_game_loop(true)
	return true


## Writes a checkpoint now, for a change the player made outside a turn action: the shared bag
## changes every ally's numbers, and the inventory window writes it through `GameState` directly,
## so a quit right after packing it has to keep the bag the player packed.
##
## Refused unless the board is parked on the player's answer (`_deciding`): the bag can be opened
## during an enemy turn too, and a snapshot taken there would freeze a half-resolved round.
func checkpoint_now() -> void:
	if not _deciding:
		return
	_checkpoint()
#endregion


#region Main Game Loop
# DRIVER: round-loop order pinned by GDTest/TurnLoopTest.gd; read it before reorder.
func _run_game_loop(resuming_mid_turn: bool = false) -> void:
	if resuming_mid_turn:
		ui.show_enemy_intents(current_intents)

	while game_running:
		if not resuming_mid_turn:
			_begin_turn()
		resuming_mid_turn = false

		await _player_action_phase()
		if not game_running:
			break                                  # a lethal action already ended the run

		var after_player: StepOutcome = await _settle_player_phase()
		if after_player == StepOutcome.BATTLE_OVER:
			break
		if after_player == StepOutcome.NEXT_TURN:
			state.turn_number += 1                 # the new wave gets a full turn first
			continue

		_reset_enemy_shields()
		await _resolve_enemy_turns()
		var after_enemy: StepOutcome = await _settle_enemy_turn()
		if after_enemy == StepOutcome.BATTLE_OVER:
			break

		var after_tick: StepOutcome = await _tick_round()
		if after_tick == StepOutcome.BATTLE_OVER:
			break
		state.turn_number += 1


func _begin_turn() -> void:
	EventBus.turn_started.emit(state.turn_number)

	_roll_enemy_intents()
	ui.show_enemy_intents(current_intents)

	_reset_turn_state()

	state.draw_cards_to_limit()

	telemetry.record_turn_started(state, current_intents, state.get_dice_size(state.turn_number))

	state.actions_left = state.actions_per_turn
	state.merges_left = state.merges_per_turn
	state.next_skill_bonus = 0
	_run_hook(HookEvent.on_turn_start(state, state.turn_number))


func _reset_turn_state() -> void:
	for ally: Unit in state.allies:
		ally.ult_used_this_turn = false
		if not ally.is_dead:
			ally.reset_shield()
	for enemy: Unit in state.enemies:
		enemy.ult_used_this_turn = false


func _settle_player_phase() -> StepOutcome:
	_run_hook(HookEvent.on_player_phase_end(state))
	state.end_player_turn_cleanup()
	if not state.all_enemies_dead():
		return StepOutcome.CONTINUE_ROUND
	_close_turn_record()
	if _try_advance_wave():
		return StepOutcome.NEXT_TURN
	await _finish_battle(true, TelemetryManager.REASON_FINAL_WAVE)
	return StepOutcome.BATTLE_OVER


func _reset_enemy_shields() -> void:
	for enemy: Unit in state.enemies:
		if not enemy.is_dead:
			enemy.reset_shield()


func _settle_enemy_turn() -> StepOutcome:
	if state.all_allies_dead():
		_close_turn_record()
		await _finish_battle(false, TelemetryManager.REASON_ALL_ALLIES_DEAD)
		return StepOutcome.BATTLE_OVER
	if state.all_enemies_dead() and not _try_advance_wave():
		_close_turn_record()
		await _finish_battle(true, TelemetryManager.REASON_FINAL_WAVE)
		return StepOutcome.BATTLE_OVER
	return StepOutcome.CONTINUE_ROUND


func _tick_round() -> StepOutcome:
	_end_of_turn_cleanup()
	_close_turn_record()
	if state.all_allies_dead():
		await _finish_battle(false, TelemetryManager.REASON_STATUS_TICK)
		return StepOutcome.BATTLE_OVER
	if state.all_enemies_dead():
		if _try_advance_wave():
			return StepOutcome.NEXT_TURN
		await _finish_battle(true, TelemetryManager.REASON_FINAL_WAVE)
		return StepOutcome.BATTLE_OVER
	return StepOutcome.NEXT_TURN


func _close_turn_record() -> void:
	telemetry.record_turn_ended(state)


func _checkpoint() -> void:
	if checkpoints != null:
		checkpoints.capture(state, current_intents, telemetry.was_debug_tainted)


func _clear_checkpoint() -> void:
	if checkpoints != null:
		checkpoints.clear()


func _exit_tree() -> void:
	if game_running and state != null:
		telemetry.abandon_run(state)

#endregion


#region Player Action Phase
func _player_action_phase() -> void:
	ui.show_game_state(state)
	ui.show_hand_and_resources(state)
	_checkpoint()
		
	while true:
		telemetry.begin_decision(state, current_intents)
		_deciding = true
		var action: Dictionary = await ui.get_player_action(state)
		_deciding = false
		telemetry.note_action_received()
		var action_type: String = str(action.get("type", ""))
		var end_phase: bool = false

		match action_type:
			"play":
				var play_card: Card = action["card"]
				var target_ally: Unit = action["target_ally"]
				await _handle_play(play_card, target_ally)
				if _resolve_enemy_clear_after_action():
					end_phase = true # final wave cleared: the battle is won

			"merge":
				var card_a: Card = action["card_a"]
				var card_b: Card = action["card_b"]
				_handle_merge(card_a, card_b)

			"convert":
				_handle_convert()

			"ultimate":
				var caster: Unit = action["caster"]
				await _handle_ally_ultimate(caster)
				if _resolve_enemy_clear_after_action():
					end_phase = true

			"stats":
				ui.show_game_state(state)

			"hand":
				pass

			"debug":
				telemetry.mark_debug_tainted()
				_handle_debug_command(action)
				if _debug.result_request != DebugCommandRunner.RESULT_NONE:
					var preview_victory: bool = _debug.result_request == DebugCommandRunner.RESULT_VICTORY
					_debug.result_request = DebugCommandRunner.RESULT_NONE
					await _finish_battle(preview_victory, TelemetryManager.REASON_DEBUG_PREVIEW)
					end_phase = true
				elif _resolve_enemy_clear_after_action():
					end_phase = true

			"end_turn":
				end_phase = true
			"give_up":
				ui.show_message("You gave up the run.")
				_close_turn_record()
				await _finish_battle(false, TelemetryManager.REASON_ABANDONED, true)
				end_phase = true
			_:
				ui.show_message("Unknown action.")

		telemetry.end_decision(action, state)
		if end_phase:
			break
		_checkpoint()
		ui.show_hand_and_resources(state)


func _resolve_enemy_clear_after_action() -> bool:
	if not state.all_enemies_dead():
		return false
	if state.wave_transition_mode == GameState.WaveTransition.IMMEDIATE_SKIP \
			and _try_advance_wave():
		current_intents.clear() # New wave skips acting this turn
		ui.show_game_state(state)
		ui.show_enemy_intents(current_intents)
		return false
	return true # FULL_TURN / FINAL_WAVE: exit player phase immediately


func _handle_play(card: Card, ally: Unit) -> void:
	if ally.is_dead:
		ui.show_message(ColorUtils.colorize("That ally is defeated.", ColorUtils.COLOR_DEAD))
		return
	if not state.play_card_on_ally(card, ally):
		ui.show_message("Can't play that card (no actions)")
		return

	ui.on_card_played(card, state)
	EventBus.card_played.emit(card, ally)
	
	var skill: SkillData = ally.data.skill_1 if card.is_odd() else ally.data.skill_2
	var card_str: String = ColorUtils.colorize(str(card.get_effective_value()) + " V", ColorUtils.COLOR_CARD)
	var ally_str: String = ColorUtils.unit_name(ally.data.display_name, ally.is_ally)
	var skill_str: String = ColorUtils.colorize(skill.skill_name, ColorUtils.COLOR_HEADER)
	var merged_str: String = ""
	if card.is_double_merged:
		merged_str = ColorUtils.colorize("Double merged ", ColorUtils.COLOR_CARD)
	elif card.is_merged:
		merged_str = ColorUtils.colorize("Merged ", ColorUtils.COLOR_CARD)
	else:
		merged_str = ""

	ui.show_message("%s plays (%s) → %s%s" % [
		ally_str, card_str, merged_str, skill_str
	])

	var ctx: SkillContext = _build_ally_context(ally, card)
	
	await _resolve_skill(skill, ctx)
	_run_hook(HookEvent.on_card_played(state, card, ally))
	for intent: EnemyIntent in current_intents:
		intent.recalculate()
	ui.show_enemy_intents(current_intents)

	var rank: int = 0
	if card.is_double_merged:
		rank = 2
	elif card.is_merged:
		rank = 1

	_can_merge_during_playback = not state.all_enemies_dead()
	await ui.play_unit_skill(
		ally,
		1 if card.is_odd() else 2,
		rank,
		1.0,
		skill,
		ctx.camera_focus(),
		ctx.is_merged
	)
	_can_merge_during_playback = false

	if _is_final_wave_cleared():
		return

	var moxie_gain: int = state.modified_value(ModifierQuery.MOXIE, card.get_effective_value(), ally, ally, card)
	var moxie_gained: int = ally.gain_moxie(moxie_gain)
	if moxie_gained > 0:
		var moxie_str: String = ColorUtils.colorize(
			"+%d Moxie (%d/%d)" % [moxie_gained, ally.moxie, ally.max_moxie],
			ColorUtils.COLOR_CARD
		)
		ui.show_message("%s → %s" % [ColorUtils.unit_name(ally.data.display_name, ally.is_ally), moxie_str])
	_refresh_enemy_intents()

func _handle_ally_ultimate(ally: Unit) -> void:
	if ally == null or ally.is_dead:
		ui.show_message(ColorUtils.colorize("That ally is defeated.", ColorUtils.COLOR_DEAD))
		return
	if not ally.can_cast_ultimate:
		ui.show_message("Ultimate not ready (%d/%d Moxie)." % [ally.moxie, ally.max_moxie])
		return

	var ult: SkillData = ally.data.ultimate
	ally.consume_moxie()
	EventBus.ultimate_cast.emit(ally, ult.skill_name)

	var ally_str: String = ColorUtils.unit_name(ally.data.display_name, ally.is_ally)
	var ult_str: String = ColorUtils.colorize("★ ULTIMATE: %s ★" % ult.skill_name, ColorUtils.COLOR_CARD)
	ui.show_message("%s unleashes %s!" % [ally_str, ult_str])

	var saved_bonus: int = state.next_skill_bonus
	state.next_skill_bonus = 0
	var ctx: SkillContext = _build_ally_context(ally, null)

	await _resolve_skill(ult, ctx)
	_run_hook(HookEvent.on_ultimate_cast(state, ult, ally))
	state.next_skill_bonus += saved_bonus

	_can_merge_during_playback = not state.all_enemies_dead()
	await ui.play_unit_ultimate(ally, ctx.camera_focus(), ult)
	_can_merge_during_playback = false
	_refresh_enemy_intents()

func _refresh_enemy_intents() -> void:
	for intent: EnemyIntent in current_intents:
		intent.recalculate()
	ui.show_enemy_intents(current_intents)
	
func _handle_merge(a: Card, b: Card) -> void:
	var result: Card = _apply_merge(a, b)
	if result != null:
		telemetry.note_merge_result(result)


## Whether a merge the player drops right now runs immediately instead of being refused. True only
## while an ally's skill or ultimate is playing, which is the window `try_merge_during_playback`
## serves; the scene reads it to decide whether the drop target may light up.
func can_merge_during_playback() -> bool:
	return _can_merge_during_playback


## A merge the player dropped while an ally's skill or ultimate was playing. The cast has already
## resolved every effect it will ever apply (what is left is the animation), so the merge runs now,
## folding from where the card was let go of, instead of waiting for the board to be handed back.
## A merged stone that clears the board closes the window, since there is nothing left to merge into.
## @return false when no cast is playing or the pair cannot merge, so the caller can refuse the drop
func try_merge_during_playback(card_a: Card, card_b: Card) -> bool:
	if not _can_merge_during_playback:
		return false
	var refusal: String = _merge_refusal(card_a, card_b)
	if refusal != "":
		ui.show_message(refusal)
		return false
	var action: Dictionary = {"type": "merge", "card_a": card_a, "card_b": card_b}
	telemetry.begin_instant_merge(state, current_intents)
	var result: Card = _apply_merge(card_a, card_b)
	telemetry.end_instant_merge(action, result)
	if result == null:
		return false
	if state.all_enemies_dead():
		_can_merge_during_playback = false
	_refresh_enemy_intents()
	return true


func _merge_refusal(card_a: Card, card_b: Card) -> String:
	if state.merges_left <= 0:
		return "No merges left this turn."
	var error: String = state.get_merge_error(card_a, card_b)
	if error != "":
		return "Invalid merge: " + error
	return ""


func _apply_merge(card_a: Card, card_b: Card) -> Card:
	var refusal: String = _merge_refusal(card_a, card_b)
	if refusal != "":
		ui.show_message(refusal)
		return null
	var result: Card = state.try_merge(card_a, card_b)
	if result == null:
		ui.show_message("Invalid merge.")
		return null
	state.merges_left -= 1
	ui.on_cards_merged(card_a, card_b, result, state)
	ui.show_message("Merged → %s" % ColorUtils.card_value(result.get_effective_value()))
	_run_hook(HookEvent.on_card_merged(state, result))
	return result


func _handle_convert() -> void:
	if state.actions_left <= 0:
		ui.show_message("No actions left to convert")
		return
	state.actions_left -= 1
	state.merges_left += 1
	ui.show_message("Converted 1 action → 1 merge. (Actions:%d Merges:%d)" % [
		state.actions_left, state.merges_left
	])
#endregion


#region Debug Commands
## The tester tools themselves live in Managers/DebugCommandRunner.gd, which also owns
## the constants naming their scopes and their result previews
## (`DebugCommandRunner.SCOPE_*` / `DebugCommandRunner.RESULT_*`). What stays here is
## the build-type gate, because the turn loop - not the UI - is what refuses a tool in
## a release build.
## Values for `debug_build_override`: the engine decides, or the suite forces the
## release / debug answer so the gate below can be exercised without an export.
const DEBUG_BUILD_ENGINE: int = -1
const DEBUG_BUILD_FORCED_OFF: int = 0
const DEBUG_BUILD_FORCED_ON: int = 1
## Test seam for `debug_tools_enabled()`. `DEBUG_BUILD_ENGINE` is the default and the
## only value game code ever leaves behind; GDTest/DebugMenuTest.gd sets it to
## `DEBUG_BUILD_FORCED_OFF` to prove a release build refuses every debug command. It
## cannot be written from exported data, so it can never re-enable the tools in a
## release build.
static var debug_build_override: int = DEBUG_BUILD_ENGINE


## Build-type gate for every tester tool (the Debug menu, the F1 hotkey and the
## "debug" action). Editor runs and debug exports report `true`; a **release** export
## reports `false`, so a shipped build can never open the overlay or apply a debug
## command — even if `BattleScene.debug_menu_enabled` was left on in the inspector or
## the scene file was edited by hand. The headless gdUnit4 run uses the editor binary,
## so the tools stay available to the suite.
static func debug_tools_enabled() -> bool:
	if debug_build_override >= 0:
		return debug_build_override == DEBUG_BUILD_FORCED_ON
	return OS.is_debug_build()


func _handle_debug_command(action: Dictionary) -> void:
	if not debug_tools_enabled():
		_debug.log_line(ui, "Debug tools are disabled in release builds.")
		return
	_debug.apply(action, state, ui)


func _reroll_and_show_intents() -> void:
	_roll_enemy_intents()
	ui.show_enemy_intents(current_intents)


func _respawn_wave_and_show() -> void:
	_spawn_wave(state.current_wave)
	ui.show_game_state(state)
	_reroll_and_show_intents()
#endregion


#region Context Builders
func _build_ally_context(ally: Unit, card: Card) -> SkillContext:
	return SkillContextFactory.build_ally_context(ally, card, state, ui, telemetry)


func _build_enemy_context(enemy: Unit, intent: EnemyIntent) -> SkillContext:
	return SkillContextFactory.build_enemy_context(enemy, intent, state, ui)
#endregion

#region Skill Resolution
func _resolve_skill(skill: SkillData, ctx: SkillContext) -> void:
	for effect: SkillEffect in skill.get_active_effects(ctx.is_merged):
		await effect.execute(ctx)
#endregion


#region Combat Hooks
func _run_hook(event: HookEvent) -> void:
	for record: Dictionary in state.dispatch_hook(event):
		var text: String = str(record.get("text", ""))
		if text != "":
			ui.show_message(text)
#endregion


#region Enemy Turn
func _roll_enemy_intents() -> void:
	current_intents.clear()
	var dice_sides: int = state.get_dice_size(state.turn_number) # 0-based
	for enemy: Unit in state.enemies:
		if enemy.is_dead:
			continue
		var roll: int = DiceRoller.roll(dice_sides, state.rng_for(RunRng.STREAM_ENEMY_INTENT))
		var intent: EnemyIntent = EnemyIntent.new(enemy, roll, state)
		current_intents.append(intent)


func _resolve_enemy_turns() -> void:
	for intent: EnemyIntent in current_intents:
		ui.clear_unit_intent(intent.enemy)
	
		if intent.enemy.is_dead:
			continue
			
		var enemy_name: String = ColorUtils.unit_name(intent.enemy.data.display_name, intent.enemy.is_ally)
		var dice_value: String = ColorUtils.colorize(str(intent.effective_value) + " V", ColorUtils.COLOR_CARD)
		var skill_name: String = ColorUtils.colorize(intent.skill.skill_name, ColorUtils.COLOR_HEADER)
		var condition_met: String = ""
		if intent.condition_met == true:
			condition_met = ColorUtils.colorize("Merged ", ColorUtils.COLOR_CARD)
		ui.show_message("%s plays (%s) → %s%s" % [
			enemy_name, dice_value, condition_met, skill_name
		])

		var ctx: SkillContext = _build_enemy_context(intent.enemy, intent)
		telemetry.begin_enemy_action(intent.enemy, intent.skill, intent)
		await _resolve_skill(intent.skill, ctx)
	
		var skill_index: int = 1 if intent.effective_value % 2 == 1 else 2
		var rank: int = 1 if intent.condition_met else 0
	
		await ui.play_unit_skill(
			intent.enemy,
			skill_index,
			rank,
			ENEMY_SKILL_OVERLAP_LEAD,
			intent.skill,
			ctx.camera_focus(),
			ctx.is_merged
		)
	
		intent.enemy.clear_value_modifier()
		telemetry.end_enemy_action()
		if state.all_allies_dead():
			break
			
		if not intent.enemy.is_dead:
			intent.enemy.gain_moxie(intent.moxie_gain())
			if intent.enemy.can_cast_ultimate:
				await _execute_enemy_ultimate(intent.enemy)
				telemetry.end_enemy_action()
				if state.all_allies_dead():
					break
					
		if state.all_allies_dead():
			break

func _execute_enemy_ultimate(enemy: Unit) -> void:
	var ult: SkillData = enemy.data.ultimate
	enemy.consume_moxie()
	EventBus.ultimate_cast.emit(enemy, ult.skill_name)
	
	var enemy_name: String = ColorUtils.unit_name(enemy.data.display_name, enemy.is_ally)
	var ult_str: String = ColorUtils.colorize("ULTIMATE: %s" % ult.skill_name, ColorUtils.COLOR_ENEMY)
	ui.show_message("%s unleashes %s!" % [enemy_name, ult_str])
	
	var dummy_intent: EnemyIntent = EnemyIntent.new(enemy, 0, state)
	var ctx: SkillContext = _build_enemy_context(enemy, dummy_intent)
	ctx.card_value = 0
	ctx.is_merged = false

	telemetry.begin_enemy_action(enemy, ult, null)
	await _resolve_skill(ult, ctx)
	_run_hook(HookEvent.on_ultimate_cast(state, ult, enemy))
	await ui.play_unit_ultimate(enemy, ctx.camera_focus(), ult)
#endregion

#region Wave Management
func _try_advance_wave() -> bool:
	var next_wave: int = state.current_wave + 1
	if next_wave >= state.wave_definitions.size():
		return false
	
	var wave_header: String = ColorUtils.colorize("★ WAVE %d CLEARED! ★" % (state.current_wave + 1), ColorUtils.COLOR_HEADER)
	ui.show_message(wave_header)
	
	for ally: Unit in state.allies:
		ally.reset_shield()
	match state.wave_transition_mode:
		GameState.WaveTransition.FULL_TURN:
			_spawn_wave(next_wave)
			ui.show_message(ColorUtils.colorize("New enemies appear! Player gets a full turn first.", ColorUtils.COLOR_HEADER))
		GameState.WaveTransition.IMMEDIATE_SKIP:
			_spawn_wave(next_wave)
			ui.show_message(ColorUtils.colorize("New enemies appear! They skip their first turn.", ColorUtils.COLOR_HEADER))
	return true
#endregion

#region Battle End
func _finish_battle(victory: bool, reason: String = "", abandoned: bool = false) -> void:
	game_running = false
	_clear_checkpoint()

	telemetry.end_run(victory, reason, state, abandoned)

	current_intents.clear()
	ui.show_enemy_intents(current_intents)

	_clear_all_moxie()

	ui.show_hand_and_resources(state)

	EventBus.game_over.emit(victory)
	await ui.show_battle_result(victory)


func _clear_all_moxie() -> void:
	for ally: Unit in state.allies:
		ally.clear_moxie()
	for enemy: Unit in state.enemies:
		enemy.clear_moxie()


func _has_remaining_waves() -> bool:
	return state.current_wave + 1 < state.wave_definitions.size()


func _is_final_wave_cleared() -> bool:
	return state.all_enemies_dead() and not _has_remaining_waves()
#endregion


#region Cleanup
func _end_of_turn_cleanup() -> void:
	var ticked_units: Array[Unit] = []
	ticked_units.append_array(state.allies)
	ticked_units.append_array(state.enemies)

	var header_shown: bool = false
	for unit: Unit in ticked_units:
		if unit.is_dead:
			continue
		var events: Array[Dictionary] = unit.tick_round_end_statuses()
		if events.is_empty():
			continue
		if not header_shown:
			ui.show_message(ColorUtils.colorize("End of Round", ColorUtils.COLOR_HEADER))
			header_shown = true
		for event: Dictionary in events:
			_log_status_event(unit, event)

	_run_hook(HookEvent.on_round_end(state, state.turn_number))


func _log_status_event(unit: Unit, event: Dictionary) -> void:
	var status_id: String = str(event.get("status_id", ""))
	var kind: String = str(event.get("kind", ""))
	var amount: int = TelemetrySchema.to_int(event.get("amount", 0))
	var count: int = TelemetrySchema.to_int(event.get("count", 0))
	var unit_name: String = ColorUtils.unit_name(unit.data.display_name, unit.is_ally)
	var label: String = ColorUtils.colorize(status_id.capitalize(), ColorUtils.COLOR_HEADER)

	match kind:
		"heal":
			var healed_str: String = ColorUtils.stat_value(amount)
			var hp_str: String = ColorUtils.stat_value(unit.current_hp)
			ui.show_message("%s: %s restores %s HP (HP: %s, %d round(s) left)" % [
				label, unit_name, healed_str, hp_str, maxi(0, count - 1)
			])
			EventBus.unit_healed.emit(unit, amount)
		"damage":
			var lost_str: String = ColorUtils.stat_value(amount)
			var hurt_hp_str: String = ColorUtils.stat_value(unit.current_hp)
			ui.show_message("%s: %s loses %s HP (HP: %s, %d stack(s))" % [
				label, unit_name, lost_str, hurt_hp_str, count
			])
			telemetry.begin_status_tick(status_id)
			EventBus.damage_dealt.emit(unit, unit, count, amount)
			if unit.is_dead:
				ui.show_message(ColorUtils.colorize("%s is defeated by %s!" % [
					unit.data.display_name, status_id.capitalize()
				], ColorUtils.COLOR_DEAD))
				EventBus.unit_died.emit(unit)
				_run_hook(HookEvent.on_unit_died(state, unit))
			telemetry.end_status_tick()
		"expired":
			ui.show_message("%s: %s expired on %s." % [
				label, status_id.capitalize(), unit_name
			])

#endregion
