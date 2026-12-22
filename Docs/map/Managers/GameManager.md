<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Managers/GameManager.gd` — `class_name GameManager` extends `Node`

`734` lines · [back to the map](../../CODEBASE_MAP.md)

> Orchestrates the full game loop. Holds GameState + GameUI references. All player interaction flows through async callables injected into SkillContext.

Sections: Enums · Constants · Lifecycle Methods · Setup · Main Game Loop · Player Action Phase · Debug Commands · Context Builders · (+6 more)
- L24-28 `enum StepOutcome` = CONTINUE_ROUND

Constants:
- L38 `ENEMY_SKILL_OVERLAP_LEAD: float = 0.6` — Fraction of an enemy's skill animation that plays before the next enemy may start its own. Below 1.0 the previous enemy's wind-down overlaps the next one's wind…
- L471 `DEBUG_BUILD_ENGINE: int = -1` — The tester tools themselves live in Managers/DebugCommandRunner.gd, which also owns the constants naming their scopes and their result previews (`DebugCommandRu…
- L472 `DEBUG_BUILD_FORCED_OFF: int = 0`
- L473 `DEBUG_BUILD_FORCED_ON: int = 1`

State:
- L6 `state: GameState`
- L7 `ui: GameUI`
- L8 `current_intents: Array[EnemyIntent] = []`
- L9 `game_running: bool = false`
- L13 `telemetry: TelemetryManager = TelemetryManager.new()` — Passive gameplay recorder (see Managers/TelemetryManager.gd). It is a no-op until the player has agreed to telemetry, so every hook below is safe to call uncond…
- L14 `_debug: DebugCommandRunner = DebugCommandRunner.new()`
- L18 `checkpoints: RunCheckpoint = null` — The run-checkpoint seam (Core/Save/RunCheckpoint.gd): where a run in progress is written so the next launch can offer to continue it. Null in a headless test an…
- L19 `_deciding: bool = false`
- L479 `debug_build_override: int = DEBUG_BUILD_ENGINE` — Test seam for `debug_tools_enabled()`. `DEBUG_BUILD_ENGINE` is the default and the only value game code ever leaves behind; GDTest/DebugMenuTest.gd sets it to `…

Public API:
- L53-72 `setup_game(ally_data: Array[UnitData], wave_defs: Array, p_ui: GameUI, config: Dictionary = {}) -> void` — Kickoff: seeds the run, applies config, wires allies/enemies and the wave roster, sets up the UI and deck, then runs the loop. `ally_data` supplies the allies (…
- L93-109 `resume_game(snapshot: Dictionary, db: GameDatabase, p_ui: GameUI, config: Dictionary = {}) -> bool` — Restores a run from a checkpoint and rejoins the turn loop where it stopped: the board, both piles, the merge table, the bag, the rolled intents and the exact p…
- L118-121 `checkpoint_now() -> void` — Writes a checkpoint now, for a change the player made outside a turn action: the shared bag changes every ally's numbers, and the inventory window writes it thr…
- L488-491 `static debug_tools_enabled() -> bool` — Build-type gate for every tester tool (the Debug menu, the F1 hotkey and the "debug" action). Editor runs and debug exports report `true`; a **release** export…

Private:
- L43-45 `_ready`
- L74-83 `_spawn_wave`
- L127-156 `_run_game_loop`
- L159-174 `_begin_turn`
- L177-183 `_reset_turn_state`
- L186-195 `_settle_player_phase`
- L198-201 `_reset_enemy_shields`
- L204-213 `_settle_enemy_turn`
- L216-227 `_tick_round`
- L230-231 `_close_turn_record`
- L234-236 `_checkpoint`
- L239-241 `_clear_checkpoint`
- L244-246 `_exit_tree`
- L252-319 `_player_action_phase`
- L322-331 `_resolve_enemy_clear_after_action`
- L334-396 `_handle_play`
- L398-423 `_handle_ally_ultimate`
- L425-429 `_refresh_enemy_intents`
- L430-448 `_handle_merge`
- L451-459 `_handle_convert`
- L494-498 `_handle_debug_command`
- L501-503 `_reroll_and_show_intents`
- L506-509 `_respawn_wave_and_show`
- L514-515 `_build_ally_context`
- L518-519 `_build_enemy_context`
- L523-525 `_resolve_skill`
- L530-534 `_run_hook`
- L539-547 `_roll_enemy_intents`
- L550-598 `_resolve_enemy_turns`
- L600-617 `_execute_enemy_ultimate`
- L621-638 `_try_advance_wave`
- L642-656 `_finish_battle`
- L659-663 `_clear_all_moxie`
- L666-667 `_has_remaining_waves`
- L670-671 `_is_final_wave_cleared`
- L676-694 `_end_of_turn_cleanup`
- L697-731 `_log_status_event`

Uses: Card, ColorUtils, DebugCommandRunner, DiceRoller, EnemyIntent, GameDatabase, GameState, GameUI, HookEvent, ModifierQuery, RunCheckpoint, RunRng, RunSaveSerializer, SkillContext, SkillContextFactory, SkillData, SkillEffect, TelemetryManager, TelemetrySchema, Unit, UnitData
Used by: GDTest/BattleEndTest.gd, GDTest/CardFlashPolicyTest.gd, GDTest/DebugMenuTest.gd, GDTest/EnemyTurnOverlapTest.gd, GDTest/RunSaveCheckpointTest.gd, GDTest/RunSaveResumePlaytestTest.gd, GDTest/SpinePortraitFallbackTest.gd, GDTest/TelemetryTest.gd, GDTest/TurnLoopTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/InventoryBinding.gd, Scenes/BattleScene/PauseMenuBinding.gd, Scenes/BattleScene/PileViewerBinding.gd, Scenes/BattleScene/RunSaveBinding.gd, Scenes/BattleScene/UnitInspectorBinding.gd, Scenes/HUD/BattleOverlayController.gd, Tools/BattleSimulator.gd
Loads: —

