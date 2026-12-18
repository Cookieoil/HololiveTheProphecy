<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/RunSaveResumePlaytestTest.gd` — `class_name RunSaveResumePlaytestTest` extends `GdUnitTestSuite`

`296` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the player's own route back into a stored run: the offer appears when a checkpoint exists, it holds the board until it is answered, and the two buttons do…

Sections: Constants · Private Variables · Harness · The offer

Constants:
- L15 `SCENE_PATH: String`
- L17 `SEED: int = 424242` — A fixed seed, so the deal, the rolls and the intents agree between the two mounts.
- L18 `SETTLE_FRAMES: int = 24`
- L19 `MAX_WAIT_FRAMES: int = 900`
- L21 `TIME_SCALE: float = 8.0` — The intro, the deal and every reaction are animation-driven, and a headless run has no vsync.
- L22 `SCRATCH_DIR: String = "user://run_save_playtest"`
- L23 `PROMPT_PATH: String = "RunSaveLayer/ResumeRunPrompt"`

State:
- L27 `_scene: BattleScene = null`
- L28 `_driver: UiInteractionDriver = null`
- L29 `_save_path: String = ""`

Public API:
- L33-38 `before_test() -> void`
- L41-46 `after_test() -> void`
- L193-214 `test_the_offer_blocks_the_board_and_resumes_the_stored_run() -> void`
- L217-232 `test_new_run_starts_a_fresh_board() -> void`
- L235-240 `test_no_offer_appears_without_a_stored_run() -> void`
- L243-258 `test_the_palette_and_the_options_stay_shut_while_the_offer_is_up() -> void`
- L261-267 `test_a_corrupt_checkpoint_starts_a_fresh_run() -> void`
- L270-282 `test_a_resumed_run_is_flagged_when_the_numbers_moved() -> void`
- L285-293 `test_no_offer_appears_when_the_flag_is_off() -> void`

Private:
- L49-59 `_remove_tree`
- L62-64 `_frames`
- L67-73 `_free_scene`
- L76-95 `_open_scene`
- L98-102 `_dismiss_consent`
- L105-112 `_prompt`
- L115-122 `_wait_for_prompt`
- L125-130 `_wait_for_player_action`
- L133-137 `_wait_for_checkpoint`
- L140-141 `_stored_snapshot`
- L144-145 `_write_stored_snapshot`
- L148-152 `_write_raw_save`
- L155-159 `_restored_copy`
- L162-166 `_hand_values`
- L169-179 `_end_turn_and_advance`
- L182-188 `_seed_a_checkpoint`

Uses: BattleScene, Card, DataLoader, GameDatabase, GameManager, GameState, HotkeySettings, ResumeRunPrompt, RunSaveBinding, RunSaveSerializer, RunSaveStore, TelemetryConsent, TelemetryConsentPopup, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

