<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/HudTooltipOverlayPlaytestTest.gd` — `class_name HudTooltipOverlayPlaytestTest` extends `GdUnitTestSuite`

`566` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L46-50 `after_test() -> void`
- L55-78 `test_a_hovered_widget_draws_its_slab_on_the_board() -> void` — The whole point of the overlay: the slab is a child of the board's canvas, so nothing resamples it on the way to the screen.
- L83-92 `test_the_engine_tooltip_popup_is_never_built() -> void` — The engine's own tooltip popup must not be built as well, or the player would see two slabs and the soft one would still be there.
- L97-119 `test_moving_to_another_widget_hands_the_slab_over() -> void` — One slab at a time: moving along the bar hands the tooltip to the widget under the pointer instead of leaving the previous one on screen.
- L124-141 `test_leaving_the_bar_closes_the_slab() -> void` — Leaving the bar has to take the tooltip with it: a slab that outlives its hover is a tooltip the cursor no longer owns.
- L147-167 `test_a_settings_row_reads_its_help_in_the_description_strip() -> void` — The Settings window no longer pops a floating slab over its own rows: a hover writes the control's help into the window's description strip instead, and the ove…
- L172-187 `test_the_flag_off_restores_the_settings_row_slab() -> void` — The kill switch is the control path: with the tooltip_comfort flag off a settings row opens the board's floating slab again and the description strip stays empt…
- L192-214 `test_the_flag_off_overrides_a_stored_relaxed_minimal_record() -> void` — The kill switch also overrides a saved Relaxed + Minimal record: the control run keeps the instant slab, every hint and the board slab for settings rows, and hi…
- L219-240 `test_a_slab_waits_out_the_dwell_and_a_short_pass_never_opens_it() -> void` — A quiet tooltip earns its slab: a pointer that only crosses a widget never opens it, and a pointer that rests opens it only once the stop has elapsed.
- L245-279 `test_an_open_slab_refreshes_its_text_without_blinking() -> void` — An open slab follows its anchor: a changed tooltip_text reads at once, and a warm hand-off onto a neighbouring stat keeps the slab opaque and names the new anch…
- L284-313 `test_minimal_mode_keeps_a_plain_stat_shut_and_an_essential_tip_open() -> void` — Minimal mode keeps only the tooltips that explain hidden state: a plain top-bar stat stays silent however long the pointer rests, and a hidden-state tip still o…
- L319-339 `test_a_single_line_payload_draws_one_line() -> void` — A payload without a line break is a description only, so the slab must not demand a title line to lay out. Driven through a bare control on the overlay's own la…
- L344-365 `test_a_held_button_takes_the_tooltip_away() -> void` — A held pointer must take the slab away: it is a gesture, and the tip comes back once the button is released over the same widget.
- L372-394 `test_escape_closes_the_slab_and_the_same_hover_stays_quiet() -> void` — Escape is a player's way out of a slab, and the hover it dismissed has to stay quiet until the pointer leaves it: a slab that re-opens on the next dwell is the…
- L401-420 `test_reading_an_open_slab_keeps_the_exit_grace_armed() -> void` — Reading an open slab leaves its exit grace armed. The grace is the window in which crossing a one-pixel gutter between two widgets must not flash the slab shut,…
- L534-564 `test_a_held_card_chains_no_keyword_slab_until_one_is_asked_for() -> void` — The glossary slab is a board surface too: a card held over an ally opens the callout on the same window as the board, and nothing is listed beside it until the…

Private:
- L423-424 `_overlay`
- L427-444 `_open_settings_master_slider`
- L447-456 `_show_sound_page`
- L459-476 `_open`
- L479-483 `_dismiss_consent`
- L486-491 `_wait_for_player_action`
- L494-502 `_texts`
- L506-514 `_engine_popup`
- L517-519 `_frames`
- L523-527 `_rest_game_time`

Uses: AccessibilityProfile, AudioSettings, BattleScene, BattleSpeedProfile, CardUI, GameState, GeneralOptionBinding, GeneralTabView, HudTooltipOverlay, KeywordTooltipStack, SettingsPopup, SkillPreviewFormatter, SkillTooltipPopup, SoundTabView, TelemetryConsent, TooltipProfile, TooltipSettings, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

