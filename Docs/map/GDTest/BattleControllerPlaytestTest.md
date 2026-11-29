<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/BattleControllerPlaytestTest.gd` — `class_name BattleControllerPlaytestTest` extends `GdUnitTestSuite`

`204` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the player's own pad route through the battle scene: mount the shipped scene, then play it with real controller events. Every step is an `InputEventJoypad…

Constants:
- L15 `SCENE_PATH: String`
- L16 `SEED: int = 424242`
- L17 `MAX_WAIT_FRAMES: int = 900`
- L18 `SETTLE_FRAMES: int = 24`
- L19 `CONSENT_PATH: String = "user://_padtest_consent.json"`
- L20 `AUDIO_PATH: String = "user://_padtest_audio.json"`
- L21 `HOTKEY_PATH: String = "user://_padtest_hotkeys.json"`
- L22 `CONTROLLER_PATH: String = "user://_padtest_controller.json"`
- L25 `TIME_SCALE: float = 8.0` — The intro, the deal and every reaction are animation-driven, and a headless run has no vsync: running the clock faster is how the rest of the suite waits them o…

State:
- L27 `_scene: BattleScene`
- L28 `_driver: UiInteractionDriver`

Public API:
- L31-32 `before_test() -> void`
- L35-39 `after_test() -> void`
- L42-56 `test_player_opens_the_controller_page_and_reads_its_state() -> void`
- L59-71 `test_player_turns_the_pad_off_and_cancel_puts_it_back() -> void`
- L74-91 `test_player_rebinds_a_chip_with_a_real_pad_press() -> void`
- L94-108 `test_steam_input_locks_every_chip_and_says_so() -> void`
- L111-132 `test_player_selects_a_card_cancels_it_and_runs_a_turn_from_the_pad() -> void`

Private:
- L135-155 `_open`
- L160-168 `_open_controller_tab`
- L171-175 `_dismiss_consent`
- L178-180 `_frames`
- L183-188 `_wait_for_player_action`
- L191-197 `_wait_for_turn`
- L200-203 `_tab_container`

Uses: BattleControllerInput, BattleScene, ControllerSettings, ControllerTabView, GameState, SettingsPopup, TelemetryConsent, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

