<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/HudTooltipOverlayPlaytestTest.gd` — `class_name HudTooltipOverlayPlaytestTest` extends `GdUnitTestSuite`

`368` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L33 `MERGES_TITLE: String = "Merges"`
- L34 `MERGES_BODY: String`
- L35 `SETTINGS_BUTTON_PATH: String`
- L38 `MASTER_TITLE: String = "Master Volume"` — What the Master slider of the Sound page says: the two-line shape a `HudTooltip` widget uses, built by code this time.
- L39 `MASTER_BODY: String = "Drag to set the Master channel."`
- L41 `MUTE_MASTER: String = "Mute Master"` — The one-line shape: every mute button and most tester-palette controls carry it.

State:
- L43 `_scene: BattleScene`
- L44 `_driver: UiInteractionDriver`

Public API:
- L47-49 `before_test() -> void`
- L52-55 `after_test() -> void`
- L60-83 `test_a_hovered_widget_draws_its_slab_on_the_board() -> void` — The whole point of the overlay: the slab is a child of the board's canvas, so nothing resamples it on the way to the screen.
- L88-97 `test_the_engine_tooltip_popup_is_never_built() -> void` — The engine's own tooltip popup must not be built as well, or the player would see two slabs and the soft one would still be there.
- L102-124 `test_moving_to_another_widget_hands_the_slab_over() -> void` — One slab at a time: moving along the bar hands the tooltip to the widget under the pointer instead of leaving the previous one on screen.
- L129-146 `test_leaving_the_bar_closes_the_slab() -> void` — Leaving the bar has to take the tooltip with it: a slab that outlives its hover is a tooltip the cursor no longer owns.
- L153-171 `test_a_settings_slider_gets_its_slab_above_the_window() -> void` — The Settings window builds its own controls in code, and none of them can answer `_get_tooltip()` the way a top-bar `HudTooltip` does - which is exactly the rep…
- L176-193 `test_a_single_line_payload_draws_one_line() -> void` — A payload without a line break is a description only - the shape every mute button wears - so the slab must not demand a title line to lay out.
- L198-221 `test_a_held_button_takes_the_tooltip_away() -> void` — Scrubbing a slider must not drag along the slab that describes it: a held button is a gesture, and the tooltip comes back once the pointer is released over the…
- L328-366 `test_a_held_card_chains_its_keywords_and_projects_its_damage() -> void` — The chained glossary and the projected damage are proven the way a player meets them: a card is picked up and held over an ally, then read back on the frame the…

Private:
- L224-225 `_overlay`
- L229-243 `_open_settings_master_slider`
- L248-257 `_show_sound_page`
- L260-276 `_open`
- L281-285 `_dismiss_consent`
- L288-293 `_wait_for_player_action`
- L296-304 `_texts`
- L308-316 `_engine_popup`
- L319-321 `_frames`

Uses: AccessibilityProfile, AudioSettings, BattleScene, BattleSpeedProfile, CardUI, DamagePreviewBinding, GameState, HudTooltipOverlay, KeywordTooltipStack, SettingsPopup, SkillPreviewFormatter, SoundTabView, TelemetryConsent, UiInteractionDriver, Unit, UnitUI
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

