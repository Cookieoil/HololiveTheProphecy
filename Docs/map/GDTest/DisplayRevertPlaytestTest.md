<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/DisplayRevertPlaytestTest.gd` — `class_name DisplayRevertPlaytestTest` extends `GdUnitTestSuite`

`298` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the display-change countdown and the revert behind it. Fullscreen, the monitor, the resolution and the aspect ratio can each leave a player looking at a b…

Constants:
- L18 `SCENE_PATH: String`
- L19 `SEED: int = 424242`
- L20 `MAX_WAIT_FRAMES: int = 900`
- L21 `SETTLE_FRAMES: int = 24`
- L23 `CONSENT_PATH: String = "user://_revert_consent.json"` — Throwaway consent / mix / bind records, so playing the game never overwrites a real answer.
- L24 `AUDIO_PATH: String = "user://_revert_audio.json"`
- L25 `HOTKEY_PATH: String = "user://_revert_hotkeys.json"`
- L26 `DISPLAY_DIR: String = "user://_revert_display"`
- L29 `LONG_DURATION: float = 3600.0` — An hour of countdown, so the frames a test spends settling cannot expire it: only the test that means to spend it calls advance().
- L30 `TIME_SCALE: float = 8.0`

State:
- L32 `_scene: BattleScene`
- L33 `_driver: UiInteractionDriver`

Public API:
- L36-38 `before_test() -> void`
- L41-48 `after_test() -> void`
- L51-53 `test_the_shipped_countdown_is_fifteen_seconds() -> void`
- L59-88 `test_a_fullscreen_change_covers_the_window_until_a_button_is_clicked() -> void` — The gesture the confirmation exists for: flip fullscreen, and the picture the player is judging is the one they just asked for - so the dialog has to cover the…
- L93-117 `test_keeping_the_new_mode_leaves_the_window_open_and_cancellable() -> void` — Keeping the change is a normal edit from then on: the window stays open and dirty, and Cancel still puts the whole visit back, because the new mode was never a…
- L122-146 `test_an_unanswered_change_reverts_itself_when_the_countdown_runs_out() -> void` — Doing nothing is the third answer, and it is the one a player who cannot see the screen gives: the countdown spends itself and the previous mode comes back on i…
- L152-171 `test_escape_reverts_the_mode_without_closing_the_window() -> void` — Escape is the key a panicking player presses, and it must undo the mode change without also closing the window they were working in - the second half is what Ba…
- L175-190 `test_a_rendering_option_never_asks_for_confirmation() -> void` — VSync cannot hide the window, so it must not interrupt the player with a countdown either.
- L196-212 `test_the_graphics_page_names_the_monitor_it_opens_on() -> void` — The clue a player needs on the page itself: which panel the game opens on. "Monitor (1)" said nothing about that, so each row now names its own size and the pri…

Private:
- L215-233 `_open`
- L236-245 `_open_graphics_page`
- L248-252 `_dismiss_consent`
- L255-261 `_open_options`
- L264-266 `_frames`
- L269-272 `_focused`
- L275-280 `_wait_for_player_action`
- L283-286 `_tab_container`
- L289-297 `_remove_tree`

Uses: AccessibilityProfile, BattleScene, BattleSpeedProfile, CanvasDropdown, DisplayOptionBinding, DisplayRevertDialog, GameState, GraphicsTabView, SettingsPopup, TelemetryConsent, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

