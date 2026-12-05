<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/PauseMenuPlaytestTest.gd` — `class_name PauseMenuPlaytestTest` extends `GdUnitTestSuite`

`297` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the player's own route through the pause menu: the top bar's Settings icon and the Escape key raise it, its four rows do what they say, and the board behi…

Sections: Constants · Private Variables · Harness · Mounting · The route in and out · Settings, Give Up and Save and Quit · Save and Quit · Assertions

Constants:
- L18 `SCENE_PATH: String`
- L20 `SEED: int = 424242` — A fixed seed, so the dealt hand and the enemy intents are the same on every run.
- L21 `SETTLE_FRAMES: int = 24`
- L22 `MAX_WAIT_FRAMES: int = 900`
- L24 `TIME_SCALE: float = 8.0` — The intro, the deal and every reaction are animation-driven, and a headless run has no vsync.
- L25 `SCRATCH_DIR: String = "user://pause_menu_playtest"`

State:
- L29 `_scene: BattleScene = null`
- L30 `_driver: UiInteractionDriver = null`
- L31 `_save_path: String = ""`
- L32 `_quits: int = 0`

Public API:
- L36-42 `before_test() -> void`
- L45-50 `after_test() -> void`
- L119-157 `test_the_top_bar_icon_raises_the_pause_menu_and_resume_closes_it() -> void`
- L160-175 `test_escape_opens_the_menu_and_closes_it_again() -> void`
- L179-199 `test_settings_opens_the_options_window_and_closes_the_menu() -> void`
- L202-246 `test_give_up_asks_before_it_ends_the_run() -> void`
- L250-269 `test_save_and_quit_keeps_the_run_on_disk_and_leaves_the_game() -> void`
- L272-286 `test_the_menu_stays_shut_when_its_flag_is_off() -> void`

Private:
- L53-63 `_remove_tree`
- L66-68 `_frames`
- L73-96 `_open`
- L99-103 `_dismiss_consent`
- L106-111 `_wait_for_player_action`
- L114-115 `_overlay`
- L290-295 `_wait_for_result`

Uses: BattleScene, PauseMenuBinding, PauseMenuOverlay, RunSaveBinding, RunSaveStore, TelemetryConsent, TelemetryConsentPopup, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

