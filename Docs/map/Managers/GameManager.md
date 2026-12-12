<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Managers/GameManager.gd` — `class_name GameManager` extends `Node`

`879` lines · [back to the map](../../CODEBASE_MAP.md)

> Orchestrates the full game loop. Holds GameState + GameUI references. All player interaction flows through async callables injected into SkillContext.

Sections: Enums · Constants · Lifecycle Methods · Setup · Main Game Loop · Player Action Phase · Debug Commands · Context Builders · (+6 more)
- L25-29 `enum StepOutcome` = CONTINUE_ROUND

Constants:
- L39 `ENEMY_SKILL_OVERLAP_LEAD: float = 0.6` — Fraction of an enemy's skill animation that plays before the next enemy may start its own. Below 1.0 the previous enemy's wind-down overlaps the next one's wind…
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
- L20 `_deciding: bool = false`
- L584 `debug_build_override: int = DEBUG_BUILD_ENGINE` — Test seam for `debug_tools_enabled()`. `DEBUG_BUILD_ENGINE` is the default and the only value game code ever leaves behind; GDTest/DebugMenuTest.gd sets it to `…

Public API:
- L58-82 `setup_game(ally_data: Array[UnitData], wave_defs: Array, p_ui: GameUI, config: Dictionary = {}) -> void` — Kickoff: seeds the run, applies config, wires allies/enemies and the wave roster, sets up the UI and deck, then runs the loop. `ally_data` supplies the allies (…
- L103-120 `resume_game(snapshot: Dictionary, db: GameDatabase, p_ui: GameUI, config: Dictionary = {}) -> bool` — Restores a run from a checkpoint and rejoins the turn loop where it stopped: the board, both piles, the merge table, the bag, the rolled intents and the exact p…
- L129-132 `checkpoint_now() -> void` — Writes a checkpoint now, for a change the player made outside a turn action: the shared bag changes every ally's numbers, and the inventory window writes it thr…
- L593-596 `static debug_tools_enabled() -> bool` — Build-type gate for every tester tool (the Debug menu, the F1 hotkey and the "debug" action). Editor runs and debug exports report `true`; a **release** export…

Private:
- L48-50 `_ready`
- L84-93 `_spawn_wave`
- L140-171 `_run_game_loop`
- L176-179 `_show_intro_once`
- L182-201 `_begin_turn`
- L204-210 `_turn_header`
- L216-222 `_reset_turn_state`
- L229-238 `_settle_player_phase`
- L243-246 `_reset_enemy_shields`
- L253-262 `_settle_enemy_turn`
- L268-279 `_tick_round`
- L285-286 `_close_turn_record`
- L289-291 `_checkpoint`
- L294-296 `_clear_checkpoint`
- L302-305 `_exit_tree`
- L306-307 `_show_instructions`
- L326-405 `_player_action_phase`
- L412-421 `_resolve_enemy_clear_after_action`
- L424-496 `_handle_play`
- L498-526 `_handle_ally_ultimate`
- L528-532 `_refresh_enemy_intents`
- L533-553 `_handle_merge`
- L556-564 `_handle_convert`
- L602-606 `_handle_debug_command`
- L611-613 `_reroll_and_show_intents`
- L616-619 `_respawn_wave_and_show`
- L624-625 `_build_ally_context`
- L628-629 `_build_enemy_context`
- L633-635 `_resolve_skill`
- L640-642 `_run_hook`
- L647-657 `_roll_enemy_intents`
- L660-717 `_resolve_enemy_turns`
- L719-738 `_execute_enemy_ultimate`
- L742-759 `_try_advance_wave`
- L766-793 `_finish_battle`
- L796-800 `_clear_all_moxie`
- L803-804 `_has_remaining_waves`
- L807-808 `_is_final_wave_cleared`
- L816-834 `_end_of_turn_cleanup`
- L839-876 `_log_status_event`

Uses: Card, ColorUtils, DebugCommandRunner, DiceRoller, EnemyIntent, GameDatabase, GameState, GameUI, HookEvent, ModifierQuery, RunCheckpoint, RunRng, RunSaveSerializer, SkillContext, SkillContextFactory, SkillData, SkillEffect, TelemetryManager, TelemetrySchema, Unit, UnitData
Used by: GDTest/BattleEndTest.gd, GDTest/CardFlashPolicyTest.gd, GDTest/DebugMenuTest.gd, GDTest/EnemyTurnOverlapTest.gd, GDTest/RunSaveCheckpointTest.gd, GDTest/RunSaveResumePlaytestTest.gd, GDTest/SpinePortraitFallbackTest.gd, GDTest/TelemetryTest.gd, GDTest/TurnLoopTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/InventoryBinding.gd, Scenes/BattleScene/PauseMenuBinding.gd, Scenes/BattleScene/PileViewerBinding.gd, Scenes/BattleScene/RunSaveBinding.gd, Scenes/HUD/BattleOverlayController.gd, Tools/BattleSimulator.gd
Loads: —

