<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/RunSaveCheckpointTest.gd` — `class_name RunSaveCheckpointTest` extends `GdUnitTestSuite`

`190` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the seam between one run and the file it is kept in (`Core/Save/RunCheckpoint.gd`), plus the two moments the turn machine owns: the checkpoint it takes fo…

Sections: Constants · Private Variables · Harness · The seam · A bag edit · The end of a battle
- L29 `class QuietUI extends GameUI` (members are not indexed)

Constants:
- L14 `TEMP_ROOT: String = "user://run_save_checkpoint_test"`
- L15 `SAVE_NAME: String = "run_save.json"`
- L17 `MOVED_ORIGIN: Vector2i = Vector2i(3, 4)` — The shipped bag cell and rotation an item is moved to, so the round trip has a turned piece.
- L18 `MOVED_ROTATION: int = 1`

State:
- L22 `_dir: String = ""`
- L23 `_path: String = ""`

Public API:
- L46-49 `before_test() -> void`
- L52-54 `after_test() -> void`
- L117-125 `test_a_captured_run_is_what_the_next_launch_loads() -> void`
- L128-136 `test_clearing_the_seam_drops_every_copy() -> void`
- L139-145 `test_a_manager_with_no_seam_writes_nothing() -> void`
- L149-173 `test_a_bag_move_reaches_the_checkpoint() -> void`
- L178-186 `test_finishing_a_battle_drops_the_stored_run() -> void`

Private:
- L57-67 `_remove_tree`
- L70-71 `_db`
- L74-78 `_config`
- L82-96 `_state`
- L99-108 `_manager`
- L111-112 `_stored`

Uses: DataLoader, EnemyIntent, GameDatabase, GameManager, GameState, GameUI, PlacedItem, RunCheckpoint, RunRng, RunSaveSerializer, RunSaveStore, TelemetrySchema, UnitData
Used by: —
Loads: —

