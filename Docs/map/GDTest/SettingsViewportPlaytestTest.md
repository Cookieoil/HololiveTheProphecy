<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/SettingsViewportPlaytestTest.gd` — `class_name SettingsViewportPlaytestTest` extends `GdUnitTestSuite`

`201` lines · [back to the map](../../CODEBASE_MAP.md)

> Holds the options window inside the screen the player is actually using. The UI scale the Accessibility page offers tops out at 150%, which on a 720p screen lea…

Constants:
- L16 `SCENE_PATH: String`
- L17 `SEED: int = 424242`
- L18 `MAX_WAIT_FRAMES: int = 900`
- L19 `SETTLE_FRAMES: int = 24`
- L21 `CONSENT_PATH: String = "user://_viewtest_consent.json"` — Throwaway consent / mix / bind files, so playing the game never overwrites a real answer.
- L22 `AUDIO_PATH: String = "user://_viewtest_audio.json"`
- L23 `HOTKEY_PATH: String = "user://_viewtest_hotkeys.json"`
- L24 `DISPLAY_DIR: String = "user://_viewtest_display"`
- L26 `UI_SCALE: float = 1.5` — The largest scale AccessibilitySettings offers, as a multiplier.
- L28 `TIME_SCALE: float = 8.0` — The battle's intro and deal are animation-driven, and a headless run has no vsync.

State:
- L30 `_scene: BattleScene`
- L31 `_driver: UiInteractionDriver`

Public API:
- L34-36 `before_test() -> void`
- L39-48 `after_test() -> void`
- L51-89 `test_settings_window_stays_on_screen_at_150_percent_ui_scale() -> void`
- L98-124 `test_a_long_translation_widens_the_window_and_keeps_its_buttons_reachable() -> void` — A translation is longer than the English it replaced, and the window has to grow to fit the controls a player needs while still stopping at the screen's edge. A…

Private:
- L127-145 `_open`
- L148-152 `_dismiss_consent`
- L157-163 `_open_options`
- L166-168 `_frames`
- L171-176 `_wait_for_player_action`
- L179-182 `_tab_container`
- L185-189 `_tab_index`
- L192-200 `_remove_tree`

Uses: AccessibilityProfile, BattleScene, BattleSpeedProfile, GameState, HotkeysTabView, SettingsPopup, TelemetryConsent, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

