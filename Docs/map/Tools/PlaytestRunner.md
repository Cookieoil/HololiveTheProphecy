<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/PlaytestRunner.gd` extends `Node`

`731` lines · [back to the map](../../CODEBASE_MAP.md)

> Opens the real battle scene and plays it with real mouse and keyboard input, then reports every step. Usage: godot --audio-driver Dummy --position -4000,-4000 -…

Sections: Constants · Private Variables · Lifecycle Methods · Private Methods

Constants:
- L31 `SCENE_PATH: String`
- L32 `OUTPUT_DIR: String = "res://reports/ui-playtest"`
- L33 `MANIFEST_NAME: String = "manifest.json"`
- L36 `CONSENT_FILE_NAME: String = "_playtest_consent.json"` — Throwaway consent/audio/bind files: playing the game must never overwrite a real `user://` answer, mix or set of keybinds.
- L37 `AUDIO_FILE_NAME: String = "_playtest_audio.json"`
- L38 `HOTKEY_FILE_NAME: String = "_playtest_hotkeys.json"`
- L41 `SEED: int = 424242` — A fixed seed, so the dealt hand, the rolls and the enemy intents agree between runs - a step that fails then fails for the same reason twice.
- L42 `SETTLE_FRAMES: int = 24`
- L43 `MAX_WAIT_FRAMES: int = 600`
- L46 `SLIDER_RATIO: float = 0.35` — Where on the Music slider the pointer is dragged to: far enough to move the value, not so far that it pins at either end.
- L49 `CARD_LIFT: Vector2 = Vector2(640.0, 300.0)` — The point a card is dragged to and released on: board space, where nothing accepts a drop, which is exactly the cancel path.
- L50 `ARG_OUTPUT_DIR: String = "--output-dir"`
- L51 `ARG_SCENARIO: String = "--scenario"`
- L52 `ARG_DUMP: String = "--dump-ui"`

State:
- L56 `_output_abs: String = ""`
- L57 `_failures: PackedStringArray = PackedStringArray()`
- L58 `_steps: Array[Dictionary] = []`
- L59 `_scene: BattleScene`
- L60 `_driver: UiInteractionDriver`
- L61 `_shots: PackedStringArray = PackedStringArray()`

Private:
- L65-81 `_ready`
- L85-102 `_open_scene`
- L105-107 `_frames`
- L110-116 `_wait_for_consent`
- L119-125 `_wait_for_player_action`
- L128-140 `_run_smoke`
- L143-148 `_record`
- L151-153 `_fail`
- L156-160 `_check`
- L163-170 `_step_consent_gate`
- L173-180 `_step_hover_stat`
- L183-208 `_step_settings_window`
- L211-220 `_step_hotkey`
- L223-253 `_step_hotkeys_page`
- L256-268 `_step_cancelled_card_drag`
- L271-287 `_step_card_merge`
- L290-294 `_card_ui`
- L297-305 `_card_ui_for`
- L308-316 `_mergeable_pair`
- L319-330 `_run_dump`
- L333-336 `_dump_rows`
- L339-344 `_blocked_count`
- L347-362 `_run_scenario`
- L365-369 `_answer_consent`
- L372-400 `_run_step`
- L403-412 `_do_target`
- L415-426 `_do_assert`
- L429-442 `_do_drag`
- L445-453 `_do_drag_by`
- L456-465 `_do_scrub`
- L468-480 `_do_tab`
- L483-491 `_do_key`
- L494-498 `_keycode`
- L501-502 `_record_report`
- L505-510 `_resolve`
- L516-535 `_resolve_widget`
- L538-541 `_keycap_for`
- L544-547 `_quick_cast_for`
- L550-555 `_popup_of`
- L558-569 `_field_of`
- L572-582 `_orb_for_text`
- L585-590 `_orb_for`
- L593-598 `_settings_widget`
- L601-607 `_tabs_of`
- L610-614 `_point_of`
- L619-625 `_grab_point`
- L628-633 `_vector_of`
- L636-639 `_reachable`
- L642-645 `_container_child`
- L651-655 `_path_of`
- L658-669 `_shot`
- L672-673 `_scenario_path`
- L678-681 `_script_path`
- L684-689 `_arg_value`
- L692-705 `_write_manifest`
- L708-713 `_failed_step_count`
- L716-726 `_finish`

Uses: AudioSettings, BattleScene, Card, CardUI, GameState, HotkeySettings, HotkeysTabView, MoxieOrbUI, PlaytestActions, UiInteractionDriver, Unit
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://reports/ui-playtest, res://

