<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/PlaytestRunner.gd` extends `Node`

`740` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L112-116 `_fresh_scratch_path`
- L119-125 `_wait_for_consent`
- L128-134 `_wait_for_player_action`
- L137-149 `_run_smoke`
- L152-157 `_record`
- L160-162 `_fail`
- L165-169 `_check`
- L172-179 `_step_consent_gate`
- L182-189 `_step_hover_stat`
- L192-217 `_step_settings_window`
- L220-229 `_step_hotkey`
- L232-262 `_step_hotkeys_page`
- L265-277 `_step_cancelled_card_drag`
- L280-296 `_step_card_merge`
- L299-303 `_card_ui`
- L306-314 `_card_ui_for`
- L317-325 `_mergeable_pair`
- L328-339 `_run_dump`
- L342-345 `_dump_rows`
- L348-353 `_blocked_count`
- L356-371 `_run_scenario`
- L374-378 `_answer_consent`
- L381-409 `_run_step`
- L412-421 `_do_target`
- L424-435 `_do_assert`
- L438-451 `_do_drag`
- L454-462 `_do_drag_by`
- L465-474 `_do_scrub`
- L477-489 `_do_tab`
- L492-500 `_do_key`
- L503-507 `_keycode`
- L510-511 `_record_report`
- L514-519 `_resolve`
- L525-544 `_resolve_widget`
- L547-550 `_keycap_for`
- L553-556 `_quick_cast_for`
- L559-564 `_popup_of`
- L567-578 `_field_of`
- L581-591 `_orb_for_text`
- L594-599 `_orb_for`
- L602-607 `_settings_widget`
- L610-616 `_tabs_of`
- L619-623 `_point_of`
- L628-634 `_grab_point`
- L637-642 `_vector_of`
- L645-648 `_reachable`
- L651-654 `_container_child`
- L660-664 `_path_of`
- L667-678 `_shot`
- L681-682 `_scenario_path`
- L687-690 `_script_path`
- L693-698 `_arg_value`
- L701-714 `_write_manifest`
- L717-722 `_failed_step_count`
- L725-735 `_finish`

Uses: AudioSettings, BattleScene, Card, CardUI, GameState, HotkeySettings, HotkeysTabView, MoxieOrbUI, PlaytestActions, UiInteractionDriver, Unit
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://reports/ui-playtest, res://

