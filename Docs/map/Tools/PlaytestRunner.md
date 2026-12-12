<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/PlaytestRunner.gd` extends `Node`

`898` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L89-115 `_open_scene`
- L118-120 `_frames`
- L124-127 `_settle_after`
- L132-136 `_fresh_scratch_path`
- L139-145 `_wait_for_consent`
- L148-154 `_wait_for_player_action`
- L157-170 `_run_smoke`
- L173-178 `_record`
- L181-183 `_fail`
- L186-190 `_check`
- L193-200 `_step_consent_gate`
- L203-222 `_step_hover_stat`
- L226-242 `_step_settings_tooltip`
- L245-275 `_step_settings_window`
- L278-345 `_step_display_pages`
- L348-357 `_step_hotkey`
- L360-391 `_step_hotkeys_page`
- L394-406 `_step_cancelled_card_drag`
- L409-425 `_step_card_merge`
- L428-432 `_card_ui`
- L435-443 `_card_ui_for`
- L446-454 `_mergeable_pair`
- L457-468 `_run_dump`
- L471-474 `_dump_rows`
- L477-482 `_blocked_count`
- L485-504 `_run_scenario`
- L507-511 `_answer_consent`
- L514-544 `_run_step`
- L547-556 `_do_target`
- L559-573 `_do_assert`
- L576-589 `_do_drag`
- L592-600 `_do_drag_by`
- L603-612 `_do_scrub`
- L615-627 `_do_tab`
- L630-638 `_do_key`
- L641-645 `_keycode`
- L648-649 `_record_report`
- L652-658 `_resolve_trace`
- L661-666 `_resolve`
- L672-691 `_resolve_widget`
- L694-697 `_keycap_for`
- L700-703 `_quick_cast_for`
- L706-711 `_popup_of`
- L714-733 `_field_of`
- L736-746 `_orb_for_text`
- L749-754 `_orb_for`
- L757-762 `_settings_widget`
- L765-771 `_tabs_of`
- L774-778 `_point_of`
- L783-789 `_grab_point`
- L792-797 `_vector_of`
- L800-803 `_reachable`
- L806-809 `_container_child`
- L815-819 `_path_of`
- L822-825 `_record_step`
- L828-839 `_shot`
- L842-843 `_scenario_path`
- L846-849 `_script_path`
- L852-857 `_arg_value`
- L860-875 `_write_manifest`
- L878-883 `_failed_step_count`
- L886-896 `_finish`

Uses: AccessibilityProfile, AccessibilityTabView, AudioSettings, BattleScene, BattleStage, Card, CardUI, DisplayRevertDialog, GameState, GameplaySettings, GeneralOptionBinding, GeneralTabView, GraphicsTabView, HotkeySettings, HotkeysTabView, HudTooltipOverlay, InventoryBinding, MoxieOrbUI, PileViewerBinding, PlaytestActions, PlaytestFlags, PlaytestRecorder, PlaytestTooltips, ReportsDir, RunSaveStore, SoundTabView, UiInteractionDriver, Unit
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://reports/ui-playtest, res://

