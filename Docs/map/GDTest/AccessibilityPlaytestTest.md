<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/AccessibilityPlaytestTest.gd` — `class_name AccessibilityPlaytestTest` extends `GdUnitTestSuite`

`189` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L89-140 `test_the_switches_repaint_the_board_and_cancel_hands_it_back() -> void` — The gesture these switches exist for: a player opens the window, clicks each switch, and watches the board behind it answer. High-contrast text has to reach the…

Private:
- L43-62 `_open`
- L65-76 `_open_accessibility_page`
- L79-83 `_first_unit_ui`
- L143-147 `_dismiss_consent`
- L152-158 `_open_options`
- L161-163 `_frames`
- L166-171 `_wait_for_player_action`
- L174-177 `_tab_container`
- L180-188 `_remove_tree`

Uses: AccessibilityProfile, AccessibilityTabView, BattleScene, BattleSpeedProfile, DisplayOptionBinding, GameState, SettingsPopup, TelemetryConsent, UiInteractionDriver, UnitUI
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

