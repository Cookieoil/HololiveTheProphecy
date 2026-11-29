<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/BattleScenePlaytestTest.gd` — `class_name BattleScenePlaytestTest` extends `GdUnitTestSuite`

`282` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the player's own route through the battle scene: mount the shipped scene, then drive it the way a person does. Nothing here opens a panel through `open_me…

Constants:
- L16 `SCENE_PATH: String`
- L18 `SEED: int = 424242` — A fixed seed, so the dealt hand and the enemy intents are the same on every run.
- L19 `MAX_WAIT_FRAMES: int = 900`
- L20 `SETTLE_FRAMES: int = 24`
- L22 `EMPTY_BOARD_POINT: Vector2 = Vector2(640.0, 300.0)` — Board space a card is dropped on to cancel its drag: nothing accepts a drop there.
- L24 `CONSENT_PATH: String = "user://_playtest_consent.json"` — Throwaway consent / mix files, so playing the game never overwrites a real answer.
- L25 `AUDIO_PATH: String = "user://_playtest_audio.json"`
- L30 `TIME_SCALE: float = 8.0` — The intro, the deal and every reaction are animation-driven, and a headless run has no vsync: at the real frame delta a tween would need thousands of frames of…

State:
- L32 `_scene: BattleScene`
- L33 `_driver: UiInteractionDriver`

Public API:
- L36-37 `before_test() -> void`
- L40-41 `after_test() -> void`
- L44-71 `test_player_moves_the_settings_window_and_cancels_its_edits() -> void`
- L74-98 `test_player_opens_moves_and_tabs_the_tester_palette() -> void`
- L101-123 `test_player_cancels_a_card_drag_then_merges_two_cards() -> void`
- L126-143 `test_player_plays_a_card_on_striker_and_answers_the_target_prompt() -> void`
- L146-161 `test_player_casts_an_ally_ultimate_by_clicking_its_orb() -> void`

Private:
- L164-178 `_open`
- L183-187 `_dismiss_consent`
- L190-192 `_frames`
- L195-200 `_wait_for_player_action`
- L203-208 `_music_slider`
- L211-214 `_tab_container`
- L217-221 `_tab_index`
- L224-228 `_card_ui`
- L231-239 `_card_ui_for`
- L242-250 `_mergeable_pair`
- L253-254 `_ally_control`
- L257-263 `_click_living_enemies`
- L266-272 `_enemy_fingerprint`
- L275-280 `_orb_for`

Uses: AudioSettings, BattleScene, Card, CardUI, DebugMenuPopup, GameState, MoxieOrbUI, SettingsPopup, TelemetryConsent, UiInteractionDriver, Unit
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

