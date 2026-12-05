<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Managers/GameManager.gd` — `class_name GameManager` extends `Node`

`881` lines · [back to the map](../../CODEBASE_MAP.md)

> Orchestrates the full game loop. Holds GameState + GameUI references. All player interaction flows through async callables injected into SkillContext.

Sections: Enums · Constants · Lifecycle Methods · Setup · Main Game Loop · Player Action Phase · Debug Commands · Context Builders · (+6 more)
- L24-28 `enum StepOutcome` = CONTINUE_ROUND

Constants:
- L38 `ENEMY_SKILL_OVERLAP_LEAD: float = 0.6` — Fraction of an enemy's skill animation that plays before the next enemy may start its own. Below 1.0 the previous enemy's wind-down overlaps the next one's wind…
- L576 `DEBUG_BUILD_ENGINE: int = -1` — The tester tools themselves live in Managers/DebugCommandRunner.gd, which also owns the constants naming their scopes and their result previews (`DebugCommandRu…
- L577 `DEBUG_BUILD_FORCED_OFF: int = 0`
- L578 `DEBUG_BUILD_FORCED_ON: int = 1`

State:
- L6 `state: GameState`
- L7 `ui: GameUI`
- L8 `current_intents: Array[EnemyIntent] = []`
- L9 `game_running: bool = false`
- L10 `instructions_shown: bool = false`
- L14 `telemetry: TelemetryManager = TelemetryManager.new()` — Passive gameplay recorder (see Managers/TelemetryManager.gd). It is a no-op until the player has agreed to telemetry, so every hook below is safe to call uncond…
- L15 `_debug: DebugCommandRunner = DebugCommandRunner.new()`
- L19 `checkpoints: RunCheckpoint = null` — The run-checkpoint seam (Core/Save/RunCheckpoint.gd): where a run in progress is written so the next launch can offer to continue it. Null in a headless test an…
- L584 `debug_build_override: int = DEBUG_BUILD_ENGINE` — Test seam for `debug_tools_enabled()`. `DEBUG_BUILD_ENGINE` is the default and the only value game code ever leaves behind; GDTest/DebugMenuTest.gd sets it to `…

Public API:
- L67-91 `setup_game(ally_data: Array[UnitData], wave_defs: Array, p_ui: GameUI, config: Dictionary = {}) -> void` — The game state initializer (kickoff): 1. It takes the starting data to configures the game state. 2. Initialize both allies and enemies to assign them unit data…
- L118-135 `resume_game(snapshot: Dictionary, db: GameDatabase, p_ui: GameUI, config: Dictionary = {}) -> bool` — Restores a run from a checkpoint and rejoins the turn loop where it stopped. The board, both piles, the merge table, the shared bag, the rolled intents and the…
- L593-596 `static debug_tools_enabled() -> bool` — Build-type gate for every tester tool (the Debug menu, the F1 hotkey and the "debug" action). Editor runs and debug exports report `true`; a **release** export…

Private:
- L47-49 `_ready`
- L93-102 `_spawn_wave`
- L143-174 `_run_game_loop`
- L179-182 `_show_intro_once`
- L185-208 `_begin_turn`
- L211-217 `_turn_header`
- L223-229 `_reset_turn_state`
- L236-245 `_settle_player_phase`
- L250-253 `_reset_enemy_shields`
- L260-269 `_settle_enemy_turn`
- L275-286 `_tick_round`
- L292-293 `_close_turn_record`
- L296-298 `_checkpoint`
- L301-303 `_clear_checkpoint`
- L309-312 `_exit_tree`
- L313-314 `_show_instructions`
- L333-405 `_player_action_phase`
- L416-425 `_resolve_enemy_clear_after_action`
- L428-496 `_handle_play`
- L498-526 `_handle_ally_ultimate`
- L528-532 `_refresh_enemy_intents`
- L533-553 `_handle_merge`
- L556-564 `_handle_convert`
- L604-608 `_handle_debug_command`
- L613-615 `_reroll_and_show_intents`
- L618-621 `_respawn_wave_and_show`
- L626-627 `_build_ally_context`
- L630-631 `_build_enemy_context`
- L635-637 `_resolve_skill`
- L642-644 `_run_hook`
- L649-659 `_roll_enemy_intents`
- L662-714 `_resolve_enemy_turns`
- L716-735 `_execute_enemy_ultimate`
- L739-758 `_try_advance_wave`
- L767-794 `_finish_battle`
- L797-801 `_clear_all_moxie`
- L804-805 `_has_remaining_waves`
- L808-809 `_is_final_wave_cleared`
- L818-836 `_end_of_turn_cleanup`
- L841-878 `_log_status_event`

Uses: Card, ColorUtils, DebugCommandRunner, DiceRoller, EnemyIntent, GameDatabase, GameState, GameUI, HookEvent, ModifierQuery, RunCheckpoint, RunRng, RunSaveSerializer, SkillContext, SkillContextFactory, SkillData, SkillEffect, TelemetryManager, TelemetrySchema, Unit, UnitData
Used by: GDTest/BattleEndTest.gd, GDTest/CardFlashPolicyTest.gd, GDTest/DebugMenuTest.gd, GDTest/EnemyTurnOverlapTest.gd, GDTest/RunSaveResumePlaytestTest.gd, GDTest/TelemetryTest.gd, GDTest/TurnLoopTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/InventoryBinding.gd, Scenes/BattleScene/PileViewerBinding.gd, Scenes/BattleScene/RunSaveBinding.gd, Scenes/HUD/BattleOverlayController.gd, Tools/BattleSimulator.gd
Loads: —

