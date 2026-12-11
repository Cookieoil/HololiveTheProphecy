<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/RunSaveSerializerTest.gd` — `class_name RunSaveSerializerTest` extends `GdUnitTestSuite`

`569` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the run snapshot (Core/Save/RunSaveSerializer.gd) against the property that makes it useful: a run read back from its dictionary *is* the run that was wri…

Sections: Constants · Harness · Fidelity · Bits · Refusal

Constants:
- L17 `SEED: int = 20260214`
- L20 `JSON_SAFE_LIMIT: int = 9007199254740992` — 2^53: the first value a JSON number cannot represent as an integer, so the first one a snapshot has to carry as text.
- L22 `MOVED_ORIGIN: Vector2i = Vector2i(3, 4)` — The shipped bag cell an item is moved to, so the round trip has a turned piece to prove.
- L23 `MOVED_ROTATION: int = 1`

Public API:
- L236-264 `test_round_trip_restores_every_counter_and_the_board() -> void`
- L267-277 `test_round_trip_keeps_the_rolled_intents() -> void`
- L280-285 `test_round_trip_keeps_the_merge_table() -> void`
- L288-301 `test_discarding_a_merged_card_unpacks_it_after_a_restore() -> void`
- L304-316 `test_a_spawned_token_stays_ephemeral_after_a_restore() -> void`
- L319-326 `test_round_trip_keeps_the_bag_cell_for_cell() -> void`
- L329-340 `test_a_run_saved_after_a_play_keeps_the_played_pile() -> void`
- L343-359 `test_the_turn_cleanup_after_a_restore_unpacks_what_was_played() -> void`
- L362-385 `test_a_socketed_stone_and_its_banked_growth_survive_the_trip() -> void`
- L390-400 `test_round_trip_keeps_a_generator_state_json_cannot_hold() -> void`
- L403-412 `test_a_restored_generator_draws_the_same_numbers() -> void`
- L415-425 `test_round_trip_keeps_every_named_stream_in_place() -> void`
- L428-437 `test_a_restored_run_continues_the_same_draw_sequence() -> void`
- L440-453 `test_a_card_built_after_a_restore_never_reuses_a_loaded_id() -> void`
- L456-474 `test_an_id_held_only_by_a_merge_source_is_not_handed_out_again() -> void`
- L479-484 `test_an_empty_snapshot_is_refused() -> void`
- L487-496 `test_a_snapshot_from_another_schema_is_refused() -> void`
- L499-507 `test_a_snapshot_with_no_run_block_is_refused() -> void`
- L510-519 `test_a_snapshot_with_an_empty_board_is_refused() -> void`
- L522-531 `test_a_snapshot_with_no_cards_is_refused() -> void`
- L534-552 `test_a_snapshot_whose_only_cards_were_played_is_read() -> void`
- L555-566 `test_a_snapshot_from_another_balance_patch_is_read_and_flagged() -> void`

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
- L201-205 `_instance_of`
- L211-231 `_socket_numbers`

Uses: Card, DataLoader, DiceRoller, EnemyIntent, GameDatabase, GameState, InventorySockets, ItemDefinition, ModifierKeys, PlacedItem, RunRng, RunSaveSerializer, StoneEffect, Unit, UnitData
Used by: —
Loads: —

