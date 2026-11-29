<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/PlaytestRunner.gd` extends `Node`

`662` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L333-359 `_run_step`
- L362-371 `_do_target`
- L374-385 `_do_assert`
- L388-401 `_do_drag`
- L404-412 `_do_drag_by`
- L415-427 `_do_tab`
- L430-438 `_do_key`
- L441-445 `_keycode`
- L448-449 `_record_report`
- L452-457 `_resolve`
- L463-478 `_resolve_widget`
- L481-486 `_popup_of`
- L489-500 `_field_of`
- L503-513 `_orb_for_text`
- L516-521 `_orb_for`
- L524-529 `_settings_widget`
- L532-538 `_tabs_of`
- L541-545 `_point_of`
- L550-556 `_grab_point`
- L559-564 `_vector_of`
- L567-570 `_reachable`
- L573-576 `_container_child`
- L582-586 `_path_of`
- L589-600 `_shot`
- L603-604 `_scenario_path`
- L609-612 `_script_path`
- L615-620 `_arg_value`
- L623-636 `_write_manifest`
- L639-644 `_failed_step_count`
- L647-657 `_finish`

Uses: AudioSettings, BattleScene, Card, CardUI, GameState, MoxieOrbUI, PlaytestActions, UiInteractionDriver, Unit
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://reports/ui-playtest, res://

