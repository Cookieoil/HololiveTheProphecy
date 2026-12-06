<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/StoneTextTest.gd` — `class_name StoneTextTest` extends `GdUnitTestSuite`

`107` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the wording the inventory panel draws for a socketed item. The line is generated from the compiled effect, so these cases are what keeps it honest: the sc…

Sections: Fixtures · Public Methods

Public API:
- L57-58 `test_an_item_with_no_stones_reads_its_authored_line() -> void`
- L61-62 `test_an_amplify_stone_reads_as_a_bigger_number() -> void`
- L65-68 `test_a_convert_stone_reads_as_a_round_start_line() -> void`
- L71-74 `test_a_status_convert_reads_against_the_side_it_names() -> void`
- L79-82 `test_a_growth_proc_states_its_chance_and_its_cap() -> void` — A proc states its chance, its step and its cap on the same line, because a number the item will keep growing is meaningless without the ceiling it grows to.
- L85-92 `test_an_echo_stone_states_the_second_chance_it_adds() -> void`
- L96-99 `test_a_banked_number_shows_in_the_line() -> void` — A permanent number a proc banked is part of what the item does now, so the line grows with it.
- L102-105 `test_a_stone_says_what_it_does_in_each_role() -> void`

Private:
- L10-14 `_blade`
- L17-22 `_stone`
- L25-26 `_amplify`
- L29-33 `_regen`
- L36-40 `_gloom`
- L43-47 `_luck`
- L50-53 `_row`

Uses: ItemDefinition, StoneEffect, StoneText, Unit
Used by: —
Loads: —

