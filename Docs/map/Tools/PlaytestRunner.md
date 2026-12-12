<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/PlaytestRunner.gd` extends `Node`

`877` lines · [back to the map](../../CODEBASE_MAP.md)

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

Private:
- L63-84 `_ready`
- L88-111 `_open_scene`
- L114-116 `_frames`
- L121-125 `_fresh_scratch_path`
- L128-134 `_wait_for_consent`
- L137-143 `_wait_for_player_action`
- L146-159 `_run_smoke`
- L162-167 `_record`
- L170-172 `_fail`
- L175-179 `_check`
- L182-189 `_step_consent_gate`
- L192-211 `_step_hover_stat`
- L215-231 `_step_settings_tooltip`
- L234-264 `_step_settings_window`
- L267-334 `_step_display_pages`
- L337-346 `_step_hotkey`
- L349-380 `_step_hotkeys_page`
- L383-395 `_step_cancelled_card_drag`
- L398-414 `_step_card_merge`
- L417-421 `_card_ui`
- L424-432 `_card_ui_for`
- L435-443 `_mergeable_pair`
- L446-457 `_run_dump`
- L460-463 `_dump_rows`
- L466-471 `_blocked_count`
- L474-489 `_run_scenario`
- L492-496 `_answer_consent`
- L499-529 `_run_step`
- L532-541 `_do_target`
- L544-558 `_do_assert`
- L561-574 `_do_drag`
- L577-585 `_do_drag_by`
- L588-597 `_do_scrub`
- L600-612 `_do_tab`
- L615-623 `_do_key`
- L626-630 `_keycode`
- L633-634 `_record_report`
- L637-642 `_resolve`
- L648-667 `_resolve_widget`
- L670-673 `_keycap_for`
- L676-679 `_quick_cast_for`
- L682-687 `_popup_of`
- L690-709 `_field_of`
- L712-722 `_orb_for_text`
- L725-730 `_orb_for`
- L733-738 `_settings_widget`
- L741-747 `_tabs_of`
- L750-754 `_point_of`
- L759-765 `_grab_point`
- L768-773 `_vector_of`
- L776-779 `_reachable`
- L782-785 `_container_child`
- L791-795 `_path_of`
- L798-801 `_record_step`
- L804-815 `_shot`
- L818-819 `_scenario_path`
- L823-826 `_script_path`
- L829-834 `_arg_value`
- L837-851 `_write_manifest`
- L854-859 `_failed_step_count`
- L862-872 `_finish`

Uses: AccessibilityProfile, AccessibilityTabView, AudioSettings, BattleScene, Card, CardUI, DisplayRevertDialog, GameState, GameplaySettings, GeneralOptionBinding, GeneralTabView, GraphicsTabView, HotkeySettings, HotkeysTabView, HudTooltipOverlay, InventoryBinding, MoxieOrbUI, PileViewerBinding, PlaytestActions, PlaytestRecorder, PlaytestTooltips, ReportsDir, RunSaveStore, SoundTabView, UiInteractionDriver, Unit
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://reports/ui-playtest, res://

