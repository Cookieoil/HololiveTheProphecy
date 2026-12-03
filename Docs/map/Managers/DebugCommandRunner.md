<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Managers/DebugCommandRunner.gd` — `class_name DebugCommandRunner` extends `RefCounted`

`384` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L170-171 `log_line(ui: GameUI, message: String) -> void` — Writes one-line confirmation into the message log, so a tester can see what a tool did. (Named `log_line` because `log()` is Godot's built-in logarithm.)

Private:
- L75-106 `_apply_hand_command`
- L109-143 `_apply_unit_command`
- L146-164 `_apply_loop_command`
- L176-192 `_to_int`
- L195-199 `_to_dict`
- L206-221 `_targets`
- L226-231 `_step_dice`
- L234-238 `_hp_summary`
- L241-250 `_spawn_random`
- L253-262 `_spawn_custom`
- L265-271 `_draw`
- L274-283 `_buff_hand`
- L286-295 `_discard_random`
- L298-305 `_clear_hand`
- L308-314 `_set_moxie`
- L317-322 `_heal`
- L325-334 `_damage`
- L337-342 `_shield`
- L345-350 `_clear_shield`
- L353-365 `_kill`
- L368-376 `_apply_status`
- L379-382 `_clear_statuses`

Uses: Card, ColorUtils, GameState, GameUI, RunRng, Unit
Used by: GDTest/DebugCommandRunnerTest.gd, GDTest/DebugMenuTest.gd, Managers/GameManager.gd
Loads: —

