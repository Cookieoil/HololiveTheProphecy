<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/PlaytestRunner.gd` extends `Node`

`796` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L40 `DISPLAY_DIR_NAME: String = "display"`
- L43 `SEED: int = 424242` — A fixed seed, so the dealt hand, the rolls and the enemy intents agree between runs - a step that fails then fails for the same reason twice.
- L44 `SETTLE_FRAMES: int = 24`
- L45 `MAX_WAIT_FRAMES: int = 600`
- L48 `SLIDER_RATIO: float = 0.35` — Where on the Music slider the pointer is dragged to: far enough to move the value, not so far that it pins at either end.
- L51 `CARD_LIFT: Vector2 = Vector2(640.0, 300.0)` — The point a card is dragged to and released on: board space, where nothing accepts a drop, which is exactly the cancel path.
- L52 `ARG_OUTPUT_DIR: String = "--output-dir"`
- L53 `ARG_SCENARIO: String = "--scenario"`
- L54 `ARG_DUMP: String = "--dump-ui"`

State:
- L58 `_output_abs: String = ""`
- L59 `_failures: PackedStringArray = PackedStringArray()`
- L60 `_steps: Array[Dictionary] = []`
- L61 `_scene: BattleScene`
- L62 `_driver: UiInteractionDriver`
- L63 `_shots: PackedStringArray = PackedStringArray()`

Private:
- L67-83 `_ready`
- L87-108 `_open_scene`
- L111-113 `_frames`
- L118-122 `_fresh_scratch_path`
- L125-131 `_wait_for_consent`
- L134-140 `_wait_for_player_action`
- L143-156 `_run_smoke`
- L159-164 `_record`
- L167-169 `_fail`
- L172-176 `_check`
- L179-186 `_step_consent_gate`
- L189-196 `_step_hover_stat`
- L199-224 `_step_settings_window`
- L227-273 `_step_display_pages`
- L276-285 `_step_hotkey`
- L288-318 `_step_hotkeys_page`
- L321-333 `_step_cancelled_card_drag`
- L336-352 `_step_card_merge`
- L355-359 `_card_ui`
- L362-370 `_card_ui_for`
- L373-381 `_mergeable_pair`
- L384-395 `_run_dump`
- L398-401 `_dump_rows`
- L404-409 `_blocked_count`
- L412-427 `_run_scenario`
- L430-434 `_answer_consent`
- L437-465 `_run_step`
- L468-477 `_do_target`
- L480-491 `_do_assert`
- L494-507 `_do_drag`
- L510-518 `_do_drag_by`
- L521-530 `_do_scrub`
- L533-545 `_do_tab`
- L548-556 `_do_key`
- L559-563 `_keycode`
- L566-567 `_record_report`
- L570-575 `_resolve`
- L581-600 `_resolve_widget`
- L603-606 `_keycap_for`
- L609-612 `_quick_cast_for`
- L615-620 `_popup_of`
- L623-634 `_field_of`
- L637-647 `_orb_for_text`
- L650-655 `_orb_for`
- L658-663 `_settings_widget`
- L666-672 `_tabs_of`
- L675-679 `_point_of`
- L684-690 `_grab_point`
- L693-698 `_vector_of`
- L701-704 `_reachable`
- L707-710 `_container_child`
- L716-720 `_path_of`
- L723-734 `_shot`
- L737-738 `_scenario_path`
- L743-746 `_script_path`
- L749-754 `_arg_value`
- L757-770 `_write_manifest`
- L773-778 `_failed_step_count`
- L781-791 `_finish`

Uses: AccessibilityProfile, AccessibilityTabView, AudioSettings, BattleScene, Card, CardUI, GameState, GraphicsTabView, HotkeySettings, HotkeysTabView, MoxieOrbUI, PlaytestActions, UiInteractionDriver, Unit
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://reports/ui-playtest, res://

