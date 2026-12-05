<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Managers/GameManager.gd` — `class_name GameManager` extends `Node`

`826` lines · [back to the map](../../CODEBASE_MAP.md)

> Orchestrates the full game loop. Holds GameState + GameUI references. All player interaction flows through async callables injected into SkillContext.

Sections: Enums · Constants · Lifecycle Methods · Setup · Main Game Loop · Player Action Phase · Debug Commands · Context Builders · (+6 more)
- L20-24 `enum StepOutcome` = CONTINUE_ROUND

Constants:
- L34 `ENEMY_SKILL_OVERLAP_LEAD: float = 0.6` — Fraction of an enemy's skill animation that plays before the next enemy may start its own. Below 1.0 the previous enemy's wind-down overlaps the next one's wind…
- L522 `DEBUG_BUILD_ENGINE: int = -1` — The tester tools themselves live in Managers/DebugCommandRunner.gd, which also owns the constants naming their scopes and their result previews (`DebugCommandRu…
- L523 `DEBUG_BUILD_FORCED_OFF: int = 0`
- L524 `DEBUG_BUILD_FORCED_ON: int = 1`

State:
- L6 `state: GameState`
- L7 `ui: GameUI`
- L8 `current_intents: Array[EnemyIntent] = []`
- L9 `game_running: bool = false`
- L10 `instructions_shown: bool = false`
- L14 `telemetry: TelemetryManager = TelemetryManager.new()` — Passive gameplay recorder (see Managers/TelemetryManager.gd). It is a no-op until the player has agreed to telemetry, so every hook below is safe to call uncond…
- L15 `_debug: DebugCommandRunner = DebugCommandRunner.new()`
- L530 `debug_build_override: int = DEBUG_BUILD_ENGINE` — Test seam for `debug_tools_enabled()`. `DEBUG_BUILD_ENGINE` is the default and the only value game code ever leaves behind; GDTest/DebugMenuTest.gd sets it to `…

Public API:
- L63-87 `setup_game(ally_data: Array[UnitData], wave_defs: Array, p_ui: GameUI, config: Dictionary = {}) -> void` — The game state initializer (kickoff): 1. It takes the starting data to configures the game state. 2. Initialize both allies and enemies to assign them unit data…
- L539-542 `static debug_tools_enabled() -> bool` — Build-type gate for every tester tool (the Debug menu, the F1 hotkey and the "debug" action). Editor runs and debug exports report `true`; a **release** export…

Private:
- L43-45 `_ready`
- L89-98 `_spawn_wave`
- L106-132 `_run_game_loop`
- L137-140 `_show_intro_once`
- L143-166 `_begin_turn`
- L169-175 `_turn_header`
- L181-187 `_reset_turn_state`
- L194-203 `_settle_player_phase`
- L208-211 `_reset_enemy_shields`
- L218-227 `_settle_enemy_turn`
- L233-244 `_tick_round`
- L250-251 `_close_turn_record`
- L257-260 `_exit_tree`
- L261-262 `_show_instructions`
- L281-351 `_player_action_phase`
- L362-371 `_resolve_enemy_clear_after_action`
- L374-442 `_handle_play`
- L444-472 `_handle_ally_ultimate`
- L474-478 `_refresh_enemy_intents`
- L479-499 `_handle_merge`
- L502-510 `_handle_convert`
- L550-554 `_handle_debug_command`
- L559-561 `_reroll_and_show_intents`
- L564-567 `_respawn_wave_and_show`
- L572-573 `_build_ally_context`
- L576-577 `_build_enemy_context`
- L581-583 `_resolve_skill`
- L588-590 `_run_hook`
- L595-605 `_roll_enemy_intents`
- L608-660 `_resolve_enemy_turns`
- L662-681 `_execute_enemy_ultimate`
- L685-704 `_try_advance_wave`
- L713-739 `_finish_battle`
- L742-746 `_clear_all_moxie`
- L749-750 `_has_remaining_waves`
- L753-754 `_is_final_wave_cleared`
- L763-781 `_end_of_turn_cleanup`
- L786-823 `_log_status_event`

Uses: Card, ColorUtils, DebugCommandRunner, DiceRoller, EnemyIntent, GameState, GameUI, HookEvent, ModifierQuery, RunRng, SkillContext, SkillContextFactory, SkillData, SkillEffect, TelemetryManager, TelemetrySchema, Unit, UnitData
Used by: GDTest/BattleEndTest.gd, GDTest/CardFlashPolicyTest.gd, GDTest/DebugMenuTest.gd, GDTest/EnemyTurnOverlapTest.gd, GDTest/TelemetryTest.gd, GDTest/TurnLoopTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/InventoryBinding.gd, Scenes/BattleScene/PileViewerBinding.gd, Scenes/HUD/BattleOverlayController.gd, Tools/BattleSimulator.gd
Loads: —

