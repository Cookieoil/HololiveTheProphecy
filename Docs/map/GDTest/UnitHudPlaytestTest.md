<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/UnitHudPlaytestTest.gd` — `class_name UnitHudPlaytestTest` extends `GdUnitTestSuite`

`223` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the status badge through the route a player takes: a real pointer on the badge opens the `HudTooltip` slab with the status's name and definition, and the…

Constants:
- L11 `SCENE_PATH: String`
- L12 `OVERLAY_PATH: String = "HudTooltipLayer/HudTooltipOverlay"`
- L14 `SEED: int = 424242` — A fixed seed, so the deal behind the badge is the same on every run.
- L15 `SETTLE_FRAMES: int = 24`
- L16 `MAX_WAIT_FRAMES: int = 900`
- L19 `TIME_SCALE: float = 8.0` — The intro, the deal and every reaction are animation-driven, and a headless run has no vsync: at the real frame delta a tween would need thousands of frames of…
- L21 `CONSENT_PATH: String = "user://_unit_hud_consent.json"` — Throwaway consent / mix / display files, so playing the game never overwrites a real answer.
- L22 `AUDIO_PATH: String = "user://_unit_hud_audio.json"`
- L23 `DISPLAY_DIR: String = "user://_unit_hud_display"`
- L24 `GLOOM_TITLE: String = "Gloom ×120"`
- L25 `GLOOM_BODY: String`
- L26 `REGENERATION_TITLE: String = "Regeneration (2 round(s))"`

State:
- L28 `_scene: BattleScene`
- L29 `_driver: UiInteractionDriver`

Public API:
- L32-35 `before_test() -> void`
- L38-41 `after_test() -> void`
- L44-75 `test_a_status_badge_explains_itself_on_hover() -> void`
- L78-98 `test_clicking_a_badge_still_picks_its_unit() -> void`
- L104-140 `test_overflowing_overhead_content_leaves_both_rows_pinned() -> void` — Overhead content past the reserved slot (a second badge row or a two-line wrapped intent) must grow upward in the shipped battle scene, leaving the health bar a…

Private:
- L143-147 `_show_manual_statuses`
- L150-156 `_badges`
- L159-164 `_first_ally`
- L167-172 `_first_enemy`
- L175-183 `_texts`
- L186-202 `_open`
- L205-209 `_dismiss_consent`
- L212-217 `_wait_for_player_action`
- L220-222 `_frames`

Uses: AccessibilityProfile, BattleScene, BattleSpeedProfile, GameState, HudTooltipOverlay, LanguageSettings, TelemetryConsent, UiInteractionDriver, Unit, UnitUI
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

