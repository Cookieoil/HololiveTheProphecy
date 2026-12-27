<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/DiffReviewAssertionTest.gd` — `class_name DiffReviewAssertionTest` extends `GdUnitTestSuite`

`235` lines · [back to the map](../../CODEBASE_MAP.md)

> Fixture tests for the assertion-strength rule behind Tools/review_diff.gd (`weakened_assertion`): a test-only diff that deletes an assertion or relaxes it to a…

Public API:
- L57-60 `test_relaxing_a_value_assertion_to_not_null_is_flagged() -> void`
- L63-72 `test_deleting_an_assertion_with_no_production_change_is_flagged() -> void`
- L75-94 `test_a_production_change_explains_an_assertion_update() -> void`
- L97-105 `test_tightening_an_assertion_is_not_flagged() -> void`
- L108-122 `test_non_assertion_or_quoted_mentions_are_not_counted() -> void`
- L125-132 `test_a_new_test_adding_assertions_is_not_flagged() -> void`
- L135-140 `test_weakened_assertion_is_advisory_until_strict() -> void`
- L143-156 `test_deleting_an_assertion_while_adding_a_test_elsewhere_is_flagged() -> void`
- L159-172 `test_a_new_test_above_a_relaxed_assertion_does_not_hide_it() -> void`
- L175-194 `test_a_tools_change_explains_an_assertion_update() -> void`
- L197-209 `test_helper_declarations_and_calls_named_assert_are_not_counted() -> void`
- L212-220 `test_adding_a_guard_above_a_kept_assertion_is_not_flagged() -> void`
- L223-234 `test_relaxing_one_of_two_assertions_in_a_block_is_flagged() -> void`

Private:
- L10-18 `_rules`
- L21-29 `_where`
- L32-33 `_review`
- L36-44 `_test_file_fixture`
- L47-54 `_relax_body`

Uses: CodeIndexParser, DiffReviewParser
Used by: —
Loads: —

