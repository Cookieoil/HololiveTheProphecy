<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/DiffReviewOwnerSummaryTest.gd` — `class_name DiffReviewOwnerSummaryTest` extends `GdUnitTestSuite`

`115` lines · [back to the map](../../CODEBASE_MAP.md)

> Fixture tests for the plain-English owner check Tools/DiffReviewFormatter.gd puts at the top of every review report. A solo owner who does not read code needs t…

Public API:
- L62-65 `test_a_trunk_change_asks_for_a_fresh_ai_review() -> void`
- L68-74 `test_a_leaf_screen_change_says_to_play_it_yourself() -> void`
- L77-81 `test_a_one_way_door_stops_before_merge() -> void`
- L84-88 `test_a_weakened_assertion_blocks_and_names_itself() -> void`
- L91-101 `test_a_feature_gated_change_names_the_kill_switch() -> void`
- L104-114 `test_an_empty_report_still_gets_a_verdict() -> void`

Private:
- L9-10 `_review`
- L13-22 `_trunk_fixture`
- L25-34 `_leaf_fixture`
- L37-46 `_deploy_fixture`
- L49-59 `_weakened_test_fixture`

Uses: DiffReviewFormatter, DiffReviewParser
Used by: —
Loads: —

