<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/PileSummaryTest.gd` — `class_name PileSummaryTest` extends `GdUnitTestSuite`

`58` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the read-only views the pile viewer renders (Core/PileSummary.gd). The draw pile is the one pile a viewer must not read back in order: its order is what t…

Public API:
- L17-26 `test_the_draw_pile_reads_lowest_first_and_leaves_the_deck_alone() -> void`
- L29-37 `test_a_buff_and_a_debuff_are_read_into_the_sort() -> void`
- L40-47 `test_the_discard_pile_reads_most_recent_first() -> void`
- L50-57 `test_the_counts_split_a_pile_by_value_and_parity() -> void`

Private:
- L10-14 `_values`

Uses: Card, PileSummary
Used by: —
Loads: —

