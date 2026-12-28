<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/HudTooltipOverlayPlaytestTest.gd` — `class_name HudTooltipOverlayPlaytestTest` extends `GdUnitTestSuite`

`354` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks where a hovered top-bar widget's tooltip is drawn, through the route a player takes: a real pointer at the widget, then the slab that hover opened. Godot…

Constants:
- L14 `SCENE_PATH: String`
- L15 `OVERLAY_PATH: String = "HudTooltipLayer/HudTooltipOverlay"`
- L17 `OVERLAY_LAYER_PATH: String = "HudTooltipLayer"` — The layer the overlay hangs off, read by path: a child must not walk up to its own parent.
- L18 `MERGES_PATH: String`
- L19 `WAVE_PATH: String`
- L21 `SEED: int = 424242` — A fixed seed, so the deal behind the tooltip is the same on every run.
- L22 `SETTLE_FRAMES: int = 24`
- L23 `MAX_WAIT_FRAMES: int = 900`
- L26 `TIME_SCALE: float = 8.0` — The intro, the deal and every reaction are animation-driven, and a headless run has no vsync: at the real frame delta a tween would need thousands of frames of…
- L28 `CONSENT_PATH: String = "user://_playtest_consent.json"` — Throwaway consent / mix / display files, so playing the game never overwrites a real answer.
- L29 `AUDIO_PATH: String = "user://_playtest_audio.json"`
- L30 `DISPLAY_DIR: String = "user://_playtest_display"`
- L32 `OFF_BAR: Vector2 = Vector2(640.0, 400.0)` — Board space with no widget under it, so leaving a stat is the only thing the move does.
- L33 `SETTINGS_BUTTON_PATH: String`
- L35 `MUTE_MASTER: String = "Mute Master"` — The one-line shape: every mute button and most tester-palette controls carry it.

State:
- L37 `_scene: BattleScene`
- L38 `_driver: UiInteractionDriver`

Public API:
- L41-43 `before_test() -> void`
- L46-49 `after_test() -> void`
- L54-77 `test_a_hovered_widget_draws_its_slab_on_the_board() -> void` — The whole point of the overlay: the slab is a child of the board's canvas, so nothing resamples it on the way to the screen.
- L82-91 `test_the_engine_tooltip_popup_is_never_built() -> void` — The engine's own tooltip popup must not be built as well, or the player would see two slabs and the soft one would still be there.
- L96-118 `test_moving_to_another_widget_hands_the_slab_over() -> void` — One slab at a time: moving along the bar hands the tooltip to the widget under the pointer instead of leaving the previous one on screen.
- L123-140 `test_leaving_the_bar_closes_the_slab() -> void` — Leaving the bar has to take the tooltip with it: a slab that outlives its hover is a tooltip the cursor no longer owns.
- L147-167 `test_a_settings_slider_gets_its_slab_above_the_window() -> void` — The Settings window builds its own controls in code, and none of them can answer `_get_tooltip()` the way a top-bar `HudTooltip` does - which is exactly the rep…
- L172-189 `test_a_single_line_payload_draws_one_line() -> void` — A payload without a line break is a description only - the shape every mute button wears - so the slab must not demand a title line to lay out.
- L194-216 `test_a_held_button_takes_the_tooltip_away() -> void` — Scrubbing a slider must not drag along the slab that describes it: a held button is a gesture, and the tooltip comes back once the pointer is released over the…
- L322-352 `test_a_held_card_chains_no_keyword_slab_until_one_is_asked_for() -> void` — The glossary slab is a board surface too: a card held over an ally opens the callout on the same window as the board, and nothing is listed beside it until the…

Private:
- L219-220 `_overlay`
- L223-240 `_open_settings_master_slider`
- L243-252 `_show_sound_page`
- L255-272 `_open`
- L275-279 `_dismiss_consent`
- L282-287 `_wait_for_player_action`
- L290-298 `_texts`
- L302-310 `_engine_popup`
- L313-315 `_frames`

Uses: AccessibilityProfile, AudioSettings, BattleScene, BattleSpeedProfile, CardUI, GameState, HudTooltipOverlay, KeywordTooltipStack, SettingsPopup, SkillPreviewFormatter, SkillTooltipPopup, SoundTabView, TelemetryConsent, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

