<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/PlaytestRunner.gd` extends `Node`

`900` lines · [back to the map](../../CODEBASE_MAP.md)

> Opens the real battle scene and plays it with real mouse and keyboard input, reporting every step. godot --audio-driver Dummy --position -4000,-4000 --fixed-fps…

Sections: Constants · Private Variables · Lifecycle Methods · Private Methods

Constants:
- L22 `SCENE_PATH: String`
- L24 `TOOLTIP_LAYER_PATH: String = "HudTooltipLayer"` — The layer `HudTooltipOverlay` hangs off, so a step can check it paints above the Settings window.
- L25 `OUTPUT_DIR: String = "res://reports/ui-playtest"`
- L26 `MANIFEST_NAME: String = "manifest.json"`
- L29 `CONSENT_FILE_NAME: String = "_playtest_consent.json"` — Throwaway consent/audio/bind/language files and the run checkpoint: playing the game must never overwrite a real `user://` answer, mix, set of keybinds, languag…
- L30 `AUDIO_FILE_NAME: String = "_playtest_audio.json"`
- L31 `HOTKEY_FILE_NAME: String = "_playtest_hotkeys.json"`
- L32 `CONTROLLER_FILE_NAME: String = "_playtest_controller.json"`
- L33 `LANGUAGE_FILE_NAME: String = "_playtest_language.json"`
- L34 `DISPLAY_DIR_NAME: String = "display"`
- L37 `SEED: int = 424242` — A fixed seed, so the dealt hand, the rolls and the enemy intents agree between runs - a step that fails then fails for the same reason twice.
- L38 `SETTLE_FRAMES: int = 24`
- L39 `MAX_WAIT_FRAMES: int = 600`
- L42 `SLIDER_RATIO: float = 0.35` — Where on the Music slider the pointer is dragged to: far enough to move the value, not so far that it pins at either end.
- L45 `CARD_LIFT: Vector2 = Vector2(640.0, 300.0)` — The point a card is dragged to and released on: board space, where nothing accepts a drop, which is exactly the cancel path.
- L46 `ARG_OUTPUT_DIR: String = "--output-dir"`
- L47 `ARG_SCENARIO: String = "--scenario"`
- L48 `ARG_DUMP: String = "--dump-ui"`
- L50 `ARG_SCREENSHOT: String = "--screenshot"` — Captures the exercised board to `<name>` in the output directory when the run finishes.

State:
- L54 `_output_abs: String = ""`
- L55 `_failures: PackedStringArray = PackedStringArray()`
- L56 `_steps: Array[Dictionary] = []`
- L57 `_scene: BattleScene`
- L58 `_driver: UiInteractionDriver`
- L59 `_shots: PackedStringArray = PackedStringArray()`

Private:
- L63-82 `_ready`
- L86-109 `_open_scene`
- L112-114 `_frames`
- L119-123 `_fresh_scratch_path`
- L126-132 `_wait_for_consent`
- L135-141 `_wait_for_player_action`
- L144-157 `_run_smoke`
- L160-165 `_record`
- L168-170 `_fail`
- L173-177 `_check`
- L180-187 `_step_consent_gate`
- L190-208 `_step_hover_stat`
- L211-219 `_tooltip_overlay`
- L223-238 `_step_settings_tooltip`
- L241-242 `_tooltip_says`
- L245-252 `_tooltip_title`
- L255-263 `_tooltip_popup`
- L266-296 `_step_settings_window`
- L299-366 `_step_display_pages`
- L369-378 `_step_hotkey`
- L381-412 `_step_hotkeys_page`
- L415-427 `_step_cancelled_card_drag`
- L430-446 `_step_card_merge`
- L449-453 `_card_ui`
- L456-464 `_card_ui_for`
- L467-475 `_mergeable_pair`
- L478-489 `_run_dump`
- L492-495 `_dump_rows`
- L498-503 `_blocked_count`
- L506-521 `_run_scenario`
- L524-528 `_answer_consent`
- L531-559 `_run_step`
- L562-571 `_do_target`
- L574-588 `_do_assert`
- L591-604 `_do_drag`
- L607-615 `_do_drag_by`
- L618-627 `_do_scrub`
- L630-642 `_do_tab`
- L645-653 `_do_key`
- L656-660 `_keycode`
- L663-664 `_record_report`
- L667-672 `_resolve`
- L678-697 `_resolve_widget`
- L700-703 `_keycap_for`
- L706-709 `_quick_cast_for`
- L712-717 `_popup_of`
- L720-739 `_field_of`
- L742-752 `_orb_for_text`
- L755-760 `_orb_for`
- L763-768 `_settings_widget`
- L771-777 `_tabs_of`
- L780-784 `_point_of`
- L789-795 `_grab_point`
- L798-803 `_vector_of`
- L806-809 `_reachable`
- L812-815 `_container_child`
- L821-825 `_path_of`
- L828-839 `_shot`
- L842-843 `_scenario_path`
- L847-850 `_script_path`
- L853-858 `_arg_value`
- L861-874 `_write_manifest`
- L877-882 `_failed_step_count`
- L885-895 `_finish`

Uses: AccessibilityProfile, AccessibilityTabView, AudioSettings, BattleScene, Card, CardUI, DisplayRevertDialog, GameState, GameplaySettings, GeneralOptionBinding, GeneralTabView, GraphicsTabView, HotkeySettings, HotkeysTabView, HudTooltipOverlay, InventoryBinding, MoxieOrbUI, PileViewerBinding, PlaytestActions, ReportsDir, RunSaveStore, SoundTabView, UiInteractionDriver, Unit
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://reports/ui-playtest, res://

