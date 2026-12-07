<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Managers/GameManager.gd` — `class_name GameManager` extends `Node`

`816` lines · [back to the map](../../CODEBASE_MAP.md)

> Orchestrates the full game loop. Holds GameState + GameUI references. All player interaction flows through async callables injected into SkillContext.

Sections: Enums · Constants · Lifecycle Methods · Setup · Main Game Loop · Player Action Phase · Debug Commands · Context Builders · (+6 more)
- L20-24 `enum StepOutcome` = CONTINUE_ROUND

Constants:
- L34 `ENEMY_SKILL_OVERLAP_LEAD: float = 0.6` — Fraction of an enemy's skill animation that plays before the next enemy may start its own. Below 1.0 the previous enemy's wind-down overlaps the next one's wind…
- L512 `DEBUG_BUILD_ENGINE: int = -1` — The tester tools themselves live in Managers/DebugCommandRunner.gd, which also owns the constants naming their scopes and their result previews (`DebugCommandRu…
- L513 `DEBUG_BUILD_FORCED_OFF: int = 0`
- L514 `DEBUG_BUILD_FORCED_ON: int = 1`

State:
- L6 `state: GameState`
- L7 `ui: GameUI`
- L8 `current_intents: Array[EnemyIntent] = []`
- L9 `game_running: bool = false`
- L10 `instructions_shown: bool = false`
- L14 `telemetry: TelemetryManager = TelemetryManager.new()` — Passive gameplay recorder (see Managers/TelemetryManager.gd). It is a no-op until the player has agreed to telemetry, so every hook below is safe to call uncond…
- L15 `_debug: DebugCommandRunner = DebugCommandRunner.new()`
- L520 `debug_build_override: int = DEBUG_BUILD_ENGINE` — Test seam for `debug_tools_enabled()`. `DEBUG_BUILD_ENGINE` is the default and the only value game code ever leaves behind; GDTest/DebugMenuTest.gd sets it to `…

Public API:
- L53-77 `setup_game(ally_data: Array[UnitData], wave_defs: Array, p_ui: GameUI, config: Dictionary = {}) -> void` — Kickoff: seeds the run, applies config, wires allies/enemies and the wave roster, sets up the UI and deck, then runs the loop. `ally_data` supplies the allies (…
- L529-532 `static debug_tools_enabled() -> bool` — Build-type gate for every tester tool (the Debug menu, the F1 hotkey and the "debug" action). Editor runs and debug exports report `true`; a **release** export…

Private:
- L43-45 `_ready`
- L79-88 `_spawn_wave`
- L96-122 `_run_game_loop`
- L127-130 `_show_intro_once`
- L133-156 `_begin_turn`
- L159-165 `_turn_header`
- L171-177 `_reset_turn_state`
- L184-193 `_settle_player_phase`
- L198-201 `_reset_enemy_shields`
- L208-217 `_settle_enemy_turn`
- L223-234 `_tick_round`
- L240-241 `_close_turn_record`
- L247-250 `_exit_tree`
- L251-252 `_show_instructions`
- L271-341 `_player_action_phase`
- L352-361 `_resolve_enemy_clear_after_action`
- L364-432 `_handle_play`
- L434-462 `_handle_ally_ultimate`
- L464-468 `_refresh_enemy_intents`
- L469-489 `_handle_merge`
- L492-500 `_handle_convert`
- L540-544 `_handle_debug_command`
- L549-551 `_reroll_and_show_intents`
- L554-557 `_respawn_wave_and_show`
- L562-563 `_build_ally_context`
- L566-567 `_build_enemy_context`
- L571-573 `_resolve_skill`
- L578-580 `_run_hook`
- L585-595 `_roll_enemy_intents`
- L598-650 `_resolve_enemy_turns`
- L652-671 `_execute_enemy_ultimate`
- L675-694 `_try_advance_wave`
- L703-729 `_finish_battle`
- L732-736 `_clear_all_moxie`
- L739-740 `_has_remaining_waves`
- L743-744 `_is_final_wave_cleared`
- L753-771 `_end_of_turn_cleanup`
- L776-813 `_log_status_event`

Uses: Card, ColorUtils, DebugCommandRunner, DiceRoller, EnemyIntent, GameState, GameUI, HookEvent, ModifierQuery, RunRng, SkillContext, SkillContextFactory, SkillData, SkillEffect, TelemetryManager, TelemetrySchema, Unit, UnitData
Used by: GDTest/BattleEndTest.gd, GDTest/CardFlashPolicyTest.gd, GDTest/DebugMenuTest.gd, GDTest/EnemyTurnOverlapTest.gd, GDTest/TelemetryTest.gd, GDTest/TurnLoopTest.gd, Scenes/BattleScene/BattleScene.gd, Scenes/BattleScene/InventoryBinding.gd, Scenes/BattleScene/PileViewerBinding.gd, Scenes/HUD/BattleOverlayController.gd, Tools/BattleSimulator.gd
Loads: —

