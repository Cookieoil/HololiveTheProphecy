<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/ItemSocketTest.gd` — `class_name ItemSocketTest` extends `GdUnitTestSuite`

`571` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the compositional socket system in `Core/Inventory/`: a finished item is a skeleton, a stone is an operator on it, and the socket row is the program the t…

Sections: Fixtures · Helpers · Slots · Socketing · Mechanics · Support · What a completed item does in combat

Public API:
- L222-227 `test_a_finished_item_offers_the_slots_it_declares() -> void`
- L230-236 `test_a_placed_item_carries_the_slots_its_definition_declares() -> void`
- L239-248 `test_a_crafted_item_arrives_with_its_slots_open() -> void`
- L252-261 `test_socketing_a_stone_takes_it_out_of_the_tray() -> void`
- L264-271 `test_a_socketed_stone_is_not_a_free_component() -> void`
- L274-281 `test_a_socketed_stone_cannot_be_moved_or_stashed_on_its_own() -> void`
- L284-294 `test_taking_a_stone_back_returns_it_to_the_tray() -> void`
- L297-307 `test_a_full_socket_row_refuses_another_stone() -> void`
- L310-318 `test_crafting_hands_back_the_stones_a_component_was_carrying() -> void`
- L325-339 `test_a_primary_stone_grows_the_items_own_numbers() -> void` — The point of the primary slot: the stone rewrites the mechanic the item already had, so a blade's four damage becomes six and its climb gets steeper, and the op…
- L344-356 `test_the_same_stone_rewrites_two_items_differently() -> void` — The same stone, the same operator, a different item - and a different mechanic out the other end, because the mechanism it found there was a different one.
- L361-375 `test_a_twist_stone_lands_on_the_beat_it_names() -> void` — A twist writes the mechanic: the primary slot moves the item onto the beat the block names and carries the item's own payoff with it, so the item is never weake…
- L380-393 `test_a_ride_stone_alone_opens_its_own_line() -> void` — An item with no mechanic of its own leaves the rider nowhere to land, so the rider opens the row's own round-start line instead of vanishing.
- L398-413 `test_two_riders_of_one_kind_add_up() -> void` — Two riders that pay the same thing are one clause with their amounts added, so a second Gloom stone deepens the debuff instead of naming it twice.
- L420-426 `test_a_support_stone_compounds_on_the_primary() -> void` — A support stone compounds on whatever the row already built, which is why socketing order is a build decision rather than a cosmetic one: the blade's grown six…
- L429-438 `test_three_stones_stack_in_socket_order() -> void`
- L443-463 `test_an_echo_stone_widens_the_rows_ceiling_and_its_second_roll() -> void` — An echo stone widens the mechanic it lands on and doubles down on it: the ceiling grows, and the same roll gets a second chance to fire.
- L470-477 `test_a_completed_item_reacts_on_its_own_beat() -> void` — A completed item's mechanic runs through the same pipeline with no stone in it at all: the choir's round-start heal is the reason a player buys the choir.
- L482-489 `test_a_support_stone_pays_out_on_the_items_own_beat() -> void` — A support stone pays out on the beat its host owns: the choir's heal and the stone's Gloom both land at round start, because a support slot adds and moves nothi…
- L494-503 `test_a_twist_stone_moves_the_item_off_its_old_beat() -> void` — A twist moves the mechanic, so the beat the item used to answer goes quiet and the one the stone named takes over - with no branch anywhere for either case.
- L508-520 `test_a_growth_mechanic_banks_a_permanent_stat_up_to_its_cap() -> void` — A growth mechanic turns the beat into a permanent number, banked on the instance so the rebuild every bag change causes cannot eat it - and capped, so one item…
- L525-531 `test_a_growth_mechanic_on_max_hp_raises_the_unit_that_took_the_hit() -> void` — `max_hp` is the one growth that lands on the board instead of on the item, because a hit that grows a number the item owns and a hit that grows the ally that to…
- L536-544 `test_an_echo_stone_pays_the_mechanic_out_twice_on_one_beat() -> void` — An echo stone makes the mechanic fire twice on one roll, which is the payoff a support slot has to deliver: the blade's climb gains two on the one card instead…
- L549-558 `test_a_mechanic_fires_only_on_the_beat_its_item_names() -> void` — The beat is the item's, not the stone's: a mechanic that grew on a wave start stays silent when the turn starts, with no branch anywhere for either case.
- L563-569 `test_a_banked_number_reaches_the_squad_totals() -> void` — A permanent number a mechanic banked is a number the item resolves with, so the squad strip and the damage the board actually deals cannot disagree.

Private:
- L14-19 `_catalogue`
- L22-89 `_equipment`
- L92-125 `_stones`
- L128-132 `_stone`
- L135-136 `_def`
- L139-140 `_bag`
- L144-145 `_host`
- L148-152 `_socket`
- L155-160 `_numbers`
- L163-164 `_amount`
- L167-174 `_unit`
- L178-187 `_board`
- L191-198 `_board_with`
- L203-217 `_heal_of`

Uses: CombatModifier, CompiledItemEffect, GameState, GridInventory, HookEvent, HookPipeline, ItemDefinition, ItemModifier, ModifierKeys, PlacedItem, StoneEffect, Unit, UnitData
Used by: —
Loads: —

