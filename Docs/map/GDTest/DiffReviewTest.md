<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/DiffReviewTest.gd` — `class_name DiffReviewTest` extends `GdUnitTestSuite`

`897` lines · [back to the map](../../CODEBASE_MAP.md)

> Fixture tests for the review layer behind Tools/review_diff.gd: the rules in Tools/DiffReviewParser.gd and the rendering in Tools/DiffReviewFormatter.gd. Each f…

Public API:
- L123-129 `test_parse_diff_reads_paths_counts_and_lines() -> void`
- L132-135 `test_hunk_start_line_reads_the_new_file_side() -> void`
- L138-142 `test_banned_patterns_are_reported_on_the_added_line() -> void`
- L145-149 `test_a_changed_script_without_its_test_is_flagged() -> void`
- L152-157 `test_an_undocumented_public_function_is_flagged_only_without_a_doc_line() -> void`
- L164-166 `test_a_renamed_signature_is_not_a_new_undocumented_function() -> void` — Renaming a parameter is not new API. The doc above the signature is still there, so the rule has to read the line that survives above the addition instead of th…
- L169-176 `test_core_purity_is_advisory_until_strict() -> void`
- L179-189 `test_a_todo_in_added_code_is_flagged() -> void`
- L193-233 `test_a_quoted_marker_or_a_docs_line_is_not_a_todo() -> void` — The marker naming the rule (and a docs page quoting it) is not a leftover TODO.
- L236-240 `test_markdown_report_lists_the_findings() -> void`
- L247-260 `test_a_test_that_fakes_the_click_is_flagged() -> void` — A test that fakes a UI interaction - emitting the signal or calling the handler - never runs the engine's hit test, so it cannot see a backdrop over the button…
- L263-273 `test_a_widget_handling_its_own_gui_input_is_not_flagged() -> void`
- L276-286 `test_a_quoted_bypass_call_is_not_flagged() -> void`
- L292-303 `test_a_fixture_defining_the_handler_is_not_flagged() -> void` — A test fixture that *defines* the handler is writing the widget, not driving one: the rule is about a test faking an interaction, and a false positive here woul…
- L306-338 `test_a_test_may_wait_for_a_layout_frame_but_shipped_code_may_not() -> void`
- L341-347 `test_a_scene_change_asks_for_the_interaction_proof_too() -> void`
- L351-371 `test_a_banned_pattern_inside_a_string_literal_is_not_flagged() -> void` — A fixture that feeds the parser a banned-looking string is data, not a call.
- L375-385 `test_a_banned_pattern_documented_in_markdown_is_not_flagged() -> void` — Documentation mentions the ban on purpose; only GDScript can call the API.
- L389-399 `test_test_suite_methods_are_not_treated_as_public_api() -> void` — GDScript has no private tests, so a suite's method names are not "new API surface".
- L480-489 `test_review_tier_covers_folders_files_and_measured_fan_in() -> void`
- L505-509 `test_oversize_counts_source_churn_but_not_regenerated_docs() -> void`
- L512-543 `test_a_docs_mention_of_the_flag_registry_is_not_a_feature_gate() -> void`
- L546-550 `test_fan_in_from_map_reads_the_used_by_line() -> void`
- L553-556 `test_blast_radius_follows_the_trunk_rule() -> void`
- L559-562 `test_markdown_report_leads_with_the_blast_radius() -> void`
- L567-582 `test_a_blank_line_inside_a_new_test_does_not_hide_its_assertion() -> void` — A blank line between arrange and act must not be read as the end of the test: every suite here writes it that way, and the rule is blocking under --strict.
- L588-604 `test_a_rewritten_test_keeps_the_assertion_its_new_body_adds() -> void` — A test rewritten in place keeps the assertion its new body adds, even though the body the diff shows mixes unchanged and removed lines: the rule walks the body'…
- L609-623 `test_a_rewrite_that_drops_its_assertion_is_flagged() -> void` — The other half of the same walk: a test rewritten without an assertion is still flagged, even though the hunk above it still carries the assertion it deleted -…
- L627-640 `test_a_wrapped_test_signature_still_finds_its_assertion() -> void` — A wrapped signature keeps the body open until the `:` closes it.
- L644-655 `test_a_comment_mentioning_assert_does_not_count_as_an_assertion() -> void` — A test whose only mention of the word is a comment still cannot fail.
- L660-678 `test_an_empty_test_does_not_borrow_the_next_tests_assertion() -> void` — Two tests added back to back: the first one's empty body must not borrow the second one's assertion.
- L688-694 `test_adversarial_section_names_the_deep_context_and_the_invariants() -> void`
- L700-708 `test_the_adversarial_brief_points_at_the_glossary_and_the_two_axes() -> void` — The brief hands a fresh reviewer the repo's rules and its vocabulary, not only the invariants, and names both axes: a scope-creep or vocabulary miss is a fit fa…
- L712-715 `test_a_collapsible_adversarial_brief_is_wrapped_in_details() -> void` — The brief is collapsed in the pull-request comment so the report stays a screenful.
- L720-725 `test_fan_in_counts_runtime_dependents_only() -> void` — Only what ships decides the fan-in: otherwise adding unit tests to an isolated leaf widget would promote it to trunk and demand a line-by-line read of a HUD too…
- L730-735 `test_a_scene_or_shader_change_asks_for_visual_proof() -> void` — A flagged change that touches scenes or shaders needs the rendered snapshot: the headless gates rasterise nothing.
- L740-755 `test_the_report_caps_its_finding_list() -> void` — A report longer than the cap is cut with a footer, not dumped: the reviewer exists to lower review cost.
- L759-769 `test_a_comment_naming_the_flag_api_is_not_a_feature_gate() -> void` — A note-to-self that names a flag is prose: only a real read counts as a gate.
- L773-783 `test_a_banned_pattern_in_a_comment_is_not_flagged() -> void` — Documenting a ban in a comment is not a call to the banned API.
- L789-827 `test_a_staged_rollout_is_judged_on_its_own_entry() -> void` — Each flag is judged on its own entry, so a declared canary beside an undeclared one neither explains for it nor hides behind it - and a reason already sitting o…
- L830-836 `test_a_feature_gated_change_is_reported_and_an_undeclared_rollout_is_flagged() -> void`
- L839-847 `test_a_new_test_without_an_assertion_is_flagged_and_promoted_by_strict() -> void`
- L877-881 `test_vendored_code_is_not_reviewed_as_project_code() -> void` — Third-party code is judged by its upstream tag: the compile, lint, index and architecture gates all skip `addons/`, so the review must not fail a pre-push run o…
- L885-888 `test_a_project_edit_beside_a_vendored_tree_is_still_reviewed() -> void` — Skipping the vendor tree must not swallow the project's own line beside it.
- L892-896 `test_vendored_files_have_their_own_area_and_no_oversize() -> void` — A vendored file is not game code, and a 500-line import is not a diff to split.

Private:
- L8-16 `_rules`
- L19-27 `_where`
- L30-31 `_review`
- L34-45 `_banned_fixture`
- L48-66 `_game_change_fixture`
- L69-81 `_api_fixture`
- L88-99 `_renamed_signature_fixture`
- L104-120 `_core_fixture`
- L402-411 `_trunk_fixture`
- L414-423 `_leaf_fixture`
- L426-442 `_tooling_fixture`
- L445-464 `_feature_fixture`
- L467-477 `_test_fixture`
- L492-502 `_bulk_fixture`
- L681-685 `_finding_of`
- L852-871 `_vendored_fixture`

Uses: CodeIndexParser, DiffReviewFormatter, DiffReviewParser
Used by: —
Loads: —

