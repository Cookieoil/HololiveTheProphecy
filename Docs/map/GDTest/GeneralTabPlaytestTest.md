<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/GeneralTabPlaytestTest.gd` — `class_name GeneralTabPlaytestTest` extends `GdUnitTestSuite`

`291` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the General page the way a player reaches it: the window opens on it, the language list is opened with a real click, an entry is taken from the list the d…

Constants:
- L16 `SCENE_PATH: String`
- L17 `SEED: int = 424242`
- L18 `MAX_WAIT_FRAMES: int = 900`
- L19 `SETTLE_FRAMES: int = 24`
- L22 `CONSENT_PATH: String = "user://_general_consent.json"` — Throwaway consent / mix / bind / display / language records, so a playtest never overwrites a real answer.
- L23 `AUDIO_PATH: String = "user://_general_audio.json"`
- L24 `HOTKEY_PATH: String = "user://_general_hotkeys.json"`
- L25 `DISPLAY_DIR: String = "user://_general_display"`
- L26 `LANGUAGE_PATH: String = "user://_general_language.json"`
- L28 `TIME_SCALE: float = 8.0` — The battle's intro and deal are animation-driven, and a headless run has no vsync.

State:
- L30 `_scene: BattleScene`
- L31 `_driver: UiInteractionDriver`

Public API:
- L34-38 `before_test() -> void`
- L41-50 `after_test() -> void`
- L55-76 `test_the_window_opens_on_the_general_page() -> void` — The window opens on the page a player looking for the language would start from, and the words on it are the shipped sample copy for English.
- L81-128 `test_the_player_picks_a_language_from_the_list() -> void` — The list a player opens holds every shipped language, fits the window it is drawn over, and the entry the pointer lands on is the language the preview redraws i…
- L134-163 `test_applying_the_language_keeps_it_and_defaults_put_english_back() -> void` — Apply keeps the choice - the record's file names the language and the next window reads it back - and Restore Defaults puts English back without closing the win…
- L176-187 `test_the_binding_points_the_font_chain_at_the_chosen_language() -> void` — The language record and the font chain are written by the same seam. Han unification means `体` is a different glyph in Japanese and Chinese, so a chain that alw…

Private:
- L192-198 `_live_chain_order`
- L201-210 `_live_fallbacks`
- L213-236 `_pick`
- L239-258 `_open`
- L261-265 `_dismiss_consent`
- L268-273 `_wait_for_player_action`
- L276-278 `_frames`
- L281-289 `_remove_tree`

Uses: BattleScene, FontFallbackPlan, GameState, GeneralOptionBinding, GeneralTabView, LanguageSettings, SettingsPopup, TelemetryConsent, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

