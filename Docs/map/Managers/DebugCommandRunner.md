<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Managers/DebugCommandRunner.gd` — `class_name DebugCommandRunner` extends `RefCounted`

`370` lines · [back to the map](../../CODEBASE_MAP.md)

> Tester-only mutations behind the in-game Debug menu (Scenes/HUD/DebugMenuPopup.gd). Extracted from Managers/GameManager.gd, which had grown a 360-line tester to…

Sections: Signals · Constants · Public Variables · Public Methods · Private Methods · Private Methods

Signals:
- L25 `intents_reroll_requested` — The command needs the enemy intents re-rolled (and the new ones shown).
- L27 `wave_respawn_requested` — The command needs the current wave re-spawned (and the board redrawn).

Constants:
- L33 `HAND_CAP_LIMIT: int = 20` — Highest hand cap the Debug menu's stepper allows, so a stray click cannot set a four-digit cap.
- L36 `SCOPE_ALLIES: int = 0` — Scope values of the Debug menu's target selector. Mirrors DebugMenuPopup.Scope without this runner having to reference a UI class.
- L37 `SCOPE_ENEMIES: int = 1`
- L38 `SCOPE_ALL: int = 2`
- L42 `RESULT_NONE: int = 0` — Result-screen preview requested by the Debug menu: 0 = none, 1 = Victory, 2 = Defeat. The panel only asks; the player-action loop applies it, so a preview leave…
- L43 `RESULT_VICTORY: int = 1`
- L44 `RESULT_DEFEAT: int = 2`

State:
- L50 `result_request: int = RESULT_NONE` — Result-screen preview this run asked for, read and cleared by the player-action loop (see GameManager._player_action_phase). `RESULT_NONE` when there is none.

Public API:
- L61-70 `apply(action: Dictionary, state: GameState, ui: GameUI) -> void` — Applies one tester tool. The caller has already decided the build is allowed to run tools (GameManager owns that gate), so this only mutates and reports. The ta…
- L169-170 `log_line(ui: GameUI, message: String) -> void` — Writes one-line confirmation into the message log, so a tester can see what a tool did. (Named `log_line` because `log()` is Godot's built-in logarithm.)

Private:
- L75-106 `_apply_hand_command`
- L109-141 `_apply_unit_command`
- L144-164 `_apply_loop_command`
- L175-182 `_grant_item`
- L185-186 `_to_int`
- L189-193 `_to_dict`
- L196-211 `_targets`
- L214-219 `_step_dice`
- L222-226 `_hp_summary`
- L229-238 `_spawn_random`
- L241-249 `_spawn_custom`
- L252-258 `_draw`
- L261-269 `_buff_hand`
- L272-281 `_discard_random`
- L284-291 `_clear_hand`
- L294-300 `_set_moxie`
- L303-308 `_heal`
- L311-320 `_damage`
- L323-328 `_shield`
- L331-336 `_clear_shield`
- L339-351 `_kill`
- L354-362 `_apply_status`
- L365-368 `_clear_statuses`

Uses: Card, ColorUtils, GameState, GameUI, JsonCoerce, PlacedItem, RunRng, Unit
Used by: GDTest/DebugCommandRunnerTest.gd, GDTest/DebugMenuTest.gd, Managers/GameManager.gd
Loads: —

