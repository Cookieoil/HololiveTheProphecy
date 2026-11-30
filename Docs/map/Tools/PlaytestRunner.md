<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/PlaytestRunner.gd` extends `Node`

`898` lines · [back to the map](../../CODEBASE_MAP.md)

> Opens the real battle scene and plays it with real mouse and keyboard input, then reports every step. Usage: godot --audio-driver Dummy --position -4000,-4000 -…

Sections: Constants · Private Variables · Lifecycle Methods · Private Methods

Constants:
- L33 `SCENE_PATH: String`
- L35 `TOOLTIP_LAYER_PATH: String = "HudTooltipLayer"` — The layer `HudTooltipOverlay` hangs off, so a step can check it paints above the Settings window.
- L36 `OUTPUT_DIR: String = "res://reports/ui-playtest"`
- L37 `MANIFEST_NAME: String = "manifest.json"`
- L40 `CONSENT_FILE_NAME: String = "_playtest_consent.json"` — Throwaway consent/audio/bind files: playing the game must never overwrite a real `user://` answer, mix or set of keybinds.
- L41 `AUDIO_FILE_NAME: String = "_playtest_audio.json"`
- L42 `HOTKEY_FILE_NAME: String = "_playtest_hotkeys.json"`
- L43 `CONTROLLER_FILE_NAME: String = "_playtest_controller.json"`
- L44 `DISPLAY_DIR_NAME: String = "display"`
- L47 `SEED: int = 424242` — A fixed seed, so the dealt hand, the rolls and the enemy intents agree between runs - a step that fails then fails for the same reason twice.
- L48 `SETTLE_FRAMES: int = 24`
- L49 `MAX_WAIT_FRAMES: int = 600`
- L52 `SLIDER_RATIO: float = 0.35` — Where on the Music slider the pointer is dragged to: far enough to move the value, not so far that it pins at either end.
- L55 `CARD_LIFT: Vector2 = Vector2(640.0, 300.0)` — The point a card is dragged to and released on: board space, where nothing accepts a drop, which is exactly the cancel path.
- L56 `ARG_OUTPUT_DIR: String = "--output-dir"`
- L57 `ARG_SCENARIO: String = "--scenario"`
- L58 `ARG_DUMP: String = "--dump-ui"`

State:
- L62 `_output_abs: String = ""`
- L63 `_failures: PackedStringArray = PackedStringArray()`
- L64 `_steps: Array[Dictionary] = []`
- L65 `_scene: BattleScene`
- L66 `_driver: UiInteractionDriver`
- L67 `_shots: PackedStringArray = PackedStringArray()`

Private:
- L71-87 `_ready`
- L91-111 `_open_scene`
- L114-116 `_frames`
- L121-125 `_fresh_scratch_path`
- L128-134 `_wait_for_consent`
- L137-143 `_wait_for_player_action`
- L146-159 `_run_smoke`
- L162-167 `_record`
- L170-172 `_fail`
- L175-179 `_check`
- L182-189 `_step_consent_gate`
- L192-210 `_step_hover_stat`
- L213-221 `_tooltip_overlay`
- L225-240 `_step_settings_tooltip`
- L243-244 `_tooltip_says`
- L247-254 `_tooltip_title`
- L257-265 `_tooltip_popup`
- L268-294 `_step_settings_window`
- L297-364 `_step_display_pages`
- L367-376 `_step_hotkey`
- L379-409 `_step_hotkeys_page`
- L412-424 `_step_cancelled_card_drag`
- L427-443 `_step_card_merge`
- L446-450 `_card_ui`
- L453-461 `_card_ui_for`
- L464-472 `_mergeable_pair`
- L475-486 `_run_dump`
- L489-492 `_dump_rows`
- L495-500 `_blocked_count`
- L503-518 `_run_scenario`
- L521-525 `_answer_consent`
- L528-556 `_run_step`
- L559-568 `_do_target`
- L571-585 `_do_assert`
- L588-601 `_do_drag`
- L604-612 `_do_drag_by`
- L615-624 `_do_scrub`
- L627-639 `_do_tab`
- L642-650 `_do_key`
- L653-657 `_keycode`
- L660-661 `_record_report`
- L664-669 `_resolve`
- L675-694 `_resolve_widget`
- L697-700 `_keycap_for`
- L703-706 `_quick_cast_for`
- L709-714 `_popup_of`
- L717-736 `_field_of`
- L739-749 `_orb_for_text`
- L752-757 `_orb_for`
- L760-765 `_settings_widget`
- L768-774 `_tabs_of`
- L777-781 `_point_of`
- L786-792 `_grab_point`
- L795-800 `_vector_of`
- L803-806 `_reachable`
- L809-812 `_container_child`
- L818-822 `_path_of`
- L825-836 `_shot`
- L839-840 `_scenario_path`
- L845-848 `_script_path`
- L851-856 `_arg_value`
- L859-872 `_write_manifest`
- L875-880 `_failed_step_count`
- L883-893 `_finish`

Uses: AccessibilityProfile, AccessibilityTabView, AudioSettings, BattleScene, Card, CardUI, DisplayRevertDialog, GameState, GraphicsTabView, HotkeySettings, HotkeysTabView, HudTooltipOverlay, MoxieOrbUI, PlaytestActions, UiInteractionDriver, Unit
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://reports/ui-playtest, res://

