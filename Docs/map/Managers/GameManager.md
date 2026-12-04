<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Managers/GameManager.gd` — `class_name GameManager` extends `Node`

`808` lines · [back to the map](../../CODEBASE_MAP.md)

> Orchestrates the full game loop. Holds GameState + GameUI references. All player interaction flows through async callables injected into SkillContext.

Sections: Enums · Constants · Lifecycle Methods · Setup · Main Game Loop · Player Action Phase · Debug Commands · Context Builders · (+5 more)
- L20-24 `enum StepOutcome` = CONTINUE_ROUND

Constants:
- L34 `ENEMY_SKILL_OVERLAP_LEAD: float = 0.6` — Fraction of an enemy's skill animation that plays before the next enemy may start its own. Below 1.0 the previous enemy's wind-down overlaps the next one's wind…
- L515 `DEBUG_BUILD_ENGINE: int = -1` — The tester tools themselves live in Managers/DebugCommandRunner.gd, which also owns the constants naming their scopes and their result previews (`DebugCommandRu…
- L516 `DEBUG_BUILD_FORCED_OFF: int = 0`
- L517 `DEBUG_BUILD_FORCED_ON: int = 1`

State:
- L6 `state: GameState`
- L7 `ui: GameUI`
- L8 `current_intents: Array[EnemyIntent] = []`
- L9 `game_running: bool = false`
- L10 `instructions_shown: bool = false`
- L14 `telemetry: TelemetryManager = TelemetryManager.new()` — Passive gameplay recorder (see Managers/TelemetryManager.gd). It is a no-op until the player has agreed to telemetry, so every hook below is safe to call uncond…
- L15 `_debug: DebugCommandRunner = DebugCommandRunner.new()`
- L523 `debug_build_override: int = DEBUG_BUILD_ENGINE` — Test seam for `debug_tools_enabled()`. `DEBUG_BUILD_ENGINE` is the default and the only value game code ever leaves behind; GDTest/DebugMenuTest.gd sets it to `…

Public API:
- L63-87 `setup_game(ally_data: Array[UnitData], wave_defs: Array, p_ui: GameUI, config: Dictionary = {}) -> void` — The game state initializer (kickoff): 1. It takes the starting data to configures the game state. 2. Initialize both allies and enemies to assign them unit data…
- L532-535 `static debug_tools_enabled() -> bool` — Build-type gate for every tester tool (the Debug menu, the F1 hotkey and the "debug" action). Editor runs and debug exports report `true`; a **release** export…

Private:
- L43-45 `_ready`
- L89-97 `_spawn_wave`
- L105-131 `_run_game_loop`
- L136-139 `_show_intro_once`
- L142-164 `_begin_turn`
- L167-173 `_turn_header`
- L179-185 `_reset_turn_state`
- L192-200 `_settle_player_phase`
- L205-208 `_reset_enemy_shields`
- L215-224 `_settle_enemy_turn`
- L230-241 `_tick_round`
- L247-248 `_close_turn_record`
- L254-257 `_exit_tree`
- L258-259 `_show_instructions`
- L278-348 `_player_action_phase`
- L359-368 `_resolve_enemy_clear_after_action`
- L371-437 `_handle_play`
- L439-466 `_handle_ally_ultimate`
- L468-472 `_refresh_enemy_intents`
- L473-492 `_handle_merge`
- L495-503 `_handle_convert`
- L543-547 `_handle_debug_command`
- L552-554 `_reroll_and_show_intents`
- L557-560 `_respawn_wave_and_show`
- L565-566 `_build_ally_context`
- L569-570 `_build_enemy_context`
- L574-576 `_resolve_skill`
- L581-591 `_roll_enemy_intents`
- L594-646 `_resolve_enemy_turns`
- L648-666 `_execute_enemy_ultimate`
- L670-689 `_try_advance_wave`
- L698-724 `_finish_battle`
- L727-731 `_clear_all_moxie`
- L734-735 `_has_remaining_waves`
- L738-739 `_is_final_wave_cleared`
- L748-764 `_end_of_turn_cleanup`
- L769-805 `_log_status_event`

Uses: Card, ColorUtils, DebugCommandRunner, DiceRoller, EnemyIntent, GameState, GameUI, RunRng, SkillContext, SkillContextFactory, SkillData, SkillEffect, TelemetryManager, TelemetrySchema, Unit, UnitData
Used by: GDTest/BattleEndTest.gd, GDTest/CardFlashPolicyTest.gd, GDTest/DebugMenuTest.gd, GDTest/EnemyTurnOverlapTest.gd, GDTest/TelemetryTest.gd, GDTest/TurnLoopTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/PileViewerBinding.gd, Scenes/HUD/BattleOverlayController.gd, Tools/BattleSimulator.gd
Loads: —

