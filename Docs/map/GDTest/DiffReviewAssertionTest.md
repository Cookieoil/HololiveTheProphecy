<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/DiffReviewAssertionTest.gd` — `class_name DiffReviewAssertionTest` extends `GdUnitTestSuite`

`242` lines · [back to the map](../../CODEBASE_MAP.md)

> Fixture tests for the assertion-strength rule behind Tools/review_diff.gd (`weakened_assertion`): a test-only diff that deletes an assertion or relaxes it to a…

Public API:
- L57-60 `test_relaxing_a_value_assertion_to_not_null_is_flagged() -> void`
- L63-72 `test_deleting_an_assertion_with_no_production_change_is_flagged() -> void`
- L105-107 `test_a_production_change_does_not_hide_a_relaxed_matcher() -> void`
- L110-118 `test_a_production_change_explains_a_deleted_assertion() -> void`
- L121-129 `test_tightening_an_assertion_is_not_flagged() -> void`
- L132-146 `test_non_assertion_or_quoted_mentions_are_not_counted() -> void`
- L149-156 `test_a_new_test_adding_assertions_is_not_flagged() -> void`
- L159-164 `test_weakened_assertion_is_advisory_until_strict() -> void`
- L167-180 `test_deleting_an_assertion_while_adding_a_test_elsewhere_is_flagged() -> void`
- L183-196 `test_a_new_test_above_a_relaxed_assertion_does_not_hide_it() -> void`
- L199-201 `test_a_tools_change_does_not_hide_a_relaxed_matcher() -> void`
- L204-216 `test_helper_declarations_and_calls_named_assert_are_not_counted() -> void`
- L219-227 `test_adding_a_guard_above_a_kept_assertion_is_not_flagged() -> void`
- L230-241 `test_relaxing_one_of_two_assertions_in_a_block_is_flagged() -> void`

Private:
- L10-18 `_rules`
- L21-29 `_where`
- L32-33 `_review`
- L36-44 `_test_file_fixture`
- L47-54 `_relax_body`
- L75-92 `_changed_code_fixture`
- L95-102 `_relaxed_fixture`

Uses: CodeIndexParser, DiffReviewParser
Used by: —
Loads: —

