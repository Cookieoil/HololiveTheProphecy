<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/ItemSocketTest.gd` — `class_name ItemSocketTest` extends `GdUnitTestSuite`

`631` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the compositional socket system in `Core/Inventory/`: a finished item is a skeleton, a stone is an operator on it, and the socket row is the program the t…

Sections: Fixtures · Helpers · Slots · Socketing · Mechanics · Support · What a completed item does in combat

Public API:
- L237-242 `test_a_finished_item_offers_the_slots_it_declares() -> void`
- L245-251 `test_a_placed_item_carries_the_slots_its_definition_declares() -> void`
- L254-263 `test_a_crafted_item_arrives_with_its_slots_open() -> void`
- L267-276 `test_socketing_a_stone_takes_it_out_of_the_tray() -> void`
- L279-286 `test_a_socketed_stone_is_not_a_free_component() -> void`
- L289-296 `test_a_socketed_stone_cannot_be_moved_or_stashed_on_its_own() -> void`
- L299-309 `test_taking_a_stone_back_returns_it_to_the_tray() -> void`
- L312-322 `test_a_full_socket_row_refuses_another_stone() -> void`
- L325-333 `test_crafting_hands_back_the_stones_a_component_was_carrying() -> void`
- L340-354 `test_a_primary_stone_grows_the_items_own_numbers() -> void` — The point of the primary slot: the stone rewrites the mechanic the item already had, so a blade's four damage becomes six and its climb gets steeper, and the op…
- L359-371 `test_the_same_stone_rewrites_two_items_differently() -> void` — The same stone, the same operator, a different item - and a different mechanic out the other end, because the mechanism it found there was a different one.
- L376-392 `test_a_twist_stone_keeps_the_items_beat_and_replaces_its_payoff() -> void` — A twist swaps what the mechanic pays and keeps the beat it paid on: the blade still answers a card being played, and it pays the stone's heal instead of the dam…
- L397-410 `test_a_ride_stone_alone_opens_its_own_line() -> void` — An item with no mechanic of its own leaves the rider nowhere to land, so the rider opens the row's own round-start line instead of vanishing.
- L415-430 `test_two_riders_of_one_kind_add_up() -> void` — Two riders that pay the same thing are one clause with their amounts added, so a second Gloom stone deepens the debuff instead of naming it twice.
- L437-443 `test_a_support_stone_compounds_on_the_primary() -> void` — A support stone compounds on whatever the row already built, which is why socketing order is a build decision rather than a cosmetic one: the blade's grown six…
- L446-455 `test_three_stones_stack_in_socket_order() -> void`
- L460-480 `test_an_echo_stone_widens_the_rows_ceiling_and_its_second_roll() -> void` — An echo stone widens the mechanic it lands on and doubles down on it: the ceiling grows, and the same roll gets a second chance to fire.
- L485-498 `test_a_support_empower_grows_the_numbers_and_leaves_the_payoff_alone() -> void` — The two slots grow different depths, which is what makes them two slots: a support empower turns the item's always-on numbers and leaves its mechanic paying exa…
- L505-522 `test_no_shipped_stone_buys_the_same_thing_from_either_slot() -> void` — The defect this holds down: `damage_stone` promised +50% from the primary slot and +25% from a support slot, and on a one- or two-point number both round up to…
- L529-536 `test_a_completed_item_reacts_on_its_own_beat() -> void` — A completed item's mechanic runs through the same pipeline with no stone in it at all: the choir's round-start heal is the reason a player buys the choir.
- L541-548 `test_a_support_stone_pays_out_on_the_items_own_beat() -> void` — A support stone pays out on the beat its host owns: the choir's heal and the stone's Gloom both land at round start, because a support slot adds and moves nothi…
- L554-563 `test_a_twist_stone_pays_its_effect_on_the_beat_the_item_already_owned() -> void` — A twist keeps the beat, so the choir still pays out at round start - with the stone's Gloom instead of its heal, and nothing at all on a beat the stone would ot…
- L568-580 `test_a_growth_mechanic_banks_a_permanent_stat_up_to_its_cap() -> void` — A growth mechanic turns the beat into a permanent number, banked on the instance so the rebuild every bag change causes cannot eat it - and capped, so one item…
- L585-591 `test_a_growth_mechanic_on_max_hp_raises_the_unit_that_took_the_hit() -> void` — `max_hp` is the one growth that lands on the board instead of on the item, because a hit that grows a number the item owns and a hit that grows the ally that to…
- L596-604 `test_an_echo_stone_pays_the_mechanic_out_twice_on_one_beat() -> void` — An echo stone makes the mechanic fire twice on one roll, which is the payoff a support slot has to deliver: the blade's climb gains two on the one card instead…
- L609-618 `test_a_mechanic_fires_only_on_the_beat_its_item_names() -> void` — The beat is the item's, not the stone's: a mechanic that grew on a wave start stays silent when the turn starts, with no branch anywhere for either case.
- L623-629 `test_a_banked_number_reaches_the_squad_totals() -> void` — A permanent number a mechanic banked is a number the item resolves with, so the squad strip and the damage the board actually deals cannot disagree.

Private:
- L11-16 `_catalogue`
- L19-86 `_equipment`
- L89-122 `_stones`
- L125-129 `_stone`
- L132-133 `_def`
- L136-137 `_bag`
- L140-141 `_host`
- L144-148 `_socket`
- L151-156 `_numbers`
- L159-160 `_amount`
- L163-170 `_unit`
- L173-182 `_board`
- L185-192 `_board_with`
- L196-210 `_heal_of`
- L213-224 `_shipped_catalogue`
- L227-232 `_signature`

Uses: CombatModifier, CompiledItemEffect, DataLoader, GameState, GridInventory, HookEvent, HookPipeline, ItemDefinition, ItemModifier, ModifierKeys, PlacedItem, StoneEffect, StoneText, Unit, UnitData
Used by: —
Loads: —

