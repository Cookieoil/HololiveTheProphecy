<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/RunSaveSerializerTest.gd` — `class_name RunSaveSerializerTest` extends `GdUnitTestSuite`

`435` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the run snapshot (Core/Save/RunSaveSerializer.gd) against the property that makes it useful: a run read back from its dictionary *is* the run that was wri…

Sections: Constants · Harness · Fidelity · Bits · Refusal

Constants:
- L17 `SEED: int = 20260214`
- L20 `JSON_SAFE_LIMIT: int = 9007199254740992` — 2^53: the first value a JSON number cannot represent as an integer, so the first one a snapshot has to carry as text.
- L22 `MOVED_ORIGIN: Vector2i = Vector2i(3, 4)` — The shipped bag cell an item is moved to, so the round trip has a turned piece to prove.
- L23 `MOVED_ROTATION: int = 1`

Public API:
- L203-231 `test_round_trip_restores_every_counter_and_the_board() -> void`
- L234-244 `test_round_trip_keeps_the_rolled_intents() -> void`
- L247-252 `test_round_trip_keeps_the_merge_table() -> void`
- L255-268 `test_discarding_a_merged_card_unpacks_it_after_a_restore() -> void`
- L271-283 `test_a_spawned_token_stays_ephemeral_after_a_restore() -> void`
- L286-293 `test_round_trip_keeps_the_bag_cell_for_cell() -> void`
- L298-308 `test_round_trip_keeps_a_generator_state_json_cannot_hold() -> void`
- L311-320 `test_a_restored_generator_draws_the_same_numbers() -> void`
- L323-333 `test_round_trip_keeps_every_named_stream_in_place() -> void`
- L336-345 `test_a_restored_run_continues_the_same_draw_sequence() -> void`
- L348-361 `test_a_card_built_after_a_restore_never_reuses_a_loaded_id() -> void`
- L366-371 `test_an_empty_snapshot_is_refused() -> void`
- L374-383 `test_a_snapshot_from_another_schema_is_refused() -> void`
- L386-394 `test_a_snapshot_with_no_run_block_is_refused() -> void`
- L397-406 `test_a_snapshot_with_an_empty_board_is_refused() -> void`
- L409-418 `test_a_snapshot_with_no_cards_is_refused() -> void`
- L421-432 `test_a_snapshot_from_another_balance_patch_is_read_and_flagged() -> void`

Private:
- L28-29 `_db`
- L32-37 `_config`
- L40-46 `_ally_units`
- L49-58 `_enemy_units_for`
- L63-95 `_mid_turn_run`
- L98-104 `_intents_for`
- L109-111 `_round_trip`
- L114-118 `_through_text`
- L121-135 `_unit_signature`
- L138-146 `_pile_signature`
- L149-153 `_value_signature`
- L156-173 `_merge_signature`
- L176-184 `_bag_signature`
- L187-198 `_rng_signature`

Uses: Card, DataLoader, DiceRoller, EnemyIntent, GameDatabase, GameState, PlacedItem, RunRng, RunSaveSerializer, Unit, UnitData
Used by: —
Loads: —

