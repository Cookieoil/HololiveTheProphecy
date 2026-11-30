<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/PlaytestRunner.gd` extends `Node`

`877` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L191-209 `_step_hover_stat`
- L212-220 `_tooltip_overlay`
- L223-224 `_tooltip_says`
- L227-234 `_tooltip_title`
- L237-245 `_tooltip_popup`
- L248-273 `_step_settings_window`
- L276-343 `_step_display_pages`
- L346-355 `_step_hotkey`
- L358-388 `_step_hotkeys_page`
- L391-403 `_step_cancelled_card_drag`
- L406-422 `_step_card_merge`
- L425-429 `_card_ui`
- L432-440 `_card_ui_for`
- L443-451 `_mergeable_pair`
- L454-465 `_run_dump`
- L468-471 `_dump_rows`
- L474-479 `_blocked_count`
- L482-497 `_run_scenario`
- L500-504 `_answer_consent`
- L507-535 `_run_step`
- L538-547 `_do_target`
- L550-564 `_do_assert`
- L567-580 `_do_drag`
- L583-591 `_do_drag_by`
- L594-603 `_do_scrub`
- L606-618 `_do_tab`
- L621-629 `_do_key`
- L632-636 `_keycode`
- L639-640 `_record_report`
- L643-648 `_resolve`
- L654-673 `_resolve_widget`
- L676-679 `_keycap_for`
- L682-685 `_quick_cast_for`
- L688-693 `_popup_of`
- L696-715 `_field_of`
- L718-728 `_orb_for_text`
- L731-736 `_orb_for`
- L739-744 `_settings_widget`
- L747-753 `_tabs_of`
- L756-760 `_point_of`
- L765-771 `_grab_point`
- L774-779 `_vector_of`
- L782-785 `_reachable`
- L788-791 `_container_child`
- L797-801 `_path_of`
- L804-815 `_shot`
- L818-819 `_scenario_path`
- L824-827 `_script_path`
- L830-835 `_arg_value`
- L838-851 `_write_manifest`
- L854-859 `_failed_step_count`
- L862-872 `_finish`

Uses: AccessibilityProfile, AccessibilityTabView, AudioSettings, BattleScene, Card, CardUI, DisplayRevertDialog, GameState, GraphicsTabView, HotkeySettings, HotkeysTabView, HudTooltipOverlay, MoxieOrbUI, PlaytestActions, UiInteractionDriver, Unit
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://reports/ui-playtest, res://

