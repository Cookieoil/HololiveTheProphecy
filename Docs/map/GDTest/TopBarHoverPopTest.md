<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/TopBarHoverPopTest.gd` — `class_name TopBarHoverPopTest` extends `GdUnitTestSuite`

`327` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the top bar's one hover language: the four items that do something (the Deck and Discard stats, the Inventory icon and the Menu icon) pop with the Moxie o…

Constants:
- L8 `SCENE_PATH: String`
- L9 `MAX_WAIT_FRAMES: int = 900`
- L10 `SETTLE_FRAMES: int = 24`
- L12 `TIME_SCALE: float = 8.0` — The chrome intro and every reaction are animation-driven, and a headless run has no vsync.
- L13 `OFF_POINTER: Vector2 = Vector2(4.0, 4.0)`
- L15 `CONSENT_PATH: String = "user://_top_bar_pop_consent.json"` — Throwaway consent file, so a gate run never overwrites a real answer.
- L17 `STAT_GROUPS: Array[String] = ["CenterGroup", "LeftGroup"]` — The counted stats sit either side of the bar's centre; the two icon buttons sit right.
- L18 `RIGHT_GROUP: String = "HUD/TopBar/Margin/HBox/RightGroup/%s"`
- L19 `READ_ONLY_STATS: Array[String]`
- L21 `TINT: Color = Color(1.25, 1.25, 1.25, 1.0)` — The neutral hover lift the stats and icon buttons wear.

State:
- L23 `_scene: BattleScene`
- L24 `_driver: UiInteractionDriver`

Public API:
- L27-30 `before_test() -> void`
- L33-38 `after_test() -> void`
- L122-135 `test_the_pop_curve_snaps_most_of_the_growth_then_glides() -> void` — The curve lands the snap share at the end of phase 1, then creeps up to 1.0 without ever overshooting: that front-loaded shape is what makes the orb and the top…
- L140-159 `test_the_icon_tween_snaps_then_glides_to_the_hover_scale() -> void` — The tween wraps the same two phases: at the end of phase 1 the widget sits at the snap share, and the glide carries it to the full hover scale.
- L165-185 `test_an_instant_refresh_keeps_a_lit_widget_popped() -> void` — A refresh that lands while the pointer never moved must keep a lit widget up: an instant refresh jumps to the end state it was asked for, and reduced motion alo…
- L190-228 `test_a_lit_widget_only_keeps_growing() -> void` — A widget already up the curve is never walked back down it: a second lit call on a popped widget only tints, and one caught at the snap scale glides on from the…
- L233-250 `test_hovering_the_pile_stats_pops_them_and_leaving_settles_them_back() -> void` — Hovering a stat with a real pointer pops it up to the shared hover scale and tints it; leaving settles it back to its resting scale, so the two widgets share on…
- L254-271 `test_hovering_the_icon_buttons_pops_them_and_leaving_settles_them_back() -> void` — The two icon buttons answer the pointer the same way the stats do: pop, tint, settle back.
- L276-288 `test_the_read_only_stat_counters_stay_flat_on_hover() -> void` — The four counted stats only describe the turn: nothing to open, so the pointer must leave them exactly as it found them instead of promising a click.
- L292-310 `test_a_reduced_motion_player_keeps_the_top_bar_still() -> void` — A reduced-motion player keeps the top bar still and still reads the hover in the tint.
- L315-325 `test_clicking_a_popped_widget_keeps_it_popped() -> void` — Clicking a popped stat or icon opens its panel and leaves the widget at full scale: the pointer leaving it for the panel it just opened may not dip it back down…

Private:
- L42-62 `_open`
- L65-67 `_frames`
- L70-75 `_wait_for_turn`
- L78-85 `_stat`
- L88-89 `_icon_button`
- L92-97 `_icon`
- L101-117 `_click_keeps_it_popped`

Uses: AccessibilityProfile, BattleScene, BattleSpeedProfile, GameState, HoverPopCurve, InventoryBinding, PileViewerBinding, TelemetryConsent, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

