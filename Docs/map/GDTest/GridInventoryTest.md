<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/GridInventoryTest.gd` — `class_name GridInventoryTest` extends `GdUnitTestSuite`

`250` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the shared bag in `Core/Inventory/`: the footprints a shape turns into, the overlap rules that decide whether a drop is allowed, the League-shaped recipes…

Sections: Fixtures · Shapes · Placement · Crafting · Combat

Public API:
- L57-59 `test_a_shape_keeps_the_gaps_it_was_drawn_with() -> void`
- L62-64 `test_a_shape_is_shifted_so_its_smallest_cell_sits_at_the_origin() -> void`
- L67-71 `test_a_quarter_turn_is_the_same_footprint_turned_once() -> void`
- L74-76 `test_four_turns_return_the_shape_it_started_as() -> void`
- L79-81 `test_a_negative_turn_turns_anticlockwise() -> void`
- L84-86 `test_a_shape_round_trips_through_its_authored_rows() -> void`
- L90-97 `test_a_drop_is_refused_when_it_overlaps_or_leaves_the_grid() -> void`
- L100-104 `test_the_first_fit_reports_when_the_bag_is_full() -> void`
- L107-113 `test_moving_an_item_releases_the_cells_it_left() -> void`
- L116-121 `test_a_refused_move_leaves_the_item_where_it_was() -> void`
- L124-130 `test_an_item_handed_back_to_the_stash_grants_nothing() -> void`
- L134-143 `test_a_recipe_needs_every_component_including_duplicates() -> void`
- L146-158 `test_crafting_consumes_the_parts_and_builds_the_upgrade() -> void`
- L161-172 `test_a_finished_item_that_cannot_fit_goes_to_the_stash_rather_than_vanishing() -> void`
- L175-180 `test_a_craft_the_parts_cannot_pay_for_changes_nothing() -> void`
- L217-222 `test_a_placed_item_reaches_both_allies() -> void`
- L225-231 `test_a_stashed_item_changes_nothing() -> void`
- L234-240 `test_an_enemy_scoped_item_touches_the_other_side() -> void`
- L243-248 `test_with_the_flag_off_the_bag_carries_nothing() -> void`

Private:
- L11-44 `_catalogue`
- L47-48 `_bag`
- L52-53 `_def`
- L186-204 `_run`
- L207-214 `_unit`

Uses: GameState, GridInventory, HookPipeline, InventoryLoadout, ItemDefinition, ItemShape, ModifierQuery, PlacedItem, Unit, UnitData
Used by: —
Loads: —

