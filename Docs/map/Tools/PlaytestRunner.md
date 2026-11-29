<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/PlaytestRunner.gd` extends `Node`

`743` lines · [back to the map](../../CODEBASE_MAP.md)

> Opens the real battle scene and plays it with real mouse and keyboard input, then reports every step. Usage: godot --audio-driver Dummy --position -4000,-4000 -…

Sections: Constants · Private Variables · Lifecycle Methods · Private Methods

Constants:
- L31 `SCENE_PATH: String`
- L32 `OUTPUT_DIR: String = "res://reports/ui-playtest"`
- L33 `MANIFEST_NAME: String = "manifest.json"`
- L36 `CONSENT_FILE_NAME: String = "_playtest_consent.json"` — Throwaway consent/audio/bind files: playing the game must never overwrite a real `user://` answer, mix or set of keybinds.
- L37 `AUDIO_FILE_NAME: String = "_playtest_audio.json"`
- L38 `HOTKEY_FILE_NAME: String = "_playtest_hotkeys.json"`
- L39 `CONTROLLER_FILE_NAME: String = "_playtest_controller.json"`
- L42 `SEED: int = 424242` — A fixed seed, so the dealt hand, the rolls and the enemy intents agree between runs - a step that fails then fails for the same reason twice.
- L43 `SETTLE_FRAMES: int = 24`
- L44 `MAX_WAIT_FRAMES: int = 600`
- L47 `SLIDER_RATIO: float = 0.35` — Where on the Music slider the pointer is dragged to: far enough to move the value, not so far that it pins at either end.
- L50 `CARD_LIFT: Vector2 = Vector2(640.0, 300.0)` — The point a card is dragged to and released on: board space, where nothing accepts a drop, which is exactly the cancel path.
- L51 `ARG_OUTPUT_DIR: String = "--output-dir"`
- L52 `ARG_SCENARIO: String = "--scenario"`
- L53 `ARG_DUMP: String = "--dump-ui"`

State:
- L57 `_output_abs: String = ""`
- L58 `_failures: PackedStringArray = PackedStringArray()`
- L59 `_steps: Array[Dictionary] = []`
- L60 `_scene: BattleScene`
- L61 `_driver: UiInteractionDriver`
- L62 `_shots: PackedStringArray = PackedStringArray()`

Private:
- L66-82 `_ready`
- L86-105 `_open_scene`
- L108-110 `_frames`
- L115-119 `_fresh_scratch_path`
- L122-128 `_wait_for_consent`
- L131-137 `_wait_for_player_action`
- L140-152 `_run_smoke`
- L155-160 `_record`
- L163-165 `_fail`
- L168-172 `_check`
- L175-182 `_step_consent_gate`
- L185-192 `_step_hover_stat`
- L195-220 `_step_settings_window`
- L223-232 `_step_hotkey`
- L235-265 `_step_hotkeys_page`
- L268-280 `_step_cancelled_card_drag`
- L283-299 `_step_card_merge`
- L302-306 `_card_ui`
- L309-317 `_card_ui_for`
- L320-328 `_mergeable_pair`
- L331-342 `_run_dump`
- L345-348 `_dump_rows`
- L351-356 `_blocked_count`
- L359-374 `_run_scenario`
- L377-381 `_answer_consent`
- L384-412 `_run_step`
- L415-424 `_do_target`
- L427-438 `_do_assert`
- L441-454 `_do_drag`
- L457-465 `_do_drag_by`
- L468-477 `_do_scrub`
- L480-492 `_do_tab`
- L495-503 `_do_key`
- L506-510 `_keycode`
- L513-514 `_record_report`
- L517-522 `_resolve`
- L528-547 `_resolve_widget`
- L550-553 `_keycap_for`
- L556-559 `_quick_cast_for`
- L562-567 `_popup_of`
- L570-581 `_field_of`
- L584-594 `_orb_for_text`
- L597-602 `_orb_for`
- L605-610 `_settings_widget`
- L613-619 `_tabs_of`
- L622-626 `_point_of`
- L631-637 `_grab_point`
- L640-645 `_vector_of`
- L648-651 `_reachable`
- L654-657 `_container_child`
- L663-667 `_path_of`
- L670-681 `_shot`
- L684-685 `_scenario_path`
- L690-693 `_script_path`
- L696-701 `_arg_value`
- L704-717 `_write_manifest`
- L720-725 `_failed_step_count`
- L728-738 `_finish`

Uses: AudioSettings, BattleScene, Card, CardUI, GameState, HotkeySettings, HotkeysTabView, MoxieOrbUI, PlaytestActions, UiInteractionDriver, Unit
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://reports/ui-playtest, res://

