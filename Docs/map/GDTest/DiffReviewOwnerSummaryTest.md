<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/DiffReviewOwnerSummaryTest.gd` — `class_name DiffReviewOwnerSummaryTest` extends `GdUnitTestSuite`

`221` lines · [back to the map](../../CODEBASE_MAP.md)

> Fixture tests for the plain-English owner check Tools/DiffReviewFormatter.gd puts at the top of every review report. A solo owner who does not read code needs t…

Public API:
- L116-119 `test_a_trunk_change_asks_for_a_fresh_ai_review() -> void`
- L122-128 `test_a_leaf_screen_change_says_to_play_it_yourself() -> void`
- L131-135 `test_a_one_way_door_stops_before_merge() -> void`
- L138-142 `test_a_weakened_assertion_blocks_and_names_itself() -> void`
- L145-155 `test_a_feature_gated_change_names_the_kill_switch() -> void`
- L158-164 `test_a_faked_ui_click_blocks_under_strict_and_says_so() -> void`
- L167-173 `test_a_safety_gate_change_asks_for_a_fresh_review() -> void`
- L176-180 `test_a_ci_workflow_edit_counts_as_a_safety_gate_change() -> void`
- L183-187 `test_gate_scripts_the_runbook_names_count_as_safety_gates() -> void`
- L190-195 `test_an_ordinary_leaf_change_does_not_claim_a_gate_change() -> void`
- L198-208 `test_an_empty_report_still_gets_a_verdict() -> void`
- L211-220 `test_every_listed_safety_gate_resolves_to_a_real_path() -> void`

Private:
- L9-10 `_review`
- L13-22 `_trunk_fixture`
- L25-34 `_leaf_fixture`
- L37-46 `_deploy_fixture`
- L49-59 `_weakened_test_fixture`
- L62-71 `_fake_click_fixture`
- L74-83 `_gate_fixture`
- L86-95 `_workflow_fixture`
- L98-107 `_arch_lint_fixture`
- L110-113 `_exists`

Uses: DiffReviewFormatter, DiffReviewParser
Used by: —
Loads: res://

