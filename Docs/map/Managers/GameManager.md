<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Managers/GameManager.gd` — `class_name GameManager` extends `Node`

`780` lines · [back to the map](../../CODEBASE_MAP.md)

> Orchestrates the full game loop. Holds GameState + GameUI references. All player interaction flows through async callables injected into SkillContext.

Sections: Enums · Constants · Lifecycle Methods · Setup · Main Game Loop · Player Action Phase · Debug Commands · Context Builders · (+6 more)
- L25-29 `enum StepOutcome` = CONTINUE_ROUND

Constants:
- L39 `ENEMY_SKILL_OVERLAP_LEAD: float = 0.6` — Fraction of an enemy's skill animation that plays before the next enemy may start its own. Below 1.0 the previous enemy's wind-down overlaps the next one's wind…
- L517 `DEBUG_BUILD_ENGINE: int = -1` — The tester tools themselves live in Managers/DebugCommandRunner.gd, which also owns the constants naming their scopes and their result previews (`DebugCommandRu…
- L518 `DEBUG_BUILD_FORCED_OFF: int = 0`
- L519 `DEBUG_BUILD_FORCED_ON: int = 1`

State:
- L6 `state: GameState`
- L7 `ui: GameUI`
- L8 `current_intents: Array[EnemyIntent] = []`
- L9 `game_running: bool = false`
- L13 `telemetry: TelemetryManager = TelemetryManager.new()` — Passive gameplay recorder (see Managers/TelemetryManager.gd). It is a no-op until the player has agreed to telemetry, so every hook below is safe to call uncond…
- L14 `_debug: DebugCommandRunner = DebugCommandRunner.new()`
- L18 `checkpoints: RunCheckpoint = null` — The run-checkpoint seam (Core/Save/RunCheckpoint.gd): where a run in progress is written so the next launch can offer to continue it. Null in a headless test an…
- L19 `_deciding: bool = false`
- L20 `_can_merge_during_playback: bool = false`
- L525 `debug_build_override: int = DEBUG_BUILD_ENGINE` — Test seam for `debug_tools_enabled()`. `DEBUG_BUILD_ENGINE` is the default and the only value game code ever leaves behind; GDTest/DebugMenuTest.gd sets it to `…

Public API:
- L54-73 `setup_game(ally_data: Array[UnitData], wave_defs: Array, p_ui: GameUI, config: Dictionary = {}) -> void` — Kickoff: seeds the run, applies config, wires allies/enemies and the wave roster, sets up the UI and deck, then runs the loop. `ally_data` supplies the allies (…
- L94-110 `resume_game(snapshot: Dictionary, db: GameDatabase, p_ui: GameUI, config: Dictionary = {}) -> bool` — Restores a run from a checkpoint and rejoins the turn loop where it stopped: the board, both piles, the merge table, the bag, the rolled intents and the exact p…
- L119-122 `checkpoint_now() -> void` — Writes a checkpoint now, for a change the player made outside a turn action: the shared bag changes every ally's numbers, and the inventory window writes it thr…
- L444-445 `can_merge_during_playback() -> bool` — Whether a merge the player drops right now runs immediately instead of being refused. True only while an ally's skill or ultimate is playing, which is the windo…
- L453-469 `try_merge_during_playback(card_a: Card, card_b: Card) -> bool` — A merge the player dropped while an ally's skill or ultimate was playing. The cast has already resolved every effect it will ever apply (what is left is the ani…
- L534-537 `static debug_tools_enabled() -> bool` — Build-type gate for every tester tool (the Debug menu, the F1 hotkey and the "debug" action). Editor runs and debug exports report `true`; a **release** export…

Private:
- L44-46 `_ready`
- L75-84 `_spawn_wave`
- L128-157 `_run_game_loop`
- L160-175 `_begin_turn`
- L178-184 `_reset_turn_state`
- L187-196 `_settle_player_phase`
- L199-202 `_reset_enemy_shields`
- L205-214 `_settle_enemy_turn`
- L217-228 `_tick_round`
- L231-232 `_close_turn_record`
- L235-237 `_checkpoint`
- L240-242 `_clear_checkpoint`
- L245-247 `_exit_tree`
- L253-320 `_player_action_phase`
- L323-332 `_resolve_enemy_clear_after_action`
- L335-399 `_handle_play`
- L401-428 `_handle_ally_ultimate`
- L430-434 `_refresh_enemy_intents`
- L435-438 `_handle_merge`
- L472-478 `_merge_refusal`
- L481-494 `_apply_merge`
- L497-505 `_handle_convert`
- L540-544 `_handle_debug_command`
- L547-549 `_reroll_and_show_intents`
- L552-555 `_respawn_wave_and_show`
- L560-561 `_build_ally_context`
- L564-565 `_build_enemy_context`
- L569-571 `_resolve_skill`
- L576-580 `_run_hook`
- L585-593 `_roll_enemy_intents`
- L596-644 `_resolve_enemy_turns`
- L646-663 `_execute_enemy_ultimate`
- L667-684 `_try_advance_wave`
- L688-702 `_finish_battle`
- L705-709 `_clear_all_moxie`
- L712-713 `_has_remaining_waves`
- L716-717 `_is_final_wave_cleared`
- L722-740 `_end_of_turn_cleanup`
- L743-777 `_log_status_event`

Uses: Card, ColorUtils, DebugCommandRunner, DiceRoller, EnemyIntent, GameDatabase, GameState, GameUI, HookEvent, ModifierQuery, RunCheckpoint, RunRng, RunSaveSerializer, SkillContext, SkillContextFactory, SkillData, SkillEffect, TelemetryManager, TelemetrySchema, Unit, UnitData
Used by: GDTest/BattleEndTest.gd, GDTest/CardFlashPolicyTest.gd, GDTest/DebugMenuTest.gd, GDTest/EnemyTurnOverlapTest.gd, GDTest/RunSaveCheckpointTest.gd, GDTest/RunSaveResumePlaytestTest.gd, GDTest/SpinePortraitFallbackTest.gd, GDTest/TelemetryTest.gd, GDTest/TurnLoopTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/InventoryBinding.gd, Scenes/BattleScene/PauseMenuBinding.gd, Scenes/BattleScene/PileViewerBinding.gd, Scenes/BattleScene/RunSaveBinding.gd, Scenes/BattleScene/UnitInspectorBinding.gd, Scenes/HUD/BattleOverlayController.gd, Tools/BattleSimulator.gd
Loads: —

