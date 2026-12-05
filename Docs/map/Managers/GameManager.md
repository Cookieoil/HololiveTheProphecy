<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Managers/GameManager.gd` — `class_name GameManager` extends `Node`

`888` lines · [back to the map](../../CODEBASE_MAP.md)

> Orchestrates the full game loop. Holds GameState + GameUI references. All player interaction flows through async callables injected into SkillContext.

Sections: Enums · Constants · Lifecycle Methods · Setup · Main Game Loop · Player Action Phase · Debug Commands · Context Builders · (+6 more)
- L24-28 `enum StepOutcome` = CONTINUE_ROUND

Constants:
- L38 `ENEMY_SKILL_OVERLAP_LEAD: float = 0.6` — Fraction of an enemy's skill animation that plays before the next enemy may start its own. Below 1.0 the previous enemy's wind-down overlaps the next one's wind…
- L583 `DEBUG_BUILD_ENGINE: int = -1` — The tester tools themselves live in Managers/DebugCommandRunner.gd, which also owns the constants naming their scopes and their result previews (`DebugCommandRu…
- L584 `DEBUG_BUILD_FORCED_OFF: int = 0`
- L585 `DEBUG_BUILD_FORCED_ON: int = 1`

State:
- L6 `state: GameState`
- L7 `ui: GameUI`
- L8 `current_intents: Array[EnemyIntent] = []`
- L9 `game_running: bool = false`
- L10 `instructions_shown: bool = false`
- L14 `telemetry: TelemetryManager = TelemetryManager.new()` — Passive gameplay recorder (see Managers/TelemetryManager.gd). It is a no-op until the player has agreed to telemetry, so every hook below is safe to call uncond…
- L15 `_debug: DebugCommandRunner = DebugCommandRunner.new()`
- L19 `checkpoints: RunCheckpoint = null` — The run-checkpoint seam (Core/Save/RunCheckpoint.gd): where a run in progress is written so the next launch can offer to continue it. Null in a headless test an…
- L591 `debug_build_override: int = DEBUG_BUILD_ENGINE` — Test seam for `debug_tools_enabled()`. `DEBUG_BUILD_ENGINE` is the default and the only value game code ever leaves behind; GDTest/DebugMenuTest.gd sets it to `…

Public API:
- L67-91 `setup_game(ally_data: Array[UnitData], wave_defs: Array, p_ui: GameUI, config: Dictionary = {}) -> void` — The game state initializer (kickoff): 1. It takes the starting data to configures the game state. 2. Initialize both allies and enemies to assign them unit data…
- L118-135 `resume_game(snapshot: Dictionary, db: GameDatabase, p_ui: GameUI, config: Dictionary = {}) -> bool` — Restores a run from a checkpoint and rejoins the turn loop where it stopped. The board, both piles, the merge table, the shared bag, the rolled intents and the…
- L141-142 `checkpoint_now() -> void` — Writes a checkpoint now, for a change the player made outside a turn action: the shared bag changes every ally's numbers, and the inventory window writes it thr…
- L600-603 `static debug_tools_enabled() -> bool` — Build-type gate for every tester tool (the Debug menu, the F1 hotkey and the "debug" action). Editor runs and debug exports report `true`; a **release** export…

Private:
- L47-49 `_ready`
- L93-102 `_spawn_wave`
- L150-181 `_run_game_loop`
- L186-189 `_show_intro_once`
- L192-215 `_begin_turn`
- L218-224 `_turn_header`
- L230-236 `_reset_turn_state`
- L243-252 `_settle_player_phase`
- L257-260 `_reset_enemy_shields`
- L267-276 `_settle_enemy_turn`
- L282-293 `_tick_round`
- L299-300 `_close_turn_record`
- L303-305 `_checkpoint`
- L308-310 `_clear_checkpoint`
- L316-319 `_exit_tree`
- L320-321 `_show_instructions`
- L340-412 `_player_action_phase`
- L423-432 `_resolve_enemy_clear_after_action`
- L435-503 `_handle_play`
- L505-533 `_handle_ally_ultimate`
- L535-539 `_refresh_enemy_intents`
- L540-560 `_handle_merge`
- L563-571 `_handle_convert`
- L611-615 `_handle_debug_command`
- L620-622 `_reroll_and_show_intents`
- L625-628 `_respawn_wave_and_show`
- L633-634 `_build_ally_context`
- L637-638 `_build_enemy_context`
- L642-644 `_resolve_skill`
- L649-651 `_run_hook`
- L656-666 `_roll_enemy_intents`
- L669-721 `_resolve_enemy_turns`
- L723-742 `_execute_enemy_ultimate`
- L746-765 `_try_advance_wave`
- L774-801 `_finish_battle`
- L804-808 `_clear_all_moxie`
- L811-812 `_has_remaining_waves`
- L815-816 `_is_final_wave_cleared`
- L825-843 `_end_of_turn_cleanup`
- L848-885 `_log_status_event`

Uses: Card, ColorUtils, DebugCommandRunner, DiceRoller, EnemyIntent, GameDatabase, GameState, GameUI, HookEvent, ModifierQuery, RunCheckpoint, RunRng, RunSaveSerializer, SkillContext, SkillContextFactory, SkillData, SkillEffect, TelemetryManager, TelemetrySchema, Unit, UnitData
Used by: GDTest/BattleEndTest.gd, GDTest/CardFlashPolicyTest.gd, GDTest/DebugMenuTest.gd, GDTest/EnemyTurnOverlapTest.gd, GDTest/RunSaveCheckpointTest.gd, GDTest/RunSaveResumePlaytestTest.gd, GDTest/TelemetryTest.gd, GDTest/TurnLoopTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/InventoryBinding.gd, Scenes/BattleScene/PileViewerBinding.gd, Scenes/BattleScene/RunSaveBinding.gd, Scenes/HUD/BattleOverlayController.gd, Tools/BattleSimulator.gd
Loads: —

