<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/DiffReviewTest.gd` — `class_name DiffReviewTest` extends `GdUnitTestSuite`

`899` lines · [back to the map](../../CODEBASE_MAP.md)

> Fixture tests for the review layer behind Tools/review_diff.gd: the rules in Tools/DiffReviewParser.gd and the rendering in Tools/DiffReviewFormatter.gd. Each f…

Public API:
- L105-111 `test_parse_diff_reads_paths_counts_and_lines() -> void`
- L114-117 `test_hunk_start_line_reads_the_new_file_side() -> void`
- L120-124 `test_banned_patterns_are_reported_on_the_added_line() -> void`
- L127-131 `test_a_changed_script_without_its_test_is_flagged() -> void`
- L134-139 `test_an_undocumented_public_function_is_flagged_only_without_a_doc_line() -> void`
- L142-149 `test_core_purity_is_advisory_until_strict() -> void`
- L152-162 `test_a_todo_in_added_code_is_flagged() -> void`
- L166-206 `test_a_quoted_marker_or_a_docs_line_is_not_a_todo() -> void` — The marker naming the rule (and a docs page quoting it) is not a leftover TODO.
- L209-213 `test_markdown_report_lists_the_findings() -> void`
- L220-233 `test_a_test_that_fakes_the_click_is_flagged() -> void` — A test that fakes a UI interaction - emitting the signal or calling the handler - never runs the engine's hit test, so it cannot see a backdrop over the button…
- L236-246 `test_a_widget_handling_its_own_gui_input_is_not_flagged() -> void`
- L249-259 `test_a_quoted_bypass_call_is_not_flagged() -> void`
- L265-276 `test_a_fixture_defining_the_handler_is_not_flagged() -> void` — A test fixture that *defines* the handler is writing the widget, not driving one: the rule is about a test faking an interaction, and a false positive here woul…
- L279-311 `test_a_test_may_wait_for_a_layout_frame_but_shipped_code_may_not() -> void`
- L314-320 `test_a_scene_change_asks_for_the_interaction_proof_too() -> void`
- L324-344 `test_a_banned_pattern_inside_a_string_literal_is_not_flagged() -> void` — A fixture that feeds the parser a banned-looking string is data, not a call.
- L348-358 `test_a_banned_pattern_documented_in_markdown_is_not_flagged() -> void` — Documentation mentions the ban on purpose; only GDScript can call the API.
- L362-372 `test_test_suite_methods_are_not_treated_as_public_api() -> void` — GDScript has no private tests, so a suite's method names are not "new API surface".
- L453-462 `test_review_tier_covers_folders_files_and_measured_fan_in() -> void`
- L478-482 `test_oversize_counts_source_churn_but_not_regenerated_docs() -> void`
- L485-516 `test_a_docs_mention_of_the_flag_registry_is_not_a_feature_gate() -> void`
- L519-523 `test_fan_in_from_map_reads_the_used_by_line() -> void`
- L526-529 `test_blast_radius_follows_the_trunk_rule() -> void`
- L532-535 `test_markdown_report_leads_with_the_blast_radius() -> void`
- L540-555 `test_a_blank_line_inside_a_new_test_does_not_hide_its_assertion() -> void` — A blank line between arrange and act must not be read as the end of the test: every suite here writes it that way, and the rule is blocking under --strict.
- L560-575 `test_a_rewritten_test_keeps_the_assertion_its_new_body_adds() -> void` — A test rewritten in place keeps the assertion its new body adds, even though the diff could reuse one of the body's lines as context: the rule walks the body, n…
- L580-594 `test_a_rewrite_that_drops_its_assertion_is_flagged() -> void` — The other half of the same walk: a test rewritten without an assertion is still flagged, even though the hunk above it still carries the assertion it deleted -…
- L598-611 `test_a_wrapped_test_signature_still_finds_its_assertion() -> void` — A wrapped signature keeps the body open until the `:` closes it.
- L615-626 `test_a_comment_mentioning_assert_does_not_count_as_an_assertion() -> void` — A test whose only mention of the word is a comment still cannot fail.
- L631-649 `test_an_empty_test_does_not_borrow_the_next_tests_assertion() -> void` — Two tests added back to back: the first one's empty body must not borrow the second one's assertion.
- L659-665 `test_adversarial_section_names_the_deep_context_and_the_invariants() -> void`
- L671-679 `test_the_adversarial_brief_points_at_the_glossary_and_the_two_axes() -> void` — The brief hands a fresh reviewer the repo's rules and its vocabulary, not only the invariants, and names both axes: a scope-creep or vocabulary miss is a fit fa…
- L683-686 `test_a_collapsible_adversarial_brief_is_wrapped_in_details() -> void` — The brief is collapsed in the pull-request comment so the report stays a screenful.
- L691-696 `test_fan_in_counts_runtime_dependents_only() -> void` — Only what ships decides the fan-in: otherwise adding unit tests to an isolated leaf widget would promote it to trunk and demand a line-by-line read of a HUD too…
- L701-706 `test_a_scene_or_shader_change_asks_for_visual_proof() -> void` — A flagged change that touches scenes or shaders needs the rendered snapshot: the headless gates rasterise nothing.
- L711-726 `test_the_report_caps_its_finding_list() -> void` — A report longer than the cap is cut with a footer, not dumped: the reviewer exists to lower review cost.
- L730-740 `test_a_comment_naming_the_flag_api_is_not_a_feature_gate() -> void` — A note-to-self that names a flag is prose: only a real read counts as a gate.
- L744-754 `test_a_banned_pattern_in_a_comment_is_not_flagged() -> void` — Documenting a ban in a comment is not a call to the banned API.
- L760-798 `test_a_staged_rollout_is_judged_on_its_own_entry() -> void` — Each flag is judged on its own entry, so a declared canary beside an undeclared one neither explains for it nor hides behind it - and a reason already sitting o…
- L801-807 `test_a_feature_gated_change_is_reported_and_an_undeclared_rollout_is_flagged() -> void`
- L810-818 `test_a_new_test_without_an_assertion_is_flagged_and_promoted_by_strict() -> void`
- L834-842 `test_junk_comments_are_flagged_on_the_added_line() -> void`
- L846-850 `test_a_why_comment_is_not_junk() -> void` — A `#` line that states a real constraint is the point of the rule, not a victim of it.
- L854-876 `test_a_doc_block_on_a_private_declaration_is_flagged() -> void` — The generator drops a private function's doc, so publishing one is writing to /dev/null.
- L880-890 `test_a_comment_inside_a_string_literal_is_not_flagged() -> void` — A fixture that feeds the parser a comment-shaped *string* is data, not a comment.
- L893-898 `test_junk_comment_is_advisory_until_strict() -> void`

Private:
- L8-16 `_rules`
- L19-27 `_where`
- L30-31 `_review`
- L34-45 `_banned_fixture`
- L48-66 `_game_change_fixture`
- L69-81 `_api_fixture`
- L86-102 `_core_fixture`
- L375-384 `_trunk_fixture`
- L387-396 `_leaf_fixture`
- L399-415 `_tooling_fixture`
- L418-437 `_feature_fixture`
- L440-450 `_test_fixture`
- L465-475 `_bulk_fixture`
- L652-656 `_finding_of`
- L822-831 `_comment_fixture`

Uses: CodeIndexParser, DiffReviewFormatter, DiffReviewParser
Used by: —
Loads: —

