<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Managers/GameManager.gd` — `class_name GameManager` extends `Node`

`901` lines · [back to the map](../../CODEBASE_MAP.md)

> Orchestrates the full game loop. Holds GameState + GameUI references. All player interaction flows through async callables injected into SkillContext.

Sections: Enums · Constants · Lifecycle Methods · Setup · Main Game Loop · Player Action Phase · Debug Commands · Context Builders · (+6 more)
- L25-29 `enum StepOutcome` = CONTINUE_ROUND

Constants:
- L39 `ENEMY_SKILL_OVERLAP_LEAD: float = 0.6` — Fraction of an enemy's skill animation that plays before the next enemy may start its own. Below 1.0 the previous enemy's wind-down overlaps the next one's wind…
- L596 `DEBUG_BUILD_ENGINE: int = -1` — The tester tools themselves live in Managers/DebugCommandRunner.gd, which also owns the constants naming their scopes and their result previews (`DebugCommandRu…
- L597 `DEBUG_BUILD_FORCED_OFF: int = 0`
- L598 `DEBUG_BUILD_FORCED_ON: int = 1`

State:
- L6 `state: GameState`
- L7 `ui: GameUI`
- L8 `current_intents: Array[EnemyIntent] = []`
- L9 `game_running: bool = false`
- L10 `instructions_shown: bool = false`
- L14 `telemetry: TelemetryManager = TelemetryManager.new()` — Passive gameplay recorder (see Managers/TelemetryManager.gd). It is a no-op until the player has agreed to telemetry, so every hook below is safe to call uncond…
- L15 `_debug: DebugCommandRunner = DebugCommandRunner.new()`
- L19 `checkpoints: RunCheckpoint = null` — The run-checkpoint seam (Core/Save/RunCheckpoint.gd): where a run in progress is written so the next launch can offer to continue it. Null in a headless test an…
- L20 `_deciding: bool = false`
- L604 `debug_build_override: int = DEBUG_BUILD_ENGINE` — Test seam for `debug_tools_enabled()`. `DEBUG_BUILD_ENGINE` is the default and the only value game code ever leaves behind; GDTest/DebugMenuTest.gd sets it to `…

Public API:
- L68-92 `setup_game(ally_data: Array[UnitData], wave_defs: Array, p_ui: GameUI, config: Dictionary = {}) -> void` — The game state initializer (kickoff): 1. It takes the starting data to configures the game state. 2. Initialize both allies and enemies to assign them unit data…
- L119-136 `resume_game(snapshot: Dictionary, db: GameDatabase, p_ui: GameUI, config: Dictionary = {}) -> bool` — Restores a run from a checkpoint and rejoins the turn loop where it stopped. The board, both piles, the merge table, the shared bag, the rolled intents and the…
- L145-148 `checkpoint_now() -> void` — Writes a checkpoint now, for a change the player made outside a turn action: the shared bag changes every ally's numbers, and the inventory window writes it thr…
- L613-616 `static debug_tools_enabled() -> bool` — Build-type gate for every tester tool (the Debug menu, the F1 hotkey and the "debug" action). Editor runs and debug exports report `true`; a **release** export…

Private:
- L48-50 `_ready`
- L94-103 `_spawn_wave`
- L156-187 `_run_game_loop`
- L192-195 `_show_intro_once`
- L198-221 `_begin_turn`
- L224-230 `_turn_header`
- L236-242 `_reset_turn_state`
- L249-258 `_settle_player_phase`
- L263-266 `_reset_enemy_shields`
- L273-282 `_settle_enemy_turn`
- L288-299 `_tick_round`
- L305-306 `_close_turn_record`
- L309-311 `_checkpoint`
- L314-316 `_clear_checkpoint`
- L322-325 `_exit_tree`
- L326-327 `_show_instructions`
- L346-425 `_player_action_phase`
- L436-445 `_resolve_enemy_clear_after_action`
- L448-516 `_handle_play`
- L518-546 `_handle_ally_ultimate`
- L548-552 `_refresh_enemy_intents`
- L553-573 `_handle_merge`
- L576-584 `_handle_convert`
- L624-628 `_handle_debug_command`
- L633-635 `_reroll_and_show_intents`
- L638-641 `_respawn_wave_and_show`
- L646-647 `_build_ally_context`
- L650-651 `_build_enemy_context`
- L655-657 `_resolve_skill`
- L662-664 `_run_hook`
- L669-679 `_roll_enemy_intents`
- L682-734 `_resolve_enemy_turns`
- L736-755 `_execute_enemy_ultimate`
- L759-778 `_try_advance_wave`
- L787-814 `_finish_battle`
- L817-821 `_clear_all_moxie`
- L824-825 `_has_remaining_waves`
- L828-829 `_is_final_wave_cleared`
- L838-856 `_end_of_turn_cleanup`
- L861-898 `_log_status_event`

Uses: Card, ColorUtils, DebugCommandRunner, DiceRoller, EnemyIntent, GameDatabase, GameState, GameUI, HookEvent, ModifierQuery, RunCheckpoint, RunRng, RunSaveSerializer, SkillContext, SkillContextFactory, SkillData, SkillEffect, TelemetryManager, TelemetrySchema, Unit, UnitData
Used by: GDTest/BattleEndTest.gd, GDTest/CardFlashPolicyTest.gd, GDTest/DebugMenuTest.gd, GDTest/EnemyTurnOverlapTest.gd, GDTest/RunSaveCheckpointTest.gd, GDTest/RunSaveResumePlaytestTest.gd, GDTest/TelemetryTest.gd, GDTest/TurnLoopTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/InventoryBinding.gd, Scenes/BattleScene/PauseMenuBinding.gd, Scenes/BattleScene/PileViewerBinding.gd, Scenes/BattleScene/RunSaveBinding.gd, Scenes/HUD/BattleOverlayController.gd, Tools/BattleSimulator.gd
Loads: —

