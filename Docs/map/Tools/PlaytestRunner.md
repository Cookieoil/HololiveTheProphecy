<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/PlaytestRunner.gd` extends `Node`

`828` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L227-294 `_step_display_pages`
- L297-306 `_step_hotkey`
- L309-339 `_step_hotkeys_page`
- L342-354 `_step_cancelled_card_drag`
- L357-373 `_step_card_merge`
- L376-380 `_card_ui`
- L383-391 `_card_ui_for`
- L394-402 `_mergeable_pair`
- L405-416 `_run_dump`
- L419-422 `_dump_rows`
- L425-430 `_blocked_count`
- L433-448 `_run_scenario`
- L451-455 `_answer_consent`
- L458-486 `_run_step`
- L489-498 `_do_target`
- L501-515 `_do_assert`
- L518-531 `_do_drag`
- L534-542 `_do_drag_by`
- L545-554 `_do_scrub`
- L557-569 `_do_tab`
- L572-580 `_do_key`
- L583-587 `_keycode`
- L590-591 `_record_report`
- L594-599 `_resolve`
- L605-624 `_resolve_widget`
- L627-630 `_keycap_for`
- L633-636 `_quick_cast_for`
- L639-644 `_popup_of`
- L647-666 `_field_of`
- L669-679 `_orb_for_text`
- L682-687 `_orb_for`
- L690-695 `_settings_widget`
- L698-704 `_tabs_of`
- L707-711 `_point_of`
- L716-722 `_grab_point`
- L725-730 `_vector_of`
- L733-736 `_reachable`
- L739-742 `_container_child`
- L748-752 `_path_of`
- L755-766 `_shot`
- L769-770 `_scenario_path`
- L775-778 `_script_path`
- L781-786 `_arg_value`
- L789-802 `_write_manifest`
- L805-810 `_failed_step_count`
- L813-823 `_finish`

Uses: AccessibilityProfile, AccessibilityTabView, AudioSettings, BattleScene, Card, CardUI, DisplayRevertDialog, GameState, GraphicsTabView, HotkeySettings, HotkeysTabView, MoxieOrbUI, PlaytestActions, UiInteractionDriver, Unit
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://reports/ui-playtest, res://

