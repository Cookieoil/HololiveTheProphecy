<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/BattleControllerPlaytestTest.gd` — `class_name BattleControllerPlaytestTest` extends `GdUnitTestSuite`

`285` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L25 `GENERAL_DIR: String = "user://_padtest_general"` — Scratch folder for the General page's two records. A stored pace on the developer's machine would otherwise be applied to this battle and halve the animations t…
- L28 `TIME_SCALE: float = 8.0` — The intro, the deal and every reaction are animation-driven, and a headless run has no vsync: running the clock faster is how the rest of the suite waits them o…

State:
- L30 `_scene: BattleScene`
- L31 `_driver: UiInteractionDriver`

Public API:
- L34-36 `before_test() -> void`
- L39-46 `after_test() -> void`
- L49-63 `test_player_opens_the_controller_page_and_reads_its_state() -> void`
- L66-83 `test_player_turns_the_pad_off_and_cancel_puts_it_back() -> void`
- L86-103 `test_player_rebinds_a_chip_with_a_real_pad_press() -> void`
- L106-120 `test_steam_input_locks_every_chip_and_says_so() -> void`
- L123-144 `test_player_selects_a_card_cancels_it_and_runs_a_turn_from_the_pad() -> void`
- L147-164 `test_the_ally_outline_goes_out_when_the_pad_cursor_returns_to_the_hand() -> void`
- L167-190 `test_the_pad_cancel_steps_back_from_the_give_up_card() -> void`

Private:
- L194-215 `_open`
- L220-227 `_open_controller_tab`
- L230-234 `_dismiss_consent`
- L239-245 `_open_options`
- L248-250 `_frames`
- L253-258 `_wait_for_player_action`
- L261-267 `_wait_for_turn`
- L270-273 `_tab_container`
- L276-284 `_remove_tree`

Uses: AccessibilityProfile, BattleControllerInput, BattleScene, BattleSpeedProfile, Card, ControllerSettings, ControllerTabView, GameState, PauseMenuOverlay, SettingsPopup, TelemetryConsent, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

