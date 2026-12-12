<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/PlaytestRunner.gd` extends `Node`

`882` lines · [back to the map](../../CODEBASE_MAP.md)

> Opens the real battle scene and plays it with real mouse and keyboard input, reporting every step. godot --audio-driver Dummy --position -4000,-4000 --fixed-fps…

Sections: Constants · Private Variables · Lifecycle Methods · Private Methods

Constants:
- L21 `SCENE_PATH: String`
- L23 `TOOLTIP_LAYER_PATH: String = "HudTooltipLayer"` — The layer `HudTooltipOverlay` hangs off, so a step can check it paints above the Settings window.
- L24 `OUTPUT_DIR: String = "res://reports/ui-playtest"`
- L25 `MANIFEST_NAME: String = "manifest.json"`
- L28 `CONSENT_FILE_NAME: String = "_playtest_consent.json"` — Throwaway consent/audio/bind/language files and the run checkpoint: playing the game must never overwrite a real `user://` answer, mix, set of keybinds, languag…
- L29 `AUDIO_FILE_NAME: String = "_playtest_audio.json"`
- L30 `HOTKEY_FILE_NAME: String = "_playtest_hotkeys.json"`
- L31 `CONTROLLER_FILE_NAME: String = "_playtest_controller.json"`
- L32 `LANGUAGE_FILE_NAME: String = "_playtest_language.json"`
- L33 `DISPLAY_DIR_NAME: String = "display"`
- L36 `SEED: int = 424242` — A fixed seed, so the dealt hand, the rolls and the enemy intents agree between runs - a step that fails then fails for the same reason twice.
- L37 `SETTLE_FRAMES: int = 24`
- L38 `MAX_WAIT_FRAMES: int = 600`
- L41 `SLIDER_RATIO: float = 0.35` — Where on the Music slider the pointer is dragged to: far enough to move the value, not so far that it pins at either end.
- L44 `CARD_LIFT: Vector2 = Vector2(640.0, 300.0)` — The point a card is dragged to and released on: board space, where nothing accepts a drop, which is exactly the cancel path.
- L45 `ARG_OUTPUT_DIR: String = "--output-dir"`
- L46 `ARG_SCENARIO: String = "--scenario"`
- L47 `ARG_DUMP: String = "--dump-ui"`
- L49 `ARG_SCREENSHOT: String = "--screenshot"` — Captures the exercised board to `<name>` in the output directory when the run finishes.

State:
- L53 `_output_abs: String = ""`
- L54 `_failures: PackedStringArray = PackedStringArray()`
- L55 `_steps: Array[Dictionary] = []`
- L56 `_scene: BattleScene`
- L57 `_driver: UiInteractionDriver`
- L58 `_shots: PackedStringArray = PackedStringArray()`
- L59 `_recorder: PlaytestRecorder`
- L60 `_record_follows: bool = false`

Private:
- L64-84 `_ready`
- L88-113 `_open_scene`
- L116-118 `_frames`
- L121-124 `_settle_after`
- L127-131 `_fresh_scratch_path`
- L134-140 `_wait_for_consent`
- L143-149 `_wait_for_player_action`
- L152-165 `_run_smoke`
- L168-173 `_record`
- L176-178 `_fail`
- L181-185 `_check`
- L188-195 `_step_consent_gate`
- L198-217 `_step_hover_stat`
- L221-237 `_step_settings_tooltip`
- L240-270 `_step_settings_window`
- L273-340 `_step_display_pages`
- L343-352 `_step_hotkey`
- L355-386 `_step_hotkeys_page`
- L389-401 `_step_cancelled_card_drag`
- L404-420 `_step_card_merge`
- L423-427 `_card_ui`
- L430-438 `_card_ui_for`
- L441-449 `_mergeable_pair`
- L452-463 `_run_dump`
- L466-469 `_dump_rows`
- L472-477 `_blocked_count`
- L480-499 `_run_scenario`
- L502-506 `_answer_consent`
- L509-539 `_run_step`
- L542-551 `_do_target`
- L554-565 `_do_assert`
- L568-581 `_do_drag`
- L584-592 `_do_drag_by`
- L595-604 `_do_scrub`
- L607-619 `_do_tab`
- L622-630 `_do_key`
- L633-637 `_keycode`
- L640-641 `_record_report`
- L644-650 `_resolve_trace`
- L653-658 `_resolve`
- L661-680 `_resolve_widget`
- L683-686 `_keycap_for`
- L689-692 `_quick_cast_for`
- L695-700 `_popup_of`
- L703-719 `_field_of`
- L722-732 `_orb_for_text`
- L735-740 `_orb_for`
- L743-748 `_settings_widget`
- L751-757 `_tabs_of`
- L760-764 `_point_of`
- L767-773 `_grab_point`
- L776-781 `_vector_of`
- L784-787 `_reachable`
- L790-793 `_container_child`
- L799-803 `_path_of`
- L806-809 `_record_step`
- L812-823 `_shot`
- L826-827 `_scenario_path`
- L830-833 `_script_path`
- L836-841 `_arg_value`
- L844-859 `_write_manifest`
- L862-867 `_failed_step_count`
- L870-880 `_finish`

Uses: AccessibilityProfile, AccessibilityTabView, AudioSettings, BattleScene, BattleStage, Card, CardUI, DisplayRevertDialog, GameState, GameplaySettings, GeneralOptionBinding, GeneralTabView, GraphicsTabView, HotkeySettings, HotkeysTabView, HudTooltipOverlay, InventoryBinding, MoxieOrbUI, PileViewerBinding, PlaytestActions, PlaytestFlags, PlaytestRecorder, PlaytestTooltips, ReportsDir, RunSaveStore, SoundTabView, UiInteractionDriver, Unit
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://reports/ui-playtest, res://

