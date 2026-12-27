<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/DiffReviewOwnerSummaryTest.gd` — `class_name DiffReviewOwnerSummaryTest` extends `GdUnitTestSuite`

`183` lines · [back to the map](../../CODEBASE_MAP.md)

> Fixture tests for the plain-English owner check Tools/DiffReviewFormatter.gd puts at the top of every review report. A solo owner who does not read code needs t…

Public API:
- L98-101 `test_a_trunk_change_asks_for_a_fresh_ai_review() -> void`
- L104-110 `test_a_leaf_screen_change_says_to_play_it_yourself() -> void`
- L113-117 `test_a_one_way_door_stops_before_merge() -> void`
- L120-124 `test_a_weakened_assertion_blocks_and_names_itself() -> void`
- L127-137 `test_a_feature_gated_change_names_the_kill_switch() -> void`
- L140-145 `test_a_faked_ui_click_blocks_under_strict_and_says_so() -> void`
- L148-154 `test_a_safety_gate_change_asks_for_a_fresh_review() -> void`
- L157-161 `test_a_ci_workflow_edit_counts_as_a_safety_gate_change() -> void`
- L164-169 `test_an_ordinary_leaf_change_does_not_claim_a_gate_change() -> void`
- L172-182 `test_an_empty_report_still_gets_a_verdict() -> void`

Private:
- L9-10 `_review`
- L13-22 `_trunk_fixture`
- L25-34 `_leaf_fixture`
- L37-46 `_deploy_fixture`
- L49-59 `_weakened_test_fixture`
- L62-71 `_fake_click_fixture`
- L74-83 `_gate_fixture`
- L86-95 `_workflow_fixture`

Uses: DiffReviewFormatter, DiffReviewParser
Used by: —
Loads: —

