<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/DiffReviewSliceTest.gd` — `class_name DiffReviewSliceTest` extends `GdUnitTestSuite`

`228` lines · [back to the map](../../CODEBASE_MAP.md)

> Fixture tests for the shallow-slicing rule behind Tools/review_diff.gd (`shallow_slice`): a brand-new `*Helper`/`*Binding` file, or a new script whose public me…

Public API:
- L58-67 `test_a_new_helper_file_is_flagged_as_a_shallow_slice() -> void`
- L70-77 `test_a_new_binding_file_is_flagged_as_a_shallow_slice() -> void`
- L80-84 `test_a_new_script_of_passthrough_methods_is_flagged() -> void`
- L97-100 `test_a_passthrough_script_blocks_under_strict() -> void`
- L103-112 `test_a_helper_name_is_not_blocking_under_strict() -> void`
- L115-119 `test_a_helper_of_passthroughs_is_blocked_under_strict() -> void`
- L122-133 `test_a_new_script_with_real_bodies_is_not_flagged() -> void`
- L136-138 `test_three_passthrough_methods_stay_under_the_ratio_floor() -> void`
- L141-160 `test_a_mixed_script_below_the_ratio_is_not_flagged() -> void`
- L163-170 `test_a_test_file_named_helper_is_out_of_scope() -> void`
- L173-197 `test_a_wrapped_signature_passthrough_still_counts() -> void`
- L200-210 `test_editing_an_existing_helper_is_not_a_new_slice() -> void`
- L213-227 `test_inline_body_passthroughs_are_counted() -> void`

Private:
- L8-16 `_rules`
- L19-27 `_where`
- L30-31 `_review`
- L34-45 `_new_file_fixture`
- L48-55 `_passthrough_body`
- L87-94 `_blocking_rules`

Uses: CodeIndexParser, DiffReviewParser
Used by: —
Loads: —

