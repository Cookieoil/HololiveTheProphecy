<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/DiffReviewTautologyTest.gd` — `class_name DiffReviewTautologyTest` extends `GdUnitTestSuite`

`175` lines · [back to the map](../../CODEBASE_MAP.md)

> Fixture tests for the presence-only test rule behind Tools/review_diff.gd (`trivial_new_assertion`): a newly added `GDTest/` test whose only assertions prove a…

Public API:
- L45-54 `test_a_new_test_asserting_only_presence_is_flagged() -> void`
- L57-65 `test_a_new_test_with_a_value_assertion_is_not_flagged() -> void`
- L68-77 `test_a_new_test_with_one_weak_and_one_strong_assertion_is_not_flagged() -> void`
- L80-89 `test_a_new_test_with_no_assertion_stays_assertionless_not_trivial() -> void`
- L92-101 `test_an_edited_body_inside_an_existing_test_is_not_a_new_test() -> void`
- L104-113 `test_a_renamed_test_does_not_borrow_its_context_assertions() -> void`
- L116-125 `test_a_quoted_assertion_mention_does_not_count_as_a_strong_assertion() -> void`
- L128-139 `test_a_weak_assertion_in_a_non_test_file_is_out_of_scope() -> void`
- L142-150 `test_a_presence_matcher_chained_with_a_value_matcher_is_strong() -> void`
- L153-161 `test_a_message_override_on_a_presence_assertion_stays_weak() -> void`
- L164-174 `test_a_context_value_assertion_keeps_a_renamed_test_unflagged() -> void`

Private:
- L8-16 `_rules`
- L19-27 `_where`
- L30-31 `_review`
- L34-42 `_test_file_fixture`

Uses: CodeIndexParser, DiffReviewParser
Used by: —
Loads: —

