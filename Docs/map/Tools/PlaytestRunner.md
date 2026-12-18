<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/PlaytestRunner.gd` extends `Node`

`893` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L53 `FORCED_FLAGS: Dictionary = {}` — Flags a step needs whatever canary bucket the run's seed lands in. Empty because every flag the smoke pass and Tools/scenarios/ reach has graduated to a full ro…

State:
- L57 `_output_abs: String = ""`
- L58 `_failures: PackedStringArray = PackedStringArray()`
- L59 `_steps: Array[Dictionary] = []`
- L60 `_scene: BattleScene`
- L61 `_driver: UiInteractionDriver`
- L62 `_shots: PackedStringArray = PackedStringArray()`
- L63 `_recorder: PlaytestRecorder`
- L64 `_record_follows: bool = false`

Private:
- L68-88 `_ready`
- L92-117 `_open_scene`
- L120-122 `_frames`
- L125-128 `_settle_after`
- L131-135 `_fresh_scratch_path`
- L138-144 `_wait_for_consent`
- L147-153 `_wait_for_player_action`
- L156-169 `_run_smoke`
- L172-177 `_record`
- L180-182 `_fail`
- L185-189 `_check`
- L192-199 `_step_consent_gate`
- L202-221 `_step_hover_stat`
- L225-241 `_step_settings_tooltip`
- L244-274 `_step_settings_window`
- L277-344 `_step_display_pages`
- L347-356 `_step_hotkey`
- L359-390 `_step_hotkeys_page`
- L393-405 `_step_cancelled_card_drag`
- L408-424 `_step_card_merge`
- L427-431 `_card_ui`
- L434-442 `_card_ui_for`
- L445-453 `_mergeable_pair`
- L456-467 `_run_dump`
- L470-473 `_dump_rows`
- L476-481 `_blocked_count`
- L484-503 `_run_scenario`
- L506-510 `_answer_consent`
- L513-545 `_run_step`
- L548-557 `_do_target`
- L560-571 `_do_assert`
- L574-587 `_do_drag`
- L590-598 `_do_drag_by`
- L601-610 `_do_scrub`
- L613-625 `_do_tab`
- L628-636 `_do_key`
- L639-643 `_keycode`
- L646-647 `_record_report`
- L650-656 `_resolve_trace`
- L659-664 `_resolve`
- L667-686 `_resolve_widget`
- L689-692 `_keycap_for`
- L695-698 `_quick_cast_for`
- L701-706 `_popup_of`
- L709-725 `_field_of`
- L728-738 `_orb_for_text`
- L741-746 `_orb_for`
- L749-754 `_settings_widget`
- L757-763 `_tabs_of`
- L766-770 `_point_of`
- L773-779 `_grab_point`
- L782-787 `_vector_of`
- L790-793 `_reachable`
- L796-799 `_container_child`
- L803-807 `_path_of`
- L810-813 `_record_step`
- L816-827 `_shot`
- L830-831 `_scenario_path`
- L834-837 `_script_path`
- L840-845 `_arg_value`
- L848-851 `_resolved_flags`
- L854-870 `_write_manifest`
- L873-878 `_failed_step_count`
- L881-891 `_finish`

Uses: AccessibilityProfile, AccessibilityTabView, AudioSettings, BattleScene, Card, CardUI, DataLoader, DisplayRevertDialog, GameState, GameplaySettings, GeneralTabView, GraphicsTabView, HotkeySettings, HotkeysTabView, HudTooltipOverlay, MoxieOrbUI, PlaytestActions, PlaytestFlags, PlaytestRecorder, PlaytestTooltips, ReportsDir, RunSaveStore, SoundTabView, UiInteractionDriver, Unit
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://reports/ui-playtest, res://

