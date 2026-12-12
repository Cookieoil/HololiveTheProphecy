<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Managers/GameManager.gd` — `class_name GameManager` extends `Node`

`897` lines · [back to the map](../../CODEBASE_MAP.md)

> Orchestrates the full game loop. Holds GameState + GameUI references. All player interaction flows through async callables injected into SkillContext.

Sections: Enums · Constants · Lifecycle Methods · Setup · Main Game Loop · Player Action Phase · Debug Commands · Context Builders · (+6 more)
- L25-29 `enum StepOutcome` = CONTINUE_ROUND

Constants:
- L39 `ENEMY_SKILL_OVERLAP_LEAD: float = 0.6` — Fraction of an enemy's skill animation that plays before the next enemy may start its own. Below 1.0 the previous enemy's wind-down overlaps the next one's wind…
- L584 `DEBUG_BUILD_ENGINE: int = -1` — The tester tools themselves live in Managers/DebugCommandRunner.gd, which also owns the constants naming their scopes and their result previews (`DebugCommandRu…
- L585 `DEBUG_BUILD_FORCED_OFF: int = 0`
- L586 `DEBUG_BUILD_FORCED_ON: int = 1`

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
- L592 `debug_build_override: int = DEBUG_BUILD_ENGINE` — Test seam for `debug_tools_enabled()`. `DEBUG_BUILD_ENGINE` is the default and the only value game code ever leaves behind; GDTest/DebugMenuTest.gd sets it to `…

Public API:
- L58-82 `setup_game(ally_data: Array[UnitData], wave_defs: Array, p_ui: GameUI, config: Dictionary = {}) -> void` — Kickoff: seeds the run, applies config, wires allies/enemies and the wave roster, sets up the UI and deck, then runs the loop. `ally_data` supplies the allies (…
- L103-120 `resume_game(snapshot: Dictionary, db: GameDatabase, p_ui: GameUI, config: Dictionary = {}) -> bool` — Restores a run from a checkpoint and rejoins the turn loop where it stopped: the board, both piles, the merge table, the bag, the rolled intents and the exact p…
- L129-132 `checkpoint_now() -> void` — Writes a checkpoint now, for a change the player made outside a turn action: the shared bag changes every ally's numbers, and the inventory window writes it thr…
- L601-604 `static debug_tools_enabled() -> bool` — Build-type gate for every tester tool (the Debug menu, the F1 hotkey and the "debug" action). Editor runs and debug exports report `true`; a **release** export…

Private:
- L48-50 `_ready`
- L84-93 `_spawn_wave`
- L140-171 `_run_game_loop`
- L176-179 `_show_intro_once`
- L182-205 `_begin_turn`
- L208-214 `_turn_header`
- L220-226 `_reset_turn_state`
- L233-242 `_settle_player_phase`
- L247-250 `_reset_enemy_shields`
- L257-266 `_settle_enemy_turn`
- L272-283 `_tick_round`
- L289-290 `_close_turn_record`
- L293-295 `_checkpoint`
- L298-300 `_clear_checkpoint`
- L306-309 `_exit_tree`
- L310-311 `_show_instructions`
- L330-409 `_player_action_phase`
- L420-429 `_resolve_enemy_clear_after_action`
- L432-504 `_handle_play`
- L506-534 `_handle_ally_ultimate`
- L536-540 `_refresh_enemy_intents`
- L541-561 `_handle_merge`
- L564-572 `_handle_convert`
- L612-616 `_handle_debug_command`
- L621-623 `_reroll_and_show_intents`
- L626-629 `_respawn_wave_and_show`
- L634-635 `_build_ally_context`
- L638-639 `_build_enemy_context`
- L643-645 `_resolve_skill`
- L650-652 `_run_hook`
- L657-667 `_roll_enemy_intents`
- L670-730 `_resolve_enemy_turns`
- L732-751 `_execute_enemy_ultimate`
- L755-774 `_try_advance_wave`
- L783-810 `_finish_battle`
- L813-817 `_clear_all_moxie`
- L820-821 `_has_remaining_waves`
- L824-825 `_is_final_wave_cleared`
- L834-852 `_end_of_turn_cleanup`
- L857-894 `_log_status_event`

Uses: Card, ColorUtils, DebugCommandRunner, DiceRoller, EnemyIntent, GameDatabase, GameState, GameUI, HookEvent, ModifierQuery, RunCheckpoint, RunRng, RunSaveSerializer, SkillContext, SkillContextFactory, SkillData, SkillEffect, TelemetryManager, TelemetrySchema, Unit, UnitData
Used by: GDTest/BattleEndTest.gd, GDTest/CardFlashPolicyTest.gd, GDTest/DebugMenuTest.gd, GDTest/EnemyTurnOverlapTest.gd, GDTest/RunSaveCheckpointTest.gd, GDTest/RunSaveResumePlaytestTest.gd, GDTest/SpinePortraitFallbackTest.gd, GDTest/TelemetryTest.gd, GDTest/TurnLoopTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/InventoryBinding.gd, Scenes/BattleScene/PauseMenuBinding.gd, Scenes/BattleScene/PileViewerBinding.gd, Scenes/BattleScene/RunSaveBinding.gd, Scenes/HUD/BattleOverlayController.gd, Tools/BattleSimulator.gd
Loads: —

