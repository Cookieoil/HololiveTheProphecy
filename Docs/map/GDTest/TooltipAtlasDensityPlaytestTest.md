<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/TooltipAtlasDensityPlaytestTest.gd` — `class_name TooltipAtlasDensityPlaytestTest` extends `GdUnitTestSuite`

`115` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the atlas density of the popup the engine builds for a hovered top-bar widget, through the route a player takes: a real pointer at the widget, then the `P…

Constants:
- L16 `SCENE_PATH: String`
- L18 `SEED: int = 424242` — A fixed seed, so the deal behind the tooltip is the same on every run.
- L19 `SETTLE_FRAMES: int = 24`
- L20 `MAX_WAIT_FRAMES: int = 900`
- L23 `TIME_SCALE: float = 8.0` — The intro, the deal and every reaction are animation-driven, and a headless run has no vsync: at the real frame delta a tween would need thousands of frames of…
- L25 `CONSENT_PATH: String = "user://_playtest_consent.json"` — Throwaway consent / mix / display files, so playing the game never overwrites a real answer.
- L26 `AUDIO_PATH: String = "user://_playtest_audio.json"`
- L27 `DISPLAY_DIR: String = "user://_playtest_display"`
- L29 `STAT_PATH: String` — A top-bar stat with a hover tooltip, the widget in the report.

State:
- L31 `_scene: BattleScene`
- L32 `_driver: UiInteractionDriver`

Public API:
- L35-37 `before_test() -> void`
- L40-42 `after_test() -> void`
- L45-61 `test_a_hovered_tooltip_is_held_at_the_window_atlas_density() -> void`

Private:
- L64-79 `_open`
- L84-88 `_dismiss_consent`
- L91-96 `_wait_for_player_action`
- L101-109 `_tooltip_popup`
- L112-114 `_frames`

Uses: AccessibilityProfile, BattleScene, FontOversampling, GameState, TelemetryConsent, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

