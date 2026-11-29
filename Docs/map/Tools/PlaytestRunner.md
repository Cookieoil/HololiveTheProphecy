<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/PlaytestRunner.gd` extends `Node`

`523` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L333-355 `_run_step`
- L358-367 `_do_target`
- L370-381 `_do_assert`
- L384-395 `_do_drag`
- L398-406 `_do_key`
- L409-413 `_keycode`
- L416-417 `_record_report`
- L420-431 `_resolve`
- L434-437 `_container_child`
- L443-447 `_path_of`
- L450-461 `_shot`
- L464-465 `_scenario_path`
- L470-473 `_script_path`
- L476-481 `_arg_value`
- L484-497 `_write_manifest`
- L500-505 `_failed_step_count`
- L508-518 `_finish`

Uses: AudioSettings, BattleScene, Card, CardUI, GameState, PlaytestActions, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://reports/ui-playtest, res://

