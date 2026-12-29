<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/PlaytestRunner.gd` extends `Node`

`892` lines · [back to the map](../../CODEBASE_MAP.md)

> Opens the real battle scene and drives it with real mouse/keyboard input; exit 0 = every step passed. godot --audio-driver Dummy --position -4000,-4000 --fixed-…

Sections: Constants · Private Variables · Lifecycle Methods · Private Methods

Constants:
- L8 `SCENE_PATH: String`
- L9 `OUTPUT_DIR: String = "res://reports/ui-playtest"`
- L10 `MANIFEST_NAME: String = "manifest.json"`
- L13 `CONSENT_FILE_NAME: String = "_playtest_consent.json"` — Throwaway consent/audio/bind/language files and the run checkpoint: playing the game must never overwrite a real `user://` answer, mix, set of keybinds, languag…
- L14 `AUDIO_FILE_NAME: String = "_playtest_audio.json"`
- L15 `HOTKEY_FILE_NAME: String = "_playtest_hotkeys.json"`
- L16 `CONTROLLER_FILE_NAME: String = "_playtest_controller.json"`
- L17 `LANGUAGE_FILE_NAME: String = "_playtest_language.json"`
- L18 `DISPLAY_DIR_NAME: String = "display"`
- L21 `SEED: int = 424242` — A fixed seed, so the dealt hand, the rolls and the enemy intents agree between runs - a step that fails then fails for the same reason twice.
- L22 `SETTLE_FRAMES: int = 24`
- L23 `MAX_WAIT_FRAMES: int = 600`
- L26 `SLIDER_RATIO: float = 0.35` — Where on the Music slider the pointer is dragged to: far enough to move the value, not so far that it pins at either end.
- L29 `CARD_LIFT: Vector2 = Vector2(640.0, 300.0)` — The point a card is dragged to and released on: board space, where nothing accepts a drop, which is exactly the cancel path.
- L30 `ARG_OUTPUT_DIR: String = "--output-dir"`
- L31 `ARG_SCENARIO: String = "--scenario"`
- L32 `ARG_DUMP: String = "--dump-ui"`
- L34 `ARG_SCREENSHOT: String = "--screenshot"` — Captures the exercised board to `<name>` in the output directory when the run finishes.
- L38 `FORCED_FLAGS: Dictionary = {}` — Flags a step needs whatever canary bucket the run's seed lands in. Empty because every flag the smoke pass and Tools/scenarios/ reach has graduated to a full ro…

State:
- L42 `_output_abs: String = ""`
- L43 `_failures: PackedStringArray = PackedStringArray()`
- L44 `_steps: Array[Dictionary] = []`
- L45 `_scene: BattleScene`
- L46 `_driver: UiInteractionDriver`
- L47 `_shots: PackedStringArray = PackedStringArray()`
- L48 `_recorder: PlaytestRecorder`
- L49 `_record_follows: bool = false`
- L50 `_metrics: Dictionary[String, float] = {}`
- L51 `_breached_budgets: Array[String] = []`

Private:
- L55-75 `_ready`
- L79-104 `_open_scene`
- L107-109 `_frames`
- L112-115 `_settle_after`
- L118-122 `_fresh_scratch_path`
- L125-131 `_wait_for_consent`
- L134-140 `_wait_for_player_action`
- L143-156 `_run_smoke`
- L159-164 `_record`
- L167-169 `_fail`
- L172-176 `_check`
- L179-186 `_step_consent_gate`
- L189-212 `_step_hover_stat`
- L216-230 `_step_settings_tooltip`
- L233-263 `_step_settings_window`
- L266-333 `_step_display_pages`
- L336-345 `_step_hotkey`
- L348-379 `_step_hotkeys_page`
- L382-394 `_step_cancelled_card_drag`
- L397-413 `_step_card_merge`
- L416-420 `_card_ui`
- L423-431 `_card_ui_for`
- L434-442 `_mergeable_pair`
- L445-456 `_run_dump`
- L459-462 `_dump_rows`
- L465-470 `_blocked_count`
- L473-492 `_run_scenario`
- L495-499 `_answer_consent`
- L502-534 `_run_step`
- L537-546 `_do_target`
- L549-560 `_do_assert`
- L563-576 `_do_drag`
- L579-587 `_do_drag_by`
- L590-599 `_do_scrub`
- L602-614 `_do_tab`
- L617-625 `_do_key`
- L628-632 `_keycode`
- L635-636 `_record_report`
- L639-645 `_resolve_trace`
- L648-653 `_resolve`
- L656-675 `_resolve_widget`
- L678-681 `_keycap_for`
- L684-687 `_quick_cast_for`
- L690-695 `_popup_of`
- L698-714 `_field_of`
- L717-727 `_orb_for_text`
- L730-735 `_orb_for`
- L738-743 `_settings_widget`
- L746-752 `_tabs_of`
- L755-759 `_point_of`
- L762-768 `_grab_point`
- L771-776 `_vector_of`
- L779-782 `_reachable`
- L785-788 `_container_child`
- L792-796 `_path_of`
- L799-802 `_record_step`
- L805-816 `_shot`
- L819-820 `_scenario_path`
- L823-826 `_script_path`
- L829-834 `_arg_value`
- L837-840 `_resolved_flags`
- L843-861 `_write_manifest`
- L864-868 `_sample_metrics`
- L871-876 `_failed_step_count`
- L879-890 `_finish`

Uses: AccessibilityProfile, AccessibilityTabView, AudioSettings, BattleScene, Card, CardUI, DataLoader, DisplayRevertDialog, GameState, GameplaySettings, GeneralTabView, GraphicsTabView, HotkeySettings, HotkeysTabView, HudTooltipOverlay, MoxieOrbUI, PlaytestActions, PlaytestFlags, PlaytestMetrics, PlaytestRecorder, PlaytestTooltips, ReportsDir, RunSaveStore, SoundTabView, TooltipSettings, UiInteractionDriver, Unit
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://reports/ui-playtest, res://

