<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/RunSaveCheckpointTest.gd` — `class_name RunSaveCheckpointTest` extends `GdUnitTestSuite`

`214` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the seam between one run and the file it is kept in (`Core/Save/RunCheckpoint.gd`), plus the two moments the turn machine owns: the checkpoint it takes fo…

Sections: Constants · Private Variables · Harness · The seam · A bag edit · The end of a battle
- L30 `class QuietUI extends GameUI` (members are not indexed)

Constants:
- L14 `TEMP_ROOT: String = "user://run_save_checkpoint_test"`
- L15 `SAVE_NAME: String = "run_save.json"`
- L17 `MOVED_ORIGIN: Vector2i = Vector2i(3, 4)` — The shipped bag cell and rotation an item is moved to, so the round trip has a turned piece.
- L18 `MOVED_ROTATION: int = 1`

State:
- L22 `_dir: String = ""`
- L23 `_path: String = ""`

Public API:
- L56-59 `before_test() -> void`
- L62-64 `after_test() -> void`
- L127-135 `test_a_captured_run_is_what_the_next_launch_loads() -> void`
- L138-146 `test_clearing_the_seam_drops_every_copy() -> void`
- L149-157 `test_a_manager_with_no_seam_writes_nothing() -> void`
- L161-189 `test_a_bag_move_reaches_the_checkpoint() -> void`
- L192-197 `test_a_bag_edit_outside_the_players_turn_writes_nothing() -> void`
- L202-210 `test_finishing_a_battle_drops_the_stored_run() -> void`

Private:
- L67-77 `_remove_tree`
- L80-81 `_db`
- L84-88 `_config`
- L92-106 `_state`
- L109-118 `_manager`
- L121-122 `_stored`

Uses: DataLoader, EnemyIntent, GameDatabase, GameManager, GameState, GameUI, PlacedItem, RunCheckpoint, RunRng, RunSaveSerializer, RunSaveStore, TelemetrySchema, UnitData
Used by: —
Loads: —

