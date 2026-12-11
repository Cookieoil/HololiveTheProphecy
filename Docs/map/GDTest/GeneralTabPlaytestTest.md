<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/GeneralTabPlaytestTest.gd` — `class_name GeneralTabPlaytestTest` extends `GdUnitTestSuite`

`493` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the General page the way a player reaches it: the window opens on it, the language list is opened with a real click, an entry is taken from the list the d…

Constants:
- L21 `SCENE_PATH: String`
- L22 `SEED: int = 424242`
- L23 `MAX_WAIT_FRAMES: int = 900`
- L24 `SETTLE_FRAMES: int = 24`
- L28 `CONSENT_PATH: String = "user://_general_consent.json"` — Throwaway consent / mix / bind / display records, so a playtest never overwrites a real answer. The General page's two records share one folder because the paci…
- L29 `AUDIO_PATH: String = "user://_general_audio.json"`
- L30 `HOTKEY_PATH: String = "user://_general_hotkeys.json"`
- L31 `DISPLAY_DIR: String = "user://_general_display"`
- L32 `GENERAL_DIR: String = "user://_general_page"`
- L33 `LANGUAGE_PATH: String = GENERAL_DIR + "/language.json"`
- L34 `GAMEPLAY_PATH: String`
- L36 `TIME_SCALE: float = 8.0` — The battle's intro and deal are animation-driven, and a headless run has no vsync.

State:
- L38 `_scene: BattleScene`
- L39 `_driver: UiInteractionDriver`

Public API:
- L42-46 `before_test() -> void`
- L49-56 `after_test() -> void`
- L61-81 `test_the_window_opens_on_the_general_page() -> void` — The window opens on the page a player looking for the language would start from, and the words on it are the shipped sample copy for English.
- L86-132 `test_the_player_picks_a_language_from_the_list() -> void` — The list a player opens holds every shipped language, fits the window it is drawn over, and the entry the pointer lands on is the language the preview redraws i…
- L138-166 `test_applying_the_language_keeps_it_and_defaults_put_english_back() -> void` — Apply keeps the choice - the record's file names the language and the next window reads it back - and Restore Defaults puts English back without closing the win…
- L172-203 `test_the_speed_gauge_is_a_row_of_stops_a_player_can_click() -> void` — The gauge is five stops a player reaches with the pointer: clicking one publishes that pace, Cancel puts the shipped one back and writes nothing, Apply keeps th…
- L208-235 `test_applying_a_stop_keeps_it_and_defaults_put_the_shipped_pace_back() -> void` — Applied, the stop outlives the window: the file names the speed, the next opening lights the same stop, and Restore Defaults puts the shipped pace back without…
- L241-265 `test_clicking_the_stop_already_lit_does_not_mark_the_window_dirty() -> void` — A click on the stop that is already lit changes nothing, so the window must not report an edit: the stops are one ButtonGroup and the engine still fires `presse…
- L271-293 `test_the_flag_off_hides_the_gauge_and_forces_the_shipped_pace() -> void` — Off for a run, the gauge goes with the Gameplay group and the battle plays at the pace it shipped at whatever the record holds: a kill switch that hides a contr…
- L299-310 `test_freeing_the_battle_drops_its_listener_from_the_wave_signal() -> void` — The wave signal belongs to an autoload and the General page's binding is a plain RefCounted, so the listener has to come off with the battle: a stale one kept w…
- L359-384 `test_the_preview_draws_with_the_chosen_scripts_own_face() -> void` — The preview takes a copy of the theme's chain with the chosen script's face first, and the chain the rest of the window draws with is left alone. `体` is a diffe…

Private:
- L315-323 `_wave_listeners`
- L327-332 `_click_stop`
- L338-348 `_lit_stop`
- L389-398 `_face_order`
- L401-423 `_pick`
- L426-449 `_open`
- L452-456 `_dismiss_consent`
- L459-464 `_wait_for_player_action`
- L469-475 `_open_options`
- L478-480 `_frames`
- L483-491 `_remove_tree`

Uses: BattleScene, BattleSpeedProfile, FontFallbackPlan, GameState, GameplaySettings, GeneralOptionBinding, GeneralTabView, LanguageSettings, SettingsPopup, TelemetryConsent, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

