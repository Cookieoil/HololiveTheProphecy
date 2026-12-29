<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/PlaytestRunner.gd` extends `Node`

`894` lines · [back to the map](../../CODEBASE_MAP.md)

> Opens the real battle scene and drives it with real mouse and keyboard input. godot --audio-driver Dummy --position -4000,-4000 --fixed-fps 60 --path . res://To…

Sections: Constants · Private Variables · Lifecycle Methods · Private Methods

Constants:
- L10 `SCENE_PATH: String`
- L12 `TOOLTIP_LAYER_PATH: String = "HudTooltipLayer"` — The layer `HudTooltipOverlay` hangs off, so a step can check it paints above the Settings window.
- L13 `OUTPUT_DIR: String = "res://reports/ui-playtest"`
- L14 `MANIFEST_NAME: String = "manifest.json"`
- L17 `CONSENT_FILE_NAME: String = "_playtest_consent.json"` — Throwaway consent/audio/bind/language files and the run checkpoint: playing the game must never overwrite a real `user://` answer, mix, set of keybinds, languag…
- L18 `AUDIO_FILE_NAME: String = "_playtest_audio.json"`
- L19 `HOTKEY_FILE_NAME: String = "_playtest_hotkeys.json"`
- L20 `CONTROLLER_FILE_NAME: String = "_playtest_controller.json"`
- L21 `LANGUAGE_FILE_NAME: String = "_playtest_language.json"`
- L22 `DISPLAY_DIR_NAME: String = "display"`
- L25 `SEED: int = 424242` — A fixed seed, so the dealt hand, the rolls and the enemy intents agree between runs - a step that fails then fails for the same reason twice.
- L26 `SETTLE_FRAMES: int = 24`
- L27 `MAX_WAIT_FRAMES: int = 600`
- L30 `SLIDER_RATIO: float = 0.35` — Where on the Music slider the pointer is dragged to: far enough to move the value, not so far that it pins at either end.
- L33 `CARD_LIFT: Vector2 = Vector2(640.0, 300.0)` — The point a card is dragged to and released on: board space, where nothing accepts a drop, which is exactly the cancel path.
- L34 `ARG_OUTPUT_DIR: String = "--output-dir"`
- L35 `ARG_SCENARIO: String = "--scenario"`
- L36 `ARG_DUMP: String = "--dump-ui"`
- L38 `ARG_SCREENSHOT: String = "--screenshot"` — Captures the exercised board to `<name>` in the output directory when the run finishes.
- L42 `FORCED_FLAGS: Dictionary = {}` — Flags a step needs whatever canary bucket the run's seed lands in. Empty because every flag the smoke pass and Tools/scenarios/ reach has graduated to a full ro…

State:
- L46 `_output_abs: String = ""`
- L47 `_failures: PackedStringArray = PackedStringArray()`
- L48 `_steps: Array[Dictionary] = []`
- L49 `_scene: BattleScene`
- L50 `_driver: UiInteractionDriver`
- L51 `_shots: PackedStringArray = PackedStringArray()`
- L52 `_recorder: PlaytestRecorder`
- L53 `_record_follows: bool = false`
- L54 `_metrics: Dictionary[String, float] = {}`
- L55 `_breached_budgets: Array[String] = []`

Private:
- L59-79 `_ready`
- L83-108 `_open_scene`
- L111-113 `_frames`
- L116-119 `_settle_after`
- L122-126 `_fresh_scratch_path`
- L129-135 `_wait_for_consent`
- L138-144 `_wait_for_player_action`
- L147-160 `_run_smoke`
- L163-168 `_record`
- L171-173 `_fail`
- L176-180 `_check`
- L183-190 `_step_consent_gate`
- L193-212 `_step_hover_stat`
- L216-232 `_step_settings_tooltip`
- L235-265 `_step_settings_window`
- L268-335 `_step_display_pages`
- L338-347 `_step_hotkey`
- L350-381 `_step_hotkeys_page`
- L384-396 `_step_cancelled_card_drag`
- L399-415 `_step_card_merge`
- L418-422 `_card_ui`
- L425-433 `_card_ui_for`
- L436-444 `_mergeable_pair`
- L447-458 `_run_dump`
- L461-464 `_dump_rows`
- L467-472 `_blocked_count`
- L475-494 `_run_scenario`
- L497-501 `_answer_consent`
- L504-536 `_run_step`
- L539-548 `_do_target`
- L551-562 `_do_assert`
- L565-578 `_do_drag`
- L581-589 `_do_drag_by`
- L592-601 `_do_scrub`
- L604-616 `_do_tab`
- L619-627 `_do_key`
- L630-634 `_keycode`
- L637-638 `_record_report`
- L641-647 `_resolve_trace`
- L650-655 `_resolve`
- L658-677 `_resolve_widget`
- L680-683 `_keycap_for`
- L686-689 `_quick_cast_for`
- L692-697 `_popup_of`
- L700-716 `_field_of`
- L719-729 `_orb_for_text`
- L732-737 `_orb_for`
- L740-745 `_settings_widget`
- L748-754 `_tabs_of`
- L757-761 `_point_of`
- L764-770 `_grab_point`
- L773-778 `_vector_of`
- L781-784 `_reachable`
- L787-790 `_container_child`
- L794-798 `_path_of`
- L801-804 `_record_step`
- L807-818 `_shot`
- L821-822 `_scenario_path`
- L825-828 `_script_path`
- L831-836 `_arg_value`
- L839-842 `_resolved_flags`
- L845-863 `_write_manifest`
- L866-870 `_sample_metrics`
- L873-878 `_failed_step_count`
- L881-892 `_finish`

Uses: AccessibilityProfile, AccessibilityTabView, AudioSettings, BattleScene, Card, CardUI, DataLoader, DisplayRevertDialog, GameState, GameplaySettings, GeneralTabView, GraphicsTabView, HotkeySettings, HotkeysTabView, HudTooltipOverlay, MoxieOrbUI, PlaytestActions, PlaytestFlags, PlaytestMetrics, PlaytestRecorder, PlaytestTooltips, ReportsDir, RunSaveStore, SoundTabView, UiInteractionDriver, Unit
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://reports/ui-playtest, res://

