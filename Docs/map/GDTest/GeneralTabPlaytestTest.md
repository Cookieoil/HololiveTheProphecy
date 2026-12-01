<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/GeneralTabPlaytestTest.gd` — `class_name GeneralTabPlaytestTest` extends `GdUnitTestSuite`

`296` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the General page the way a player reaches it: the window opens on it, the language list is opened with a real click, an entry is taken from the list the d…

Constants:
- L16 `SCENE_PATH: String`
- L17 `THEME_PATH: String = "res://Scenes/HUD/UiTheme.tres"`
- L18 `SEED: int = 424242`
- L19 `MAX_WAIT_FRAMES: int = 900`
- L20 `SETTLE_FRAMES: int = 24`
- L23 `CONSENT_PATH: String = "user://_general_consent.json"` — Throwaway consent / mix / bind / display / language records, so a playtest never overwrites a real answer.
- L24 `AUDIO_PATH: String = "user://_general_audio.json"`
- L25 `HOTKEY_PATH: String = "user://_general_hotkeys.json"`
- L26 `DISPLAY_DIR: String = "user://_general_display"`
- L27 `LANGUAGE_PATH: String = "user://_general_language.json"`
- L29 `TIME_SCALE: float = 8.0` — The battle's intro and deal are animation-driven, and a headless run has no vsync.

State:
- L31 `_scene: BattleScene`
- L32 `_driver: UiInteractionDriver`

Public API:
- L35-39 `before_test() -> void`
- L42-51 `after_test() -> void`
- L56-77 `test_the_window_opens_on_the_general_page() -> void` — The window opens on the page a player looking for the language would start from, and the words on it are the shipped sample copy for English.
- L82-129 `test_the_player_picks_a_language_from_the_list() -> void` — The list a player opens holds every shipped language, fits the window it is drawn over, and the entry the pointer lands on is the language the preview redraws i…
- L135-164 `test_applying_the_language_keeps_it_and_defaults_put_english_back() -> void` — Apply keeps the choice - the record's file names the language and the next window reads it back - and Restore Defaults puts English back without closing the win…
- L177-198 `test_the_binding_points_the_font_chain_at_the_chosen_language() -> void` — The language record and the font chain are written by the same seam. Han unification means `体` is a different glyph in Japanese and Chinese, so a chain that alw…

Private:
- L203-215 `_chain_order`
- L218-241 `_pick`
- L244-263 `_open`
- L266-270 `_dismiss_consent`
- L273-278 `_wait_for_player_action`
- L281-283 `_frames`
- L286-294 `_remove_tree`

Uses: BattleScene, FontFallbackPlan, GameState, GeneralOptionBinding, GeneralTabView, LanguageSettings, SettingsPopup, TelemetryConsent, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn, res://Scenes/HUD/UiTheme.tres

