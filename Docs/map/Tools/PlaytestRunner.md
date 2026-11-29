<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/PlaytestRunner.gd` extends `Node`

`676` lines · [back to the map](../../CODEBASE_MAP.md)

> Opens the real battle scene and plays it with real mouse and keyboard input, then reports every step. Usage: godot --audio-driver Dummy --position -4000,-4000 -…

Sections: Constants · Private Variables · Lifecycle Methods · Private Methods

Constants:
- L31 `SCENE_PATH: String`
- L32 `OUTPUT_DIR: String = "res://reports/ui-playtest"`
- L33 `MANIFEST_NAME: String = "manifest.json"`
- L36 `CONSENT_FILE_NAME: String = "_playtest_consent.json"` — Throwaway consent/audio files: playing the game must never overwrite a real `user://` answer or mix.
- L37 `AUDIO_FILE_NAME: String = "_playtest_audio.json"`
- L40 `SEED: int = 424242` — A fixed seed, so the dealt hand, the rolls and the enemy intents agree between runs - a step that fails then fails for the same reason twice.
- L41 `SETTLE_FRAMES: int = 24`
- L42 `MAX_WAIT_FRAMES: int = 600`
- L45 `SLIDER_RATIO: float = 0.35` — Where on the Music slider the pointer is dragged to: far enough to move the value, not so far that it pins at either end.
- L48 `CARD_LIFT: Vector2 = Vector2(640.0, 300.0)` — The point a card is dragged to and released on: board space, where nothing accepts a drop, which is exactly the cancel path.
- L49 `ARG_OUTPUT_DIR: String = "--output-dir"`
- L50 `ARG_SCENARIO: String = "--scenario"`
- L51 `ARG_DUMP: String = "--dump-ui"`

State:
- L55 `_output_abs: String = ""`
- L56 `_failures: PackedStringArray = PackedStringArray()`
- L57 `_steps: Array[Dictionary] = []`
- L58 `_scene: BattleScene`
- L59 `_driver: UiInteractionDriver`
- L60 `_shots: PackedStringArray = PackedStringArray()`

Private:
- L64-80 `_ready`
- L84-97 `_open_scene`
- L100-102 `_frames`
- L105-111 `_wait_for_consent`
- L114-120 `_wait_for_player_action`
- L123-134 `_run_smoke`
- L137-142 `_record`
- L145-147 `_fail`
- L150-154 `_check`
- L157-164 `_step_consent_gate`
- L167-174 `_step_hover_stat`
- L177-202 `_step_settings_window`
- L205-214 `_step_hotkey`
- L217-229 `_step_cancelled_card_drag`
- L232-248 `_step_card_merge`
- L251-255 `_card_ui`
- L258-266 `_card_ui_for`
- L269-277 `_mergeable_pair`
- L280-291 `_run_dump`
- L294-297 `_dump_rows`
- L300-305 `_blocked_count`
- L308-323 `_run_scenario`
- L326-330 `_answer_consent`
- L333-361 `_run_step`
- L364-373 `_do_target`
- L376-387 `_do_assert`
- L390-403 `_do_drag`
- L406-414 `_do_drag_by`
- L417-426 `_do_scrub`
- L429-441 `_do_tab`
- L444-452 `_do_key`
- L455-459 `_keycode`
- L462-463 `_record_report`
- L466-471 `_resolve`
- L477-492 `_resolve_widget`
- L495-500 `_popup_of`
- L503-514 `_field_of`
- L517-527 `_orb_for_text`
- L530-535 `_orb_for`
- L538-543 `_settings_widget`
- L546-552 `_tabs_of`
- L555-559 `_point_of`
- L564-570 `_grab_point`
- L573-578 `_vector_of`
- L581-584 `_reachable`
- L587-590 `_container_child`
- L596-600 `_path_of`
- L603-614 `_shot`
- L617-618 `_scenario_path`
- L623-626 `_script_path`
- L629-634 `_arg_value`
- L637-650 `_write_manifest`
- L653-658 `_failed_step_count`
- L661-671 `_finish`

Uses: AudioSettings, BattleScene, Card, CardUI, GameState, MoxieOrbUI, PlaytestActions, UiInteractionDriver, Unit
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://reports/ui-playtest, res://

