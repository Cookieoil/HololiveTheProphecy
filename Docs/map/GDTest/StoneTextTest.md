<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/StoneTextTest.gd` — `class_name StoneTextTest` extends `GdUnitTestSuite`

`216` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the wording the inventory panel draws for a socketed item. The line is generated from the compiled effect, so these cases are what keeps it honest: the sc…

Sections: Fixtures · Public Methods

Public API:
- L115-116 `test_an_item_with_no_stones_reads_its_authored_line() -> void`
- L121-123 `test_the_authored_line_is_what_the_mechanic_generates() -> void` — The invariant the whole readout rests on: the line the catalogue promises is the line the mechanic actually prints. A hand edit to either half that forgets the…
- L128-132 `test_an_enemy_scoped_item_names_whose_numbers_it_moves() -> void` — The squad is the implicit subject of every line, so the one item that speaks for the other side names it - and a stone socketed into it changes the mechanic wit…
- L136-139 `test_an_empower_stone_grows_the_mechanic_and_its_cap() -> void` — An empower stone grows the mechanic and the numbers under it, because both are what the item is.
- L144-147 `test_a_ride_stone_keeps_the_beat_the_item_already_had() -> void` — The line a rider writes is the item's own beat with one more clause - never a second sentence about a different moment of the turn.
- L150-153 `test_a_status_rider_reads_against_the_side_it_names() -> void`
- L157-160 `test_two_riders_of_one_kind_add_up() -> void` — Two riders that pay the same thing add up instead of repeating: one clause, the summed amount.
- L163-166 `test_an_echo_stone_states_the_second_chance_and_the_ceiling_it_raises() -> void`
- L170-173 `test_a_banked_number_shows_in_the_line() -> void` — A permanent number a proc banked is part of what the item does now, so the line grows with it.
- L176-182 `test_a_stone_says_what_it_does_in_each_role() -> void`
- L187-190 `test_a_socket_hover_previews_the_item_with_that_stone_in_it() -> void` — A socket hover answers "what will this item read like", so it is the item's whole line with that stone already in the slot - not a sentence about the stone on i…
- L196-214 `test_every_shipped_completed_item_keeps_its_promise() -> void` — Every completed item the game ships promises a line in `items.json`, and the generator has to print that line back. A mechanic edit that forgets the copy - or c…

Private:
- L13-25 `_blade`
- L29-41 `_aegis`
- L46-57 `_idol`
- L60-65 `_stone`
- L68-72 `_damage`
- L75-85 `_regen`
- L88-98 `_gloom`
- L101-105 `_luck`
- L108-111 `_row`

Uses: DataLoader, ItemDefinition, StoneEffect, StoneText, Unit
Used by: —
Loads: —

