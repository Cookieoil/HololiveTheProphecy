<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/ItemSocketTest.gd` — `class_name ItemSocketTest` extends `GdUnitTestSuite`

`305` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the stone sockets in `Core/Inventory/`: the slots a finished item carries, the primary stone that replaces its numbers and the later stones that add to th…

Sections: Fixtures · Helpers · Slots · Socketing · Primary overrides, secondary adds · What a socketed stone does in combat

Public API:
- L97-101 `test_a_finished_item_offers_the_slots_it_declares() -> void`
- L104-110 `test_a_placed_item_carries_the_slots_its_definition_declares() -> void`
- L113-122 `test_a_crafted_item_arrives_with_its_slots_open() -> void`
- L124-133 `test_socketing_a_stone_takes_it_out_of_the_tray() -> void`
- L136-143 `test_a_socketed_stone_is_not_a_free_component() -> void`
- L146-153 `test_a_socketed_stone_cannot_be_moved_or_stashed_on_its_own() -> void`
- L156-166 `test_taking_a_stone_back_returns_it_to_the_tray() -> void`
- L169-179 `test_a_full_socket_row_refuses_another_stone() -> void`
- L182-190 `test_crafting_hands_back_the_stones_a_component_was_carrying() -> void`
- L194-202 `test_the_primary_stone_replaces_the_items_own_numbers() -> void`
- L205-214 `test_a_secondary_stone_adds_to_the_primary_mechanic() -> void`
- L217-225 `test_a_secondary_stone_adds_to_the_items_own_numbers_when_no_stone_overrides() -> void`
- L228-236 `test_an_override_stone_stops_promising_the_number_it_replaced() -> void`
- L239-253 `test_a_round_start_stone_heals_every_ally() -> void`
- L256-267 `test_a_round_start_status_stone_lands_on_the_enemies() -> void`
- L270-283 `test_an_on_hit_stone_banks_max_health_up_to_its_cap() -> void`
- L286-303 `test_a_secondary_round_stone_rides_the_on_hit_proc() -> void`

Private:
- L11-57 `_catalogue`
- L60-61 `_def`
- L65-66 `_bag`
- L69-70 `_stones`
- L73-80 `_unit`
- L84-93 `_board`

Uses: CombatModifier, GameState, GridInventory, HookEvent, HookPipeline, ItemDefinition, ItemModifier, ModifierKeys, PlacedItem, StoneEffect, Unit, UnitData
Used by: —
Loads: —

