<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/HudTooltipOverlayPlaytestTest.gd` — `class_name HudTooltipOverlayPlaytestTest` extends `GdUnitTestSuite`

`200` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks where a hovered top-bar widget's tooltip is drawn, through the route a player takes: a real pointer at the widget, then the slab that hover opened. Godot…

Constants:
- L14 `SCENE_PATH: String`
- L15 `OVERLAY_PATH: String = "HudTooltipLayer/HudTooltipOverlay"`
- L16 `MERGES_PATH: String`
- L17 `WAVE_PATH: String`
- L19 `SEED: int = 424242` — A fixed seed, so the deal behind the tooltip is the same on every run.
- L20 `SETTLE_FRAMES: int = 24`
- L21 `MAX_WAIT_FRAMES: int = 900`
- L24 `TIME_SCALE: float = 8.0` — The intro, the deal and every reaction are animation-driven, and a headless run has no vsync: at the real frame delta a tween would need thousands of frames of…
- L26 `CONSENT_PATH: String = "user://_playtest_consent.json"` — Throwaway consent / mix / display files, so playing the game never overwrites a real answer.
- L27 `AUDIO_PATH: String = "user://_playtest_audio.json"`
- L28 `DISPLAY_DIR: String = "user://_playtest_display"`
- L30 `OFF_BAR: Vector2 = Vector2(640.0, 400.0)` — Board space with no widget under it, so leaving a stat is the only thing the move does.
- L31 `MERGES_TITLE: String = "Merges"`
- L32 `MERGES_BODY: String`

State:
- L34 `_scene: BattleScene`
- L35 `_driver: UiInteractionDriver`

Public API:
- L38-40 `before_test() -> void`
- L43-45 `after_test() -> void`
- L50-73 `test_a_hovered_widget_draws_its_slab_on_the_board() -> void` — The whole point of the overlay: the slab is a child of the board's canvas, so nothing resamples it on the way to the screen.
- L78-87 `test_the_engine_tooltip_popup_is_never_built() -> void` — The engine's own tooltip popup must not be built as well, or the player would see two slabs and the soft one would still be there.
- L92-114 `test_moving_to_another_widget_hands_the_slab_over() -> void` — One slab at a time: moving along the bar hands the tooltip to the widget under the pointer instead of leaving the previous one on screen.
- L119-136 `test_leaving_the_bar_closes_the_slab() -> void` — Leaving the bar has to take the tooltip with it: a slab that outlives its hover is a tooltip the cursor no longer owns.

Private:
- L139-154 `_open`
- L159-163 `_dismiss_consent`
- L166-171 `_wait_for_player_action`
- L174-182 `_texts`
- L186-194 `_engine_popup`
- L197-199 `_frames`

Uses: AccessibilityProfile, BattleScene, GameState, HudTooltipOverlay, TelemetryConsent, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

