<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/StoneTextTest.gd` — `class_name StoneTextTest` extends `GdUnitTestSuite`

`271` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the wording the inventory panel draws for a socketed item. The line is generated from the compiled mechanic, so these cases are what keeps it honest: the…

Sections: Fixtures · Public Methods

Public API:
- L128-129 `test_an_item_with_no_stones_reads_its_authored_line() -> void`
- L134-136 `test_the_authored_line_is_what_the_mechanic_generates() -> void` — The invariant the whole readout rests on: the line the catalogue promises is the line the mechanic actually prints. A hand edit to either half that forgets the…
- L141-145 `test_an_enemy_scoped_item_names_the_side_its_payload_lands_on() -> void` — The squad is the implicit subject of every line, so the one payload that lands on the other side names it - and a twist in the primary slot swaps the payoff wit…
- L149-152 `test_an_empower_stone_grows_the_mechanic_and_its_cap() -> void` — An empower stone grows the mechanic and the cap it climbs to, because both are what the item is.
- L157-160 `test_a_twist_stone_keeps_the_items_beat_and_swaps_its_payoff() -> void` — A twist keeps the beat and swaps the payoff: the blade still answers a card being played, and what it pays is the stone's line rather than the one the catalogue…
- L165-168 `test_a_support_stone_adds_to_the_beat_the_item_already_had() -> void` — A support stone only ever adds: the line it writes is the item's own beat with one more clause, never a second sentence about a different moment of the turn.
- L173-176 `test_a_support_stone_with_an_empty_primary_leaves_the_item_its_own_beat() -> void` — A support slot is additive even with the primary slot standing empty, which is the promise that makes an unfilled slot a decision rather than a hole.
- L180-183 `test_two_riders_of_one_kind_add_up() -> void` — Two riders that pay the same thing add up instead of repeating: one clause, the summed amount.
- L186-189 `test_an_echo_stone_states_the_second_chance_and_the_ceiling_it_raises() -> void`
- L194-197 `test_a_line_states_the_mechanic_and_leaves_the_numbers_to_the_stat_row() -> void` — What a proc has banked is a number, so it is drawn where every other number is - the stat row - rather than spliced into the sentence that describes the mechani…
- L200-206 `test_a_stone_says_what_it_does_in_each_role() -> void`
- L212-215 `test_an_empower_promises_the_depth_its_role_grows() -> void` — An empower promotes itself differently in each role, because the two roles grow different depths - a line that promised "numbers" from the primary slot would be…
- L220-223 `test_a_socket_hover_previews_the_item_with_that_stone_in_it() -> void` — A socket hover answers "what will this item read like", so it is the item's whole line with that stone already in the slot - not a sentence about the stone on i…
- L229-247 `test_every_shipped_completed_item_keeps_its_promise() -> void` — Every completed item the game ships promises a line in `items.json`, and the generator has to print that line back. A mechanic edit that forgets the copy - or c…
- L253-269 `test_a_shipped_stone_swaps_the_payoff_without_moving_the_beat() -> void` — The pair a player actually reaches for: a regen stone in the warblade's primary slot keeps the blade's beat and pays the stone's line, because the beat belongs…

Private:
- L16-28 `_blade`
- L32-44 `_aegis`
- L49-60 `_idol`
- L63-68 `_stone`
- L71-75 `_damage`
- L78-87 `_regen`
- L90-101 `_gloom`
- L104-108 `_luck`
- L111-114 `_row`
- L119-124 `_shipped`

Uses: DataLoader, ItemDefinition, StoneEffect, StoneText, Unit
Used by: —
Loads: —

