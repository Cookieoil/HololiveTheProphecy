<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/ItemSocketTest.gd` — `class_name ItemSocketTest` extends `GdUnitTestSuite`

`495` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the compositional socket system in `Core/Inventory/`: a finished item is a skeleton, a stone is an operator on it, and the socket row is the program the t…

Sections: Fixtures · Helpers · Slots · Socketing · Twists · Support · What a socketed stone does in combat

Public API:
- L180-185 `test_a_finished_item_offers_the_slots_it_declares() -> void`
- L188-194 `test_a_placed_item_carries_the_slots_its_definition_declares() -> void`
- L197-206 `test_a_crafted_item_arrives_with_its_slots_open() -> void`
- L210-219 `test_socketing_a_stone_takes_it_out_of_the_tray() -> void`
- L222-229 `test_a_socketed_stone_is_not_a_free_component() -> void`
- L232-239 `test_a_socketed_stone_cannot_be_moved_or_stashed_on_its_own() -> void`
- L242-252 `test_taking_a_stone_back_returns_it_to_the_tray() -> void`
- L255-265 `test_a_full_socket_row_refuses_another_stone() -> void`
- L268-276 `test_crafting_hands_back_the_stones_a_component_was_carrying() -> void`
- L283-289 `test_a_primary_stone_grows_the_items_own_numbers() -> void` — The point of the primary slot: the stone twists the item instead of replacing it. A blade's six damage becomes nine, and the operator never learns the word "bla…
- L294-306 `test_the_same_stone_twists_two_items_differently() -> void` — The same stone, the same operator, a different item - and a different mechanic out the other end. That is the property an item-keyed table could never have: the…
- L311-320 `test_a_convert_stone_sizes_its_payload_from_the_host() -> void` — A convert stone turns the skeleton's weight into its own payload, so a heavier item converts into more of it: six damage of blade is six healing, five points of…
- L327-333 `test_a_support_stone_compounds_on_the_primary() -> void` — A support stone compounds: it grows what the row already built and then adds its own flat number, which is why socketing order is a build decision rather than a…
- L336-345 `test_three_stones_stack_in_socket_order() -> void`
- L350-362 `test_a_support_stone_rides_the_primary_mechanic() -> void` — A rider rides: the regen stone in a later slot does not start a mechanic of its own, it lands on the proc the primary slot already installed.
- L367-380 `test_a_support_stone_alone_opens_its_own_round_start_line() -> void` — With nothing to ride, a support stone still has to do something: it opens the row's own round-start line instead of vanishing.
- L385-401 `test_an_echo_stone_widens_the_rows_proc_and_its_cap() -> void` — An echo stone widens the proc it lands on and doubles down on it: the cap grows, and the same roll gets a second chance to fire.
- L406-413 `test_a_convert_stone_heals_every_ally_at_round_start() -> void`
- L416-421 `test_a_convert_stone_puts_its_status_on_the_side_it_names() -> void`
- L426-440 `test_a_growth_proc_banks_a_permanent_stat_up_to_its_cap() -> void` — A growth proc turns hits into a permanent number, banked on the instance so the rebuild every bag change causes cannot eat it - and capped, so one item cannot g…
- L446-452 `test_a_growth_proc_on_max_hp_raises_the_unit_that_took_the_hit() -> void` — The same proc can grow a unit instead of a stat: `max_hp` is the one entry that lands on the board, because a hit that grows a stat the item owns and a hit that…
- L457-466 `test_an_echo_proc_pays_out_twice_on_one_hit() -> void` — Two procs on one row are one proc plus an echo: the same roll fires twice, so one hit pays out twice as much. That is the support-slot payoff a "smaller bonus"…
- L471-481 `test_a_proc_fires_only_on_the_beat_its_trigger_names() -> void` — The trigger vocabulary is what a stone picks its beat from: the same growth block that fires on a wave start stays silent when the turn starts, with no branch a…
- L486-493 `test_a_banked_number_reaches_the_squad_totals() -> void` — A permanent number a proc banked is a number the item resolves with, so the squad strip and the damage the board actually deals cannot disagree.

Private:
- L13-83 `_catalogue`
- L86-90 `_stone`
- L93-94 `_def`
- L97-98 `_bag`
- L102-103 `_host`
- L106-110 `_socket`
- L113-118 `_numbers`
- L121-122 `_amount`
- L125-132 `_unit`
- L136-145 `_board`
- L149-156 `_board_with`
- L161-175 `_heal_of`

Uses: CombatModifier, CompiledItemEffect, GameState, GridInventory, HookEvent, HookPipeline, ItemDefinition, ItemModifier, ModifierKeys, PlacedItem, StoneEffect, Unit, UnitData
Used by: —
Loads: —

