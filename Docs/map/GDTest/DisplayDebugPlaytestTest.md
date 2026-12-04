<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/DisplayDebugPlaytestTest.gd` — `class_name DisplayDebugPlaytestTest` extends `GdUnitTestSuite`

`292` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the tester's own route to a vertical-monitor reproduction. The point of the Screen tab's display tools is that somebody with a second, differently shaped…
- L35 `class SpyBackend extends DisplayWindowBackend` (members are not indexed)

Constants:
- L16 `SCENE_PATH: String`
- L17 `SEED: int = 424242`
- L18 `MAX_WAIT_FRAMES: int = 900`
- L19 `SETTLE_FRAMES: int = 24`
- L21 `CONSENT_PATH: String = "user://_display_debug_consent.json"` — Throwaway records, so a playtest never overwrites a real answer on the machine running it.
- L22 `AUDIO_PATH: String = "user://_display_debug_audio.json"`
- L23 `DISPLAY_DIR: String = "user://_display_debug_display"`
- L24 `TIME_SCALE: float = 8.0`

State:
- L26 `_scene: BattleScene`
- L27 `_driver: UiInteractionDriver`
- L28 `_window_size: Vector2i = Vector2i.ZERO`
- L29 `_window_position: Vector2i = Vector2i.ZERO`

Public API:
- L86-90 `before_test() -> void`
- L93-104 `after_test() -> void`
- L110-125 `test_the_screen_tab_reports_the_monitor_the_window_is_on() -> void` — The readout has to describe the display the game is on, because it is the thing a tester reads to tell a small soft picture from a wrong one.
- L132-159 `test_the_density_row_forces_the_factor_and_returns_to_the_policy() -> void` — The density row is the tester's own comparison - two atlases on one surface - and it sits at the bottom of the Screen tab, so a collapsed hit box or a popup foo…
- L166-189 `test_the_portrait_tool_asks_for_a_screen_shaped_window_and_a_reset() -> void` — The reproduction: the click reaches the tool and the window is asked to become screen-shaped, which is what gives the canvas the sub-1.0 scale a vertical monito…
- L194-202 `test_the_display_tools_are_not_gated_by_the_turn_loop() -> void` — Every display tool must stay usable while the board is still animating: the moment somebody wants to look at a monitor hop is not the moment the turn loop happe…

Private:
- L205-220 `_open`
- L223-227 `_dismiss_consent`
- L230-244 `_open_screen_tab`
- L247-249 `_frames`
- L253-258 `_canvas_scale`
- L263-268 `_oversampling_button`
- L271-276 `_wait_for_player_action`
- L279-282 `_tab_container`
- L285-291 `_remove_tree`

Uses: AccessibilityProfile, BattleScene, BattleSpeedProfile, DebugMenuPopup, DisplayOptionBinding, DisplayWindowBackend, FontOversampling, GameState, TelemetryConsent, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

