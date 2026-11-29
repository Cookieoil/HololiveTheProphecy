<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/BattleScenePlaytestTest.gd` — `class_name BattleScenePlaytestTest` extends `GdUnitTestSuite`

`473` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the player's own route through the battle scene: mount the shipped scene, then drive it the way a person does. Nothing here opens a panel through `open_me…

Constants:
- L16 `SCENE_PATH: String`
- L18 `SEED: int = 424242` — A fixed seed, so the dealt hand and the enemy intents are the same on every run.
- L19 `MAX_WAIT_FRAMES: int = 900`
- L20 `SETTLE_FRAMES: int = 24`
- L22 `EMPTY_BOARD_POINT: Vector2 = Vector2(640.0, 300.0)` — Board space a card is dropped on to cancel its drag: nothing accepts a drop there.
- L24 `CONSENT_PATH: String = "user://_playtest_consent.json"` — Throwaway consent / mix / bind files, so playing the game never overwrites a real answer.
- L25 `AUDIO_PATH: String = "user://_playtest_audio.json"`
- L26 `HOTKEY_PATH: String = "user://_playtest_hotkeys.json"`
- L31 `TIME_SCALE: float = 8.0` — The intro, the deal and every reaction are animation-driven, and a headless run has no vsync: at the real frame delta a tween would need thousands of frames of…

State:
- L33 `_scene: BattleScene`
- L34 `_driver: UiInteractionDriver`

Public API:
- L37-38 `before_test() -> void`
- L41-44 `after_test() -> void`
- L47-74 `test_player_moves_the_settings_window_and_cancels_its_edits() -> void`
- L77-101 `test_player_opens_moves_and_tabs_the_tester_palette() -> void`
- L104-126 `test_player_cancels_a_card_drag_then_merges_two_cards() -> void`
- L129-146 `test_player_plays_a_card_on_striker_and_answers_the_target_prompt() -> void`
- L149-164 `test_player_casts_an_ally_ultimate_by_clicking_its_orb() -> void`
- L167-201 `test_player_opens_the_hotkeys_page_and_rebinds_a_key() -> void`
- L204-229 `test_escape_drops_a_rebind_and_backspace_unbinds_a_slot() -> void`
- L232-262 `test_player_lights_a_quick_cast_bolt_on_the_hotkeys_page() -> void`
- L265-283 `test_player_selects_a_card_and_plays_it_by_keyboard() -> void`
- L286-299 `test_player_converts_and_ends_the_turn_by_keyboard() -> void`
- L302-317 `test_player_quick_casts_a_card_onto_the_hovered_ally() -> void`

Private:
- L320-338 `_open`
- L343-347 `_dismiss_consent`
- L350-352 `_frames`
- L355-360 `_wait_for_player_action`
- L363-369 `_wait_for_turn`
- L372-373 `_press_slot_key`
- L376-391 `_answer_target_prompts_by_key`
- L394-399 `_music_slider`
- L402-405 `_tab_container`
- L408-412 `_tab_index`
- L415-419 `_card_ui`
- L422-430 `_card_ui_for`
- L433-441 `_mergeable_pair`
- L444-445 `_ally_control`
- L448-454 `_click_living_enemies`
- L457-463 `_enemy_fingerprint`
- L466-471 `_orb_for`

Uses: AudioSettings, BattleScene, Card, CardUI, DebugMenuPopup, GameState, HotkeySettings, HotkeysTabView, MoxieOrbUI, SettingsPopup, TelemetryConsent, UiInteractionDriver, Unit
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

