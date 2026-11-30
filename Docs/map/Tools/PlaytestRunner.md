<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/PlaytestRunner.gd` extends `Node`

`855` lines · [back to the map](../../CODEBASE_MAP.md)

> Opens the real battle scene and plays it with real mouse and keyboard input, then reports every step. Usage: godot --audio-driver Dummy --position -4000,-4000 -…

Sections: Constants · Private Variables · Lifecycle Methods · Private Methods

Constants:
- L33 `SCENE_PATH: String`
- L34 `OUTPUT_DIR: String = "res://reports/ui-playtest"`
- L35 `MANIFEST_NAME: String = "manifest.json"`
- L38 `CONSENT_FILE_NAME: String = "_playtest_consent.json"` — Throwaway consent/audio/bind files: playing the game must never overwrite a real `user://` answer, mix or set of keybinds.
- L39 `AUDIO_FILE_NAME: String = "_playtest_audio.json"`
- L40 `HOTKEY_FILE_NAME: String = "_playtest_hotkeys.json"`
- L41 `CONTROLLER_FILE_NAME: String = "_playtest_controller.json"`
- L42 `DISPLAY_DIR_NAME: String = "display"`
- L45 `SEED: int = 424242` — A fixed seed, so the dealt hand, the rolls and the enemy intents agree between runs - a step that fails then fails for the same reason twice.
- L46 `SETTLE_FRAMES: int = 24`
- L47 `MAX_WAIT_FRAMES: int = 600`
- L50 `SLIDER_RATIO: float = 0.35` — Where on the Music slider the pointer is dragged to: far enough to move the value, not so far that it pins at either end.
- L53 `CARD_LIFT: Vector2 = Vector2(640.0, 300.0)` — The point a card is dragged to and released on: board space, where nothing accepts a drop, which is exactly the cancel path.
- L54 `ARG_OUTPUT_DIR: String = "--output-dir"`
- L55 `ARG_SCENARIO: String = "--scenario"`
- L56 `ARG_DUMP: String = "--dump-ui"`

State:
- L60 `_output_abs: String = ""`
- L61 `_failures: PackedStringArray = PackedStringArray()`
- L62 `_steps: Array[Dictionary] = []`
- L63 `_scene: BattleScene`
- L64 `_driver: UiInteractionDriver`
- L65 `_shots: PackedStringArray = PackedStringArray()`

Private:
- L69-85 `_ready`
- L89-110 `_open_scene`
- L113-115 `_frames`
- L120-124 `_fresh_scratch_path`
- L127-133 `_wait_for_consent`
- L136-142 `_wait_for_player_action`
- L145-158 `_run_smoke`
- L161-166 `_record`
- L169-171 `_fail`
- L174-178 `_check`
- L181-188 `_step_consent_gate`
- L191-206 `_step_hover_stat`
- L209-217 `_tooltip_popup`
- L220-223 `_tooltip_density`
- L226-251 `_step_settings_window`
- L254-321 `_step_display_pages`
- L324-333 `_step_hotkey`
- L336-366 `_step_hotkeys_page`
- L369-381 `_step_cancelled_card_drag`
- L384-400 `_step_card_merge`
- L403-407 `_card_ui`
- L410-418 `_card_ui_for`
- L421-429 `_mergeable_pair`
- L432-443 `_run_dump`
- L446-449 `_dump_rows`
- L452-457 `_blocked_count`
- L460-475 `_run_scenario`
- L478-482 `_answer_consent`
- L485-513 `_run_step`
- L516-525 `_do_target`
- L528-542 `_do_assert`
- L545-558 `_do_drag`
- L561-569 `_do_drag_by`
- L572-581 `_do_scrub`
- L584-596 `_do_tab`
- L599-607 `_do_key`
- L610-614 `_keycode`
- L617-618 `_record_report`
- L621-626 `_resolve`
- L632-651 `_resolve_widget`
- L654-657 `_keycap_for`
- L660-663 `_quick_cast_for`
- L666-671 `_popup_of`
- L674-693 `_field_of`
- L696-706 `_orb_for_text`
- L709-714 `_orb_for`
- L717-722 `_settings_widget`
- L725-731 `_tabs_of`
- L734-738 `_point_of`
- L743-749 `_grab_point`
- L752-757 `_vector_of`
- L760-763 `_reachable`
- L766-769 `_container_child`
- L775-779 `_path_of`
- L782-793 `_shot`
- L796-797 `_scenario_path`
- L802-805 `_script_path`
- L808-813 `_arg_value`
- L816-829 `_write_manifest`
- L832-837 `_failed_step_count`
- L840-850 `_finish`

Uses: AccessibilityProfile, AccessibilityTabView, AudioSettings, BattleScene, Card, CardUI, DisplayRevertDialog, FontOversampling, GameState, GraphicsTabView, HotkeySettings, HotkeysTabView, MoxieOrbUI, PlaytestActions, UiInteractionDriver, Unit
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://reports/ui-playtest, res://

