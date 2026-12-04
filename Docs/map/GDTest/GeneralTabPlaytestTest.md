<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/GeneralTabPlaytestTest.gd` — `class_name GeneralTabPlaytestTest` extends `GdUnitTestSuite`

`371` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the General page the way a player reaches it: the window opens on it, the language list is opened with a real click, an entry is taken from the list the d…

Constants:
- L20 `SCENE_PATH: String`
- L21 `SEED: int = 424242`
- L22 `MAX_WAIT_FRAMES: int = 900`
- L23 `SETTLE_FRAMES: int = 24`
- L27 `CONSENT_PATH: String = "user://_general_consent.json"` — Throwaway consent / mix / bind / display records, so a playtest never overwrites a real answer. The General page's two records share one folder because the paci…
- L28 `AUDIO_PATH: String = "user://_general_audio.json"`
- L29 `HOTKEY_PATH: String = "user://_general_hotkeys.json"`
- L30 `DISPLAY_DIR: String = "user://_general_display"`
- L31 `GENERAL_DIR: String = "user://_general_page"`
- L32 `LANGUAGE_PATH: String = GENERAL_DIR + "/language.json"`
- L33 `GAMEPLAY_PATH: String`
- L35 `TIME_SCALE: float = 8.0` — The battle's intro and deal are animation-driven, and a headless run has no vsync.

State:
- L37 `_scene: BattleScene`
- L38 `_driver: UiInteractionDriver`

Public API:
- L41-45 `before_test() -> void`
- L48-55 `after_test() -> void`
- L60-81 `test_the_window_opens_on_the_general_page() -> void` — The window opens on the page a player looking for the language would start from, and the words on it are the shipped sample copy for English.
- L86-133 `test_the_player_picks_a_language_from_the_list() -> void` — The list a player opens holds every shipped language, fits the window it is drawn over, and the entry the pointer lands on is the language the preview redraws i…
- L139-168 `test_applying_the_language_keeps_it_and_defaults_put_english_back() -> void` — Apply keeps the choice - the record's file names the language and the next window reads it back - and Restore Defaults puts English back without closing the win…
- L174-200 `test_fast_mode_is_a_real_switch_the_window_can_roll_back() -> void` — Fast Mode is a switch a player reaches with the pointer: flipping it publishes the faster pacing, Cancel puts that pacing back and writes nothing, Apply keeps t…
- L205-229 `test_applying_fast_mode_keeps_it_and_defaults_put_the_shipped_pace_back() -> void` — Applied, the switch outlives the window: the file names the pacing, the next opening reads it back into the switch, and Restore Defaults puts the shipped speed…
- L248-273 `test_the_preview_draws_with_the_chosen_scripts_own_face() -> void` — The preview takes a copy of the theme's chain with the chosen script's face first, and the chain the rest of the window draws with is left alone. `体` is a diffe…

Private:
- L233-237 `_toggle_fast_mode`
- L278-287 `_face_order`
- L290-313 `_pick`
- L316-338 `_open`
- L341-345 `_dismiss_consent`
- L348-353 `_wait_for_player_action`
- L356-358 `_frames`
- L361-369 `_remove_tree`

Uses: BattleScene, BattleSpeedProfile, FontFallbackPlan, GameState, GameplaySettings, GeneralOptionBinding, GeneralTabView, LanguageSettings, SettingsPopup, TelemetryConsent, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

