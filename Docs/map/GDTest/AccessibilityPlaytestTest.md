<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/AccessibilityPlaytestTest.gd` — `class_name AccessibilityPlaytestTest` extends `GdUnitTestSuite`

`185` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the three accessibility switches through the only route a player has into them. The shipped scene is mounted, the options window is opened with a real cli…

Constants:
- L13 `SCENE_PATH: String`
- L14 `SEED: int = 424242`
- L15 `MAX_WAIT_FRAMES: int = 900`
- L16 `SETTLE_FRAMES: int = 24`
- L18 `CONSENT_PATH: String = "user://_accessibility_consent.json"` — Throwaway consent / mix / bind records, so playing the game never overwrites a real answer.
- L19 `AUDIO_PATH: String = "user://_accessibility_audio.json"`
- L20 `HOTKEY_PATH: String = "user://_accessibility_hotkeys.json"`
- L21 `DISPLAY_DIR: String = "user://_accessibility_display"`
- L22 `TIME_SCALE: float = 8.0`

State:
- L24 `_scene: BattleScene`
- L25 `_driver: UiInteractionDriver`

Public API:
- L28-30 `before_test() -> void`
- L33-40 `after_test() -> void`
- L87-138 `test_the_switches_repaint_the_board_and_cancel_hands_it_back() -> void` — The gesture these switches exist for: a player opens the window, clicks each switch, and watches the board behind it answer. High-contrast text has to reach the…

Private:
- L43-60 `_open`
- L63-74 `_open_accessibility_page`
- L77-81 `_first_unit_ui`
- L141-145 `_dismiss_consent`
- L148-154 `_open_options`
- L157-159 `_frames`
- L162-167 `_wait_for_player_action`
- L170-173 `_tab_container`
- L176-184 `_remove_tree`

Uses: AccessibilityProfile, AccessibilityTabView, BattleScene, BattleSpeedProfile, DisplayOptionBinding, GameState, SettingsPopup, TelemetryConsent, UiInteractionDriver, UnitUI
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

