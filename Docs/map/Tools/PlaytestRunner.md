<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/PlaytestRunner.gd` extends `Node`

`898` lines · [back to the map](../../CODEBASE_MAP.md)

> Opens the real battle scene and plays it with real mouse and keyboard input, reporting every step. godot --audio-driver Dummy --position -4000,-4000 --fixed-fps…

Sections: Constants · Private Variables · Lifecycle Methods · Private Methods

Constants:
- L14 `SCENE_PATH: String`
- L16 `TOOLTIP_LAYER_PATH: String = "HudTooltipLayer"` — The layer `HudTooltipOverlay` hangs off, so a step can check it paints above the Settings window.
- L17 `OUTPUT_DIR: String = "res://reports/ui-playtest"`
- L18 `MANIFEST_NAME: String = "manifest.json"`
- L21 `CONSENT_FILE_NAME: String = "_playtest_consent.json"` — Throwaway consent/audio/bind/language files and the run checkpoint: playing the game must never overwrite a real `user://` answer, mix, set of keybinds, languag…
- L22 `AUDIO_FILE_NAME: String = "_playtest_audio.json"`
- L23 `HOTKEY_FILE_NAME: String = "_playtest_hotkeys.json"`
- L24 `CONTROLLER_FILE_NAME: String = "_playtest_controller.json"`
- L25 `LANGUAGE_FILE_NAME: String = "_playtest_language.json"`
- L26 `DISPLAY_DIR_NAME: String = "display"`
- L29 `SEED: int = 424242` — A fixed seed, so the dealt hand, the rolls and the enemy intents agree between runs - a step that fails then fails for the same reason twice.
- L30 `SETTLE_FRAMES: int = 24`
- L31 `MAX_WAIT_FRAMES: int = 600`
- L34 `SLIDER_RATIO: float = 0.35` — Where on the Music slider the pointer is dragged to: far enough to move the value, not so far that it pins at either end.
- L37 `CARD_LIFT: Vector2 = Vector2(640.0, 300.0)` — The point a card is dragged to and released on: board space, where nothing accepts a drop, which is exactly the cancel path.
- L38 `ARG_OUTPUT_DIR: String = "--output-dir"`
- L39 `ARG_SCENARIO: String = "--scenario"`
- L40 `ARG_DUMP: String = "--dump-ui"`
- L42 `ARG_SCREENSHOT: String = "--screenshot"` — Captures the exercised board to `<name>` in the output directory when the run finishes.
- L46 `FORCED_FLAGS: Dictionary = {}` — Flags a step needs whatever canary bucket the run's seed lands in. Empty because every flag the smoke pass and Tools/scenarios/ reach has graduated to a full ro…

State:
- L50 `_output_abs: String = ""`
- L51 `_failures: PackedStringArray = PackedStringArray()`
- L52 `_steps: Array[Dictionary] = []`
- L53 `_scene: BattleScene`
- L54 `_driver: UiInteractionDriver`
- L55 `_shots: PackedStringArray = PackedStringArray()`
- L56 `_recorder: PlaytestRecorder`
- L57 `_record_follows: bool = false`
- L58 `_metrics: Dictionary[String, float] = {}`
- L59 `_breached_budgets: Array[String] = []`

Private:
- L63-83 `_ready`
- L87-112 `_open_scene`
- L115-117 `_frames`
- L120-123 `_settle_after`
- L126-130 `_fresh_scratch_path`
- L133-139 `_wait_for_consent`
- L142-148 `_wait_for_player_action`
- L151-164 `_run_smoke`
- L167-172 `_record`
- L175-177 `_fail`
- L180-184 `_check`
- L187-194 `_step_consent_gate`
- L197-216 `_step_hover_stat`
- L220-236 `_step_settings_tooltip`
- L239-269 `_step_settings_window`
- L272-339 `_step_display_pages`
- L342-351 `_step_hotkey`
- L354-385 `_step_hotkeys_page`
- L388-400 `_step_cancelled_card_drag`
- L403-419 `_step_card_merge`
- L422-426 `_card_ui`
- L429-437 `_card_ui_for`
- L440-448 `_mergeable_pair`
- L451-462 `_run_dump`
- L465-468 `_dump_rows`
- L471-476 `_blocked_count`
- L479-498 `_run_scenario`
- L501-505 `_answer_consent`
- L508-540 `_run_step`
- L543-552 `_do_target`
- L555-566 `_do_assert`
- L569-582 `_do_drag`
- L585-593 `_do_drag_by`
- L596-605 `_do_scrub`
- L608-620 `_do_tab`
- L623-631 `_do_key`
- L634-638 `_keycode`
- L641-642 `_record_report`
- L645-651 `_resolve_trace`
- L654-659 `_resolve`
- L662-681 `_resolve_widget`
- L684-687 `_keycap_for`
- L690-693 `_quick_cast_for`
- L696-701 `_popup_of`
- L704-720 `_field_of`
- L723-733 `_orb_for_text`
- L736-741 `_orb_for`
- L744-749 `_settings_widget`
- L752-758 `_tabs_of`
- L761-765 `_point_of`
- L768-774 `_grab_point`
- L777-782 `_vector_of`
- L785-788 `_reachable`
- L791-794 `_container_child`
- L798-802 `_path_of`
- L805-808 `_record_step`
- L811-822 `_shot`
- L825-826 `_scenario_path`
- L829-832 `_script_path`
- L835-840 `_arg_value`
- L843-846 `_resolved_flags`
- L849-867 `_write_manifest`
- L870-874 `_sample_metrics`
- L877-882 `_failed_step_count`
- L885-896 `_finish`

Uses: AccessibilityProfile, AccessibilityTabView, AudioSettings, BattleScene, Card, CardUI, DataLoader, DisplayRevertDialog, GameState, GameplaySettings, GeneralTabView, GraphicsTabView, HotkeySettings, HotkeysTabView, HudTooltipOverlay, MoxieOrbUI, PlaytestActions, PlaytestFlags, PlaytestMetrics, PlaytestRecorder, PlaytestTooltips, ReportsDir, RunSaveStore, SoundTabView, UiInteractionDriver, Unit
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://reports/ui-playtest, res://

