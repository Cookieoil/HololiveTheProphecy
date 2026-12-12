<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Managers/GameManager.gd` — `class_name GameManager` extends `Node`

`820` lines · [back to the map](../../CODEBASE_MAP.md)

> Orchestrates the full game loop. Holds GameState + GameUI references. All player interaction flows through async callables injected into SkillContext.

Sections: Enums · Constants · Lifecycle Methods · Setup · Main Game Loop · Player Action Phase · Debug Commands · Context Builders · (+6 more)
- L24-28 `enum StepOutcome` = CONTINUE_ROUND

Constants:
- L38 `ENEMY_SKILL_OVERLAP_LEAD: float = 0.6` — Fraction of an enemy's skill animation that plays before the next enemy may start its own. Below 1.0 the previous enemy's wind-down overlaps the next one's wind…
- L526 `DEBUG_BUILD_ENGINE: int = -1` — The tester tools themselves live in Managers/DebugCommandRunner.gd, which also owns the constants naming their scopes and their result previews (`DebugCommandRu…
- L527 `DEBUG_BUILD_FORCED_OFF: int = 0`
- L528 `DEBUG_BUILD_FORCED_ON: int = 1`

State:
- L6 `state: GameState`
- L7 `ui: GameUI`
- L8 `current_intents: Array[EnemyIntent] = []`
- L9 `game_running: bool = false`
- L13 `telemetry: TelemetryManager = TelemetryManager.new()` — Passive gameplay recorder (see Managers/TelemetryManager.gd). It is a no-op until the player has agreed to telemetry, so every hook below is safe to call uncond…
- L14 `_debug: DebugCommandRunner = DebugCommandRunner.new()`
- L18 `checkpoints: RunCheckpoint = null` — The run-checkpoint seam (Core/Save/RunCheckpoint.gd): where a run in progress is written so the next launch can offer to continue it. Null in a headless test an…
- L19 `_deciding: bool = false`
- L534 `debug_build_override: int = DEBUG_BUILD_ENGINE` — Test seam for `debug_tools_enabled()`. `DEBUG_BUILD_ENGINE` is the default and the only value game code ever leaves behind; GDTest/DebugMenuTest.gd sets it to `…

Public API:
- L57-81 `setup_game(ally_data: Array[UnitData], wave_defs: Array, p_ui: GameUI, config: Dictionary = {}) -> void` — Kickoff: seeds the run, applies config, wires allies/enemies and the wave roster, sets up the UI and deck, then runs the loop. `ally_data` supplies the allies (…
- L102-118 `resume_game(snapshot: Dictionary, db: GameDatabase, p_ui: GameUI, config: Dictionary = {}) -> bool` — Restores a run from a checkpoint and rejoins the turn loop where it stopped: the board, both piles, the merge table, the bag, the rolled intents and the exact p…
- L127-130 `checkpoint_now() -> void` — Writes a checkpoint now, for a change the player made outside a turn action: the shared bag changes every ally's numbers, and the inventory window writes it thr…
- L543-546 `static debug_tools_enabled() -> bool` — Build-type gate for every tester tool (the Debug menu, the F1 hotkey and the "debug" action). Editor runs and debug exports report `true`; a **release** export…

Private:
- L47-49 `_ready`
- L83-92 `_spawn_wave`
- L138-167 `_run_game_loop`
- L170-185 `_begin_turn`
- L191-197 `_reset_turn_state`
- L204-213 `_settle_player_phase`
- L218-221 `_reset_enemy_shields`
- L228-237 `_settle_enemy_turn`
- L243-254 `_tick_round`
- L260-261 `_close_turn_record`
- L264-266 `_checkpoint`
- L269-271 `_clear_checkpoint`
- L277-279 `_exit_tree`
- L285-363 `_player_action_phase`
- L370-379 `_resolve_enemy_clear_after_action`
- L382-448 `_handle_play`
- L450-476 `_handle_ally_ultimate`
- L478-482 `_refresh_enemy_intents`
- L483-503 `_handle_merge`
- L506-514 `_handle_convert`
- L552-556 `_handle_debug_command`
- L561-563 `_reroll_and_show_intents`
- L566-569 `_respawn_wave_and_show`
- L574-575 `_build_ally_context`
- L578-579 `_build_enemy_context`
- L583-585 `_resolve_skill`
- L590-594 `_run_hook`
- L599-607 `_roll_enemy_intents`
- L610-663 `_resolve_enemy_turns`
- L665-682 `_execute_enemy_ultimate`
- L686-703 `_try_advance_wave`
- L710-734 `_finish_battle`
- L737-741 `_clear_all_moxie`
- L744-745 `_has_remaining_waves`
- L748-749 `_is_final_wave_cleared`
- L757-775 `_end_of_turn_cleanup`
- L780-817 `_log_status_event`

Uses: Card, ColorUtils, DebugCommandRunner, DiceRoller, EnemyIntent, GameDatabase, GameState, GameUI, HookEvent, ModifierQuery, RunCheckpoint, RunRng, RunSaveSerializer, SkillContext, SkillContextFactory, SkillData, SkillEffect, TelemetryManager, TelemetrySchema, Unit, UnitData
Used by: GDTest/BattleEndTest.gd, GDTest/CardFlashPolicyTest.gd, GDTest/DebugMenuTest.gd, GDTest/EnemyTurnOverlapTest.gd, GDTest/RunSaveCheckpointTest.gd, GDTest/RunSaveResumePlaytestTest.gd, GDTest/SpinePortraitFallbackTest.gd, GDTest/TelemetryTest.gd, GDTest/TurnLoopTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/InventoryBinding.gd, Scenes/BattleScene/PauseMenuBinding.gd, Scenes/BattleScene/PileViewerBinding.gd, Scenes/BattleScene/RunSaveBinding.gd, Scenes/HUD/BattleOverlayController.gd, Tools/BattleSimulator.gd
Loads: —

