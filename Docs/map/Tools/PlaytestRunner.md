<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/PlaytestRunner.gd` extends `Node`

`899` lines · [back to the map](../../CODEBASE_MAP.md)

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

Private:
- L62-81 `_ready`
- L85-108 `_open_scene`
- L111-113 `_frames`
- L118-122 `_fresh_scratch_path`
- L125-131 `_wait_for_consent`
- L134-140 `_wait_for_player_action`
- L143-156 `_run_smoke`
- L159-164 `_record`
- L167-169 `_fail`
- L172-176 `_check`
- L179-186 `_step_consent_gate`
- L189-207 `_step_hover_stat`
- L210-218 `_tooltip_overlay`
- L222-237 `_step_settings_tooltip`
- L240-241 `_tooltip_says`
- L244-251 `_tooltip_title`
- L254-262 `_tooltip_popup`
- L265-295 `_step_settings_window`
- L298-365 `_step_display_pages`
- L368-377 `_step_hotkey`
- L380-411 `_step_hotkeys_page`
- L414-426 `_step_cancelled_card_drag`
- L429-445 `_step_card_merge`
- L448-452 `_card_ui`
- L455-463 `_card_ui_for`
- L466-474 `_mergeable_pair`
- L477-488 `_run_dump`
- L491-494 `_dump_rows`
- L497-502 `_blocked_count`
- L505-520 `_run_scenario`
- L523-527 `_answer_consent`
- L530-558 `_run_step`
- L561-570 `_do_target`
- L573-587 `_do_assert`
- L590-603 `_do_drag`
- L606-614 `_do_drag_by`
- L617-626 `_do_scrub`
- L629-641 `_do_tab`
- L644-652 `_do_key`
- L655-659 `_keycode`
- L662-663 `_record_report`
- L666-671 `_resolve`
- L677-696 `_resolve_widget`
- L699-702 `_keycap_for`
- L705-708 `_quick_cast_for`
- L711-716 `_popup_of`
- L719-738 `_field_of`
- L741-751 `_orb_for_text`
- L754-759 `_orb_for`
- L762-767 `_settings_widget`
- L770-776 `_tabs_of`
- L779-783 `_point_of`
- L788-794 `_grab_point`
- L797-802 `_vector_of`
- L805-808 `_reachable`
- L811-814 `_container_child`
- L820-824 `_path_of`
- L827-838 `_shot`
- L841-842 `_scenario_path`
- L846-849 `_script_path`
- L852-857 `_arg_value`
- L860-873 `_write_manifest`
- L876-881 `_failed_step_count`
- L884-894 `_finish`

Uses: AccessibilityProfile, AccessibilityTabView, AudioSettings, BattleScene, Card, CardUI, DisplayRevertDialog, GameState, GameplaySettings, GeneralOptionBinding, GeneralTabView, GraphicsTabView, HotkeySettings, HotkeysTabView, HudTooltipOverlay, InventoryBinding, MoxieOrbUI, PileViewerBinding, PlaytestActions, ReportsDir, RunSaveStore, SoundTabView, UiInteractionDriver, Unit
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://reports/ui-playtest, res://

