<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/RunSaveSerializerTest.gd` — `class_name RunSaveSerializerTest` extends `GdUnitTestSuite`

`556` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the run snapshot (Core/Save/RunSaveSerializer.gd) against the property that makes it useful: a run read back from its dictionary *is* the run that was wri…

Sections: Constants · Harness · Fidelity · Bits · Refusal

Constants:
- L17 `SEED: int = 20260214`
- L20 `JSON_SAFE_LIMIT: int = 9007199254740992` — 2^53: the first value a JSON number cannot represent as an integer, so the first one a snapshot has to carry as text.
- L22 `MOVED_ORIGIN: Vector2i = Vector2i(3, 4)` — The shipped bag cell an item is moved to, so the round trip has a turned piece to prove.
- L23 `MOVED_ROTATION: int = 1`

Public API:
- L229-257 `test_round_trip_restores_every_counter_and_the_board() -> void`
- L260-270 `test_round_trip_keeps_the_rolled_intents() -> void`
- L273-278 `test_round_trip_keeps_the_merge_table() -> void`
- L281-294 `test_discarding_a_merged_card_unpacks_it_after_a_restore() -> void`
- L297-309 `test_a_spawned_token_stays_ephemeral_after_a_restore() -> void`
- L312-319 `test_round_trip_keeps_the_bag_cell_for_cell() -> void`
- L322-333 `test_a_run_saved_after_a_play_keeps_the_played_pile() -> void`
- L336-352 `test_the_turn_cleanup_after_a_restore_unpacks_what_was_played() -> void`
- L355-375 `test_a_socketed_stone_and_its_banked_growth_survive_the_trip() -> void`
- L380-390 `test_round_trip_keeps_a_generator_state_json_cannot_hold() -> void`
- L393-402 `test_a_restored_generator_draws_the_same_numbers() -> void`
- L405-415 `test_round_trip_keeps_every_named_stream_in_place() -> void`
- L418-427 `test_a_restored_run_continues_the_same_draw_sequence() -> void`
- L430-443 `test_a_card_built_after_a_restore_never_reuses_a_loaded_id() -> void`
- L446-462 `test_an_id_held_only_by_a_merge_source_is_not_handed_out_again() -> void`
- L467-472 `test_an_empty_snapshot_is_refused() -> void`
- L475-484 `test_a_snapshot_from_another_schema_is_refused() -> void`
- L487-495 `test_a_snapshot_with_no_run_block_is_refused() -> void`
- L498-507 `test_a_snapshot_with_an_empty_board_is_refused() -> void`
- L510-519 `test_a_snapshot_with_no_cards_is_refused() -> void`
- L522-539 `test_a_snapshot_whose_only_cards_were_played_is_read() -> void`
- L542-553 `test_a_snapshot_from_another_balance_patch_is_read_and_flagged() -> void`

Private:
- L28-29 `_db`
- L32-37 `_config`
- L40-46 `_ally_units`
- L49-58 `_enemy_units_for`
- L61-93 `_mid_turn_run`
- L96-102 `_intents_for`
- L105-107 `_round_trip`
- L110-114 `_through_text`
- L117-131 `_unit_signature`
- L134-142 `_pile_signature`
- L145-149 `_value_signature`
- L152-169 `_merge_signature`
- L172-180 `_bag_signature`
- L183-194 `_rng_signature`
- L197-201 `_instance_of`
- L204-224 `_socket_numbers`

Uses: Card, DataLoader, DiceRoller, EnemyIntent, GameDatabase, GameState, InventorySockets, ItemDefinition, ModifierKeys, PlacedItem, RunRng, RunSaveSerializer, StoneEffect, Unit, UnitData
Used by: —
Loads: —

