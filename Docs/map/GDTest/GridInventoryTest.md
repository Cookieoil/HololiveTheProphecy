<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/GridInventoryTest.gd` — `class_name GridInventoryTest` extends `GdUnitTestSuite`

`257` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the shared bag in `Core/Inventory/`: the footprints a shape turns into, the overlap rules that decide whether a drop is allowed, the League-shaped recipes…

Sections: Fixtures · Shapes · Placement · Crafting · Combat

Public API:
- L54-56 `test_a_shape_keeps_the_gaps_it_was_drawn_with() -> void`
- L59-61 `test_a_shape_is_shifted_so_its_smallest_cell_sits_at_the_origin() -> void`
- L64-68 `test_a_quarter_turn_is_the_same_footprint_turned_once() -> void`
- L71-73 `test_four_turns_return_the_shape_it_started_as() -> void`
- L76-78 `test_a_negative_turn_turns_anticlockwise() -> void`
- L81-83 `test_a_shape_round_trips_through_its_authored_rows() -> void`
- L87-94 `test_a_drop_is_refused_when_it_overlaps_or_leaves_the_grid() -> void`
- L97-101 `test_the_first_fit_reports_when_the_bag_is_full() -> void`
- L104-110 `test_moving_an_item_releases_the_cells_it_left() -> void`
- L113-118 `test_a_refused_move_leaves_the_item_where_it_was() -> void`
- L121-127 `test_an_item_handed_back_to_the_stash_grants_nothing() -> void`
- L130-141 `test_the_summary_reads_each_side_of_the_exchange_apart() -> void`
- L145-154 `test_a_recipe_needs_every_component_including_duplicates() -> void`
- L157-169 `test_crafting_consumes_the_parts_and_builds_the_upgrade() -> void`
- L172-182 `test_a_finished_item_that_cannot_fit_goes_to_the_stash_rather_than_vanishing() -> void`
- L185-190 `test_a_craft_the_parts_cannot_pay_for_changes_nothing() -> void`
- L225-230 `test_a_placed_item_reaches_both_allies() -> void`
- L233-238 `test_a_stashed_item_changes_nothing() -> void`
- L241-247 `test_an_enemy_scoped_item_touches_the_other_side() -> void`
- L250-255 `test_with_the_flag_off_the_bag_carries_nothing() -> void`

Private:
- L9-42 `_catalogue`
- L45-46 `_bag`
- L49-50 `_def`
- L194-212 `_run`
- L215-222 `_unit`

Uses: GameState, GridInventory, HookPipeline, InventoryLoadout, ItemDefinition, ItemShape, ModifierKeys, ModifierQuery, PlacedItem, Unit, UnitData
Used by: —
Loads: —

