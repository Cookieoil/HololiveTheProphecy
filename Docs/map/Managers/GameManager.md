<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Managers/GameManager.gd` — `class_name GameManager` extends `Node`

`739` lines · [back to the map](../../CODEBASE_MAP.md)

> Orchestrates the full game loop. Holds GameState + GameUI references. All player interaction flows through async callables injected into SkillContext.

Sections: Enums · Constants · Lifecycle Methods · Setup · Main Game Loop · Player Action Phase · Debug Commands · Context Builders · (+6 more)
- L24-28 `enum StepOutcome` = CONTINUE_ROUND

Constants:
- L38 `ENEMY_SKILL_OVERLAP_LEAD: float = 0.6` — Fraction of an enemy's skill animation that plays before the next enemy may start its own. Below 1.0 the previous enemy's wind-down overlaps the next one's wind…
- L476 `DEBUG_BUILD_ENGINE: int = -1` — The tester tools themselves live in Managers/DebugCommandRunner.gd, which also owns the constants naming their scopes and their result previews (`DebugCommandRu…
- L477 `DEBUG_BUILD_FORCED_OFF: int = 0`
- L478 `DEBUG_BUILD_FORCED_ON: int = 1`

State:
- L6 `state: GameState`
- L7 `ui: GameUI`
- L8 `current_intents: Array[EnemyIntent] = []`
- L9 `game_running: bool = false`
- L13 `telemetry: TelemetryManager = TelemetryManager.new()` — Passive gameplay recorder (see Managers/TelemetryManager.gd). It is a no-op until the player has agreed to telemetry, so every hook below is safe to call uncond…
- L14 `_debug: DebugCommandRunner = DebugCommandRunner.new()`
- L18 `checkpoints: RunCheckpoint = null` — The run-checkpoint seam (Core/Save/RunCheckpoint.gd): where a run in progress is written so the next launch can offer to continue it. Null in a headless test an…
- L19 `_deciding: bool = false`
- L484 `debug_build_override: int = DEBUG_BUILD_ENGINE` — Test seam for `debug_tools_enabled()`. `DEBUG_BUILD_ENGINE` is the default and the only value game code ever leaves behind; GDTest/DebugMenuTest.gd sets it to `…

Public API:
- L53-75 `setup_game(ally_data: Array[UnitData], wave_defs: Array, p_ui: GameUI, config: Dictionary = {}) -> void` — Kickoff: seeds the run, applies config, wires allies/enemies and the wave roster, sets up the UI and deck, then runs the loop. `ally_data` supplies the allies (…
- L96-112 `resume_game(snapshot: Dictionary, db: GameDatabase, p_ui: GameUI, config: Dictionary = {}) -> bool` — Restores a run from a checkpoint and rejoins the turn loop where it stopped: the board, both piles, the merge table, the bag, the rolled intents and the exact p…
- L121-124 `checkpoint_now() -> void` — Writes a checkpoint now, for a change the player made outside a turn action: the shared bag changes every ally's numbers, and the inventory window writes it thr…
- L493-496 `static debug_tools_enabled() -> bool` — Build-type gate for every tester tool (the Debug menu, the F1 hotkey and the "debug" action). Editor runs and debug exports report `true`; a **release** export…

Private:
- L43-45 `_ready`
- L77-86 `_spawn_wave`
- L132-161 `_run_game_loop`
- L164-179 `_begin_turn`
- L182-188 `_reset_turn_state`
- L191-200 `_settle_player_phase`
- L203-206 `_reset_enemy_shields`
- L209-218 `_settle_enemy_turn`
- L221-232 `_tick_round`
- L235-236 `_close_turn_record`
- L239-241 `_checkpoint`
- L244-246 `_clear_checkpoint`
- L249-251 `_exit_tree`
- L257-324 `_player_action_phase`
- L327-336 `_resolve_enemy_clear_after_action`
- L339-401 `_handle_play`
- L403-428 `_handle_ally_ultimate`
- L430-434 `_refresh_enemy_intents`
- L435-453 `_handle_merge`
- L456-464 `_handle_convert`
- L499-503 `_handle_debug_command`
- L506-508 `_reroll_and_show_intents`
- L511-514 `_respawn_wave_and_show`
- L519-520 `_build_ally_context`
- L523-524 `_build_enemy_context`
- L528-530 `_resolve_skill`
- L535-539 `_run_hook`
- L544-552 `_roll_enemy_intents`
- L555-603 `_resolve_enemy_turns`
- L605-622 `_execute_enemy_ultimate`
- L626-643 `_try_advance_wave`
- L647-661 `_finish_battle`
- L664-668 `_clear_all_moxie`
- L671-672 `_has_remaining_waves`
- L675-676 `_is_final_wave_cleared`
- L681-699 `_end_of_turn_cleanup`
- L702-736 `_log_status_event`

Uses: Card, ColorUtils, DebugCommandRunner, DiceRoller, EnemyIntent, GameDatabase, GameState, GameUI, HookEvent, ModifierQuery, RunCheckpoint, RunRng, RunSaveSerializer, SkillContext, SkillContextFactory, SkillData, SkillEffect, TelemetryManager, TelemetrySchema, Unit, UnitData
Used by: GDTest/BattleEndTest.gd, GDTest/CardFlashPolicyTest.gd, GDTest/DebugMenuTest.gd, GDTest/EnemyTurnOverlapTest.gd, GDTest/RunSaveCheckpointTest.gd, GDTest/RunSaveResumePlaytestTest.gd, GDTest/SpinePortraitFallbackTest.gd, GDTest/TelemetryTest.gd, GDTest/TurnLoopTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/InventoryBinding.gd, Scenes/BattleScene/PauseMenuBinding.gd, Scenes/BattleScene/PileViewerBinding.gd, Scenes/BattleScene/RunSaveBinding.gd, Scenes/HUD/BattleOverlayController.gd, Tools/BattleSimulator.gd
Loads: —

