<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/RunSaveResumePlaytestTest.gd` — `class_name RunSaveResumePlaytestTest` extends `GdUnitTestSuite`

`301` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L197-219 `test_the_offer_blocks_the_board_and_resumes_the_stored_run() -> void`
- L222-237 `test_new_run_starts_a_fresh_board() -> void`
- L240-245 `test_no_offer_appears_without_a_stored_run() -> void`
- L248-263 `test_the_palette_and_the_options_stay_shut_while_the_offer_is_up() -> void`
- L266-272 `test_a_corrupt_checkpoint_starts_a_fresh_run() -> void`
- L275-287 `test_a_resumed_run_is_flagged_when_the_numbers_moved() -> void`
- L290-298 `test_no_offer_appears_when_the_flag_is_off() -> void`

Private:
- L49-59 `_remove_tree`
- L62-64 `_frames`
- L67-73 `_free_scene`
- L77-96 `_open_scene`
- L99-103 `_dismiss_consent`
- L106-113 `_prompt`
- L116-123 `_wait_for_prompt`
- L126-131 `_wait_for_player_action`
- L134-138 `_wait_for_checkpoint`
- L141-142 `_stored_snapshot`
- L145-146 `_write_stored_snapshot`
- L149-153 `_write_raw_save`
- L156-160 `_restored_copy`
- L163-167 `_hand_values`
- L172-182 `_end_turn_and_advance`
- L186-192 `_seed_a_checkpoint`

Uses: BattleScene, Card, DataLoader, GameDatabase, GameManager, GameState, HotkeySettings, ResumeRunPrompt, RunSaveBinding, RunSaveSerializer, RunSaveStore, TelemetryConsent, TelemetryConsentPopup, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

