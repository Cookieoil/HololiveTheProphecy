<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/StoneTextTest.gd` — `class_name StoneTextTest` extends `GdUnitTestSuite`

`265` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the wording the inventory panel draws for a socketed item. The line is generated from the compiled mechanic, so these cases are what keeps it honest: the…

Sections: Fixtures · Public Methods

Public API:
- L122-123 `test_an_item_with_no_stones_reads_its_authored_line() -> void`
- L128-130 `test_the_authored_line_is_what_the_mechanic_generates() -> void` — The invariant the whole readout rests on: the line the catalogue promises is the line the mechanic actually prints. A hand edit to either half that forgets the…
- L135-139 `test_an_enemy_scoped_item_names_the_side_its_payload_lands_on() -> void` — The squad is the implicit subject of every line, so the one payload that lands on the other side names it - and a twist in the primary slot swaps the payoff wit…
- L143-146 `test_an_empower_stone_grows_the_mechanic_and_its_cap() -> void` — An empower stone grows the mechanic and the cap it climbs to, because both are what the item is.
- L151-154 `test_a_twist_stone_keeps_the_items_beat_and_swaps_its_payoff() -> void` — A twist keeps the beat and swaps the payoff: the blade still answers a card being played, and what it pays is the stone's line rather than the one the catalogue…
- L159-162 `test_a_support_stone_adds_to_the_beat_the_item_already_had() -> void` — A support stone only ever adds: the line it writes is the item's own beat with one more clause, never a second sentence about a different moment of the turn.
- L167-170 `test_a_support_stone_with_an_empty_primary_leaves_the_item_its_own_beat() -> void` — A support slot is additive even with the primary slot standing empty, which is the promise that makes an unfilled slot a decision rather than a hole.
- L174-177 `test_two_riders_of_one_kind_add_up() -> void` — Two riders that pay the same thing add up instead of repeating: one clause, the summed amount.
- L180-183 `test_an_echo_stone_states_the_second_chance_and_the_ceiling_it_raises() -> void`
- L188-191 `test_a_line_states_the_mechanic_and_leaves_the_numbers_to_the_stat_row() -> void` — What a proc has banked is a number, so it is drawn where every other number is - the stat row - rather than spliced into the sentence that describes the mechani…
- L194-200 `test_a_stone_says_what_it_does_in_each_role() -> void`
- L206-209 `test_an_empower_promises_the_depth_its_role_grows() -> void` — An empower promotes itself differently in each role, because the two roles grow different depths - a line that promised "numbers" from the primary slot would be…
- L214-217 `test_a_socket_hover_previews_the_item_with_that_stone_in_it() -> void` — A socket hover answers "what will this item read like", so it is the item's whole line with that stone already in the slot - not a sentence about the stone on i…
- L223-241 `test_every_shipped_completed_item_keeps_its_promise() -> void` — Every completed item the game ships promises a line in `items.json`, and the generator has to print that line back. A mechanic edit that forgets the copy - or c…
- L247-263 `test_a_shipped_stone_swaps_the_payoff_without_moving_the_beat() -> void` — The pair a player actually reaches for: a regen stone in the warblade's primary slot keeps the blade's beat and pays the stone's line, because the beat belongs…

Private:
- L15-27 `_blade`
- L30-42 `_aegis`
- L45-56 `_idol`
- L59-64 `_stone`
- L67-71 `_damage`
- L74-83 `_regen`
- L86-97 `_gloom`
- L100-104 `_luck`
- L107-110 `_row`
- L113-118 `_shipped`

Uses: DataLoader, ItemDefinition, StoneEffect, StoneText, Unit
Used by: —
Loads: —

