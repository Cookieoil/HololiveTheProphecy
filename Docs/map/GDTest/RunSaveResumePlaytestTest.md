<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/RunSaveResumePlaytestTest.gd` — `class_name RunSaveResumePlaytestTest` extends `GdUnitTestSuite`

`235` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L184-206 `test_the_offer_blocks_the_board_and_resumes_the_stored_run() -> void`
- L209-224 `test_new_run_starts_a_fresh_board() -> void`
- L227-232 `test_no_offer_appears_without_a_stored_run() -> void`

Private:
- L49-59 `_remove_tree`
- L62-64 `_frames`
- L67-73 `_free_scene`
- L77-94 `_open_scene`
- L97-101 `_dismiss_consent`
- L104-111 `_prompt`
- L114-121 `_wait_for_prompt`
- L124-129 `_wait_for_player_action`
- L132-136 `_wait_for_checkpoint`
- L139-140 `_stored_snapshot`
- L143-147 `_restored_copy`
- L150-154 `_hand_values`
- L159-169 `_end_turn_and_advance`
- L173-179 `_seed_a_checkpoint`

Uses: BattleScene, Card, DataLoader, GameDatabase, GameManager, GameState, ResumeRunPrompt, RunSaveBinding, RunSaveSerializer, RunSaveStore, TelemetryConsent, TelemetryConsentPopup, UiInteractionDriver
Used by: —
Loads: res://Scenes/BattleScene/BattleScene.tscn

