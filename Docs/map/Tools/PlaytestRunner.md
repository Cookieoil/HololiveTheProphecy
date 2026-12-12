<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/PlaytestRunner.gd` extends `Node`

`897` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L64-85 `_ready`
- L89-112 `_open_scene`
- L115-117 `_frames`
- L121-124 `_settle_after`
- L129-133 `_fresh_scratch_path`
- L136-142 `_wait_for_consent`
- L145-151 `_wait_for_player_action`
- L154-167 `_run_smoke`
- L170-175 `_record`
- L178-180 `_fail`
- L183-187 `_check`
- L190-197 `_step_consent_gate`
- L200-219 `_step_hover_stat`
- L223-239 `_step_settings_tooltip`
- L242-272 `_step_settings_window`
- L275-342 `_step_display_pages`
- L345-354 `_step_hotkey`
- L357-388 `_step_hotkeys_page`
- L391-403 `_step_cancelled_card_drag`
- L406-422 `_step_card_merge`
- L425-429 `_card_ui`
- L432-440 `_card_ui_for`
- L443-451 `_mergeable_pair`
- L454-465 `_run_dump`
- L468-471 `_dump_rows`
- L474-479 `_blocked_count`
- L482-501 `_run_scenario`
- L504-508 `_answer_consent`
- L511-541 `_run_step`
- L544-553 `_do_target`
- L556-570 `_do_assert`
- L573-586 `_do_drag`
- L589-597 `_do_drag_by`
- L600-609 `_do_scrub`
- L612-624 `_do_tab`
- L627-635 `_do_key`
- L638-642 `_keycode`
- L645-646 `_record_report`
- L649-655 `_resolve_trace`
- L658-663 `_resolve`
- L669-688 `_resolve_widget`
- L691-694 `_keycap_for`
- L697-700 `_quick_cast_for`
- L703-708 `_popup_of`
- L711-730 `_field_of`
- L733-743 `_orb_for_text`
- L746-751 `_orb_for`
- L754-759 `_settings_widget`
- L762-768 `_tabs_of`
- L771-775 `_point_of`
- L780-786 `_grab_point`
- L789-794 `_vector_of`
- L797-800 `_reachable`
- L803-806 `_container_child`
- L812-816 `_path_of`
- L819-822 `_record_step`
- L825-836 `_shot`
- L839-840 `_scenario_path`
- L843-846 `_script_path`
- L849-854 `_arg_value`
- L857-871 `_write_manifest`
- L874-879 `_failed_step_count`
- L882-892 `_finish`

Uses: AccessibilityProfile, AccessibilityTabView, AudioSettings, BattleScene, Card, CardUI, DisplayRevertDialog, GameState, GameplaySettings, GeneralOptionBinding, GeneralTabView, GraphicsTabView, HotkeySettings, HotkeysTabView, HudTooltipOverlay, InventoryBinding, MoxieOrbUI, PileViewerBinding, PlaytestActions, PlaytestRecorder, PlaytestTooltips, ReportsDir, RunSaveStore, SoundTabView, UiInteractionDriver, Unit
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://reports/ui-playtest, res://

