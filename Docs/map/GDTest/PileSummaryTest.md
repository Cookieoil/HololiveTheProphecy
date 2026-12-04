<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/PileSummaryTest.gd` — `class_name PileSummaryTest` extends `GdUnitTestSuite`

`128` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the read-only views the pile viewer renders (Core/PileSummary.gd). The draw pile is the one pile a viewer must not read back in order: its order is what t…

Public API:
- L17-26 `test_the_draw_pile_reads_lowest_first_and_leaves_the_deck_alone() -> void`
- L29-37 `test_a_buff_and_a_debuff_are_read_into_the_sort() -> void`
- L40-47 `test_the_discard_pile_reads_most_recent_first() -> void`
- L50-57 `test_the_counts_split_a_pile_by_value_and_parity() -> void`
- L60-67 `test_a_value_sort_reads_from_either_end() -> void`
- L70-76 `test_a_parity_sort_groups_the_two_skills_and_flips_with_the_direction() -> void`
- L79-95 `test_a_merge_sort_reads_the_ladder_from_either_end() -> void`
- L98-108 `test_a_discard_chronology_reads_the_newest_card_either_way_round() -> void`
- L111-120 `test_a_draw_pile_refuses_the_chronology_it_must_never_print() -> void`
- L123-127 `test_a_new_sort_opens_at_the_end_a_player_reads_first() -> void`

Private:
- L10-14 `_values`

Uses: Card, PileSummary
Used by: —
Loads: —

