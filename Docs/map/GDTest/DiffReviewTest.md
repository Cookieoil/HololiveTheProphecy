<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/DiffReviewTest.gd` — `class_name DiffReviewTest` extends `GdUnitTestSuite`

`814` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L262-294 `test_a_test_may_wait_for_a_layout_frame_but_shipped_code_may_not() -> void`
- L297-303 `test_a_scene_change_asks_for_the_interaction_proof_too() -> void`
- L307-327 `test_a_banned_pattern_inside_a_string_literal_is_not_flagged() -> void` — A fixture that feeds the parser a banned-looking string is data, not a call.
- L331-341 `test_a_banned_pattern_documented_in_markdown_is_not_flagged() -> void` — Documentation mentions the ban on purpose; only GDScript can call the API.
- L345-355 `test_test_suite_methods_are_not_treated_as_public_api() -> void` — GDScript has no private tests, so a suite's method names are not "new API surface".
- L435-444 `test_review_tier_covers_folders_files_and_measured_fan_in() -> void`
- L460-464 `test_oversize_counts_source_churn_but_not_regenerated_docs() -> void`
- L467-498 `test_a_docs_mention_of_the_flag_registry_is_not_a_feature_gate() -> void`
- L501-505 `test_fan_in_from_map_reads_the_used_by_line() -> void`
- L508-511 `test_blast_radius_follows_the_trunk_rule() -> void`
- L514-517 `test_markdown_report_leads_with_the_blast_radius() -> void`
- L522-537 `test_a_blank_line_inside_a_new_test_does_not_hide_its_assertion() -> void` — A blank line between arrange and act must not be read as the end of the test: every suite here writes it that way, and the rule is blocking under --strict.
- L541-554 `test_a_wrapped_test_signature_still_finds_its_assertion() -> void` — A wrapped signature keeps the body open until the `:` closes it.
- L558-569 `test_a_comment_mentioning_assert_does_not_count_as_an_assertion() -> void` — A test whose only mention of the word is a comment still cannot fail.
- L574-592 `test_an_empty_test_does_not_borrow_the_next_tests_assertion() -> void` — Two tests added back to back: the first one's empty body must not borrow the second one's assertion.
- L602-608 `test_adversarial_section_names_the_deep_context_and_the_invariants() -> void`
- L612-615 `test_a_collapsible_adversarial_brief_is_wrapped_in_details() -> void` — The brief is collapsed in the pull-request comment so the report stays a screenful.
- L620-625 `test_fan_in_counts_runtime_dependents_only() -> void` — Only what ships decides the fan-in: otherwise adding unit tests to an isolated leaf widget would promote it to trunk and demand a line-by-line read of a HUD too…
- L630-635 `test_a_scene_or_shader_change_asks_for_visual_proof() -> void` — A flagged change that touches scenes or shaders needs the rendered snapshot: the headless gates rasterise nothing.
- L640-655 `test_the_report_caps_its_finding_list() -> void` — A report longer than the cap is cut with a footer, not dumped: the reviewer exists to lower review cost.
- L659-669 `test_a_comment_naming_the_flag_api_is_not_a_feature_gate() -> void` — A note-to-self that names a flag is prose: only a real read counts as a gate.
- L673-683 `test_a_banned_pattern_in_a_comment_is_not_flagged() -> void` — Documenting a ban in a comment is not a call to the banned API.
- L688-713 `test_unstaged_rollout_is_judged_per_flag() -> void` — Each enabled flag is judged on its own rollout, so a second one cannot hide behind the first, and a staged value already on an unchanged line still counts as st…
- L716-722 `test_a_feature_gated_change_is_reported_and_an_unstaged_rollout_is_flagged() -> void`
- L725-733 `test_a_new_test_without_an_assertion_is_flagged_and_promoted_by_strict() -> void`
- L749-757 `test_junk_comments_are_flagged_on_the_added_line() -> void`
- L761-765 `test_a_why_comment_is_not_junk() -> void` — A `#` line that states a real constraint is the point of the rule, not a victim of it.
- L769-791 `test_a_doc_block_on_a_private_declaration_is_flagged() -> void` — The generator drops a private function's doc, so publishing one is writing to /dev/null.
- L795-805 `test_a_comment_inside_a_string_literal_is_not_flagged() -> void` — A fixture that feeds the parser a comment-shaped *string* is data, not a comment.
- L808-813 `test_junk_comment_is_advisory_until_strict() -> void`

Private:
- L8-16 `_rules`
- L19-27 `_where`
- L30-31 `_review`
- L34-45 `_banned_fixture`
- L48-66 `_game_change_fixture`
- L69-81 `_api_fixture`
- L86-102 `_core_fixture`
- L358-367 `_trunk_fixture`
- L370-379 `_leaf_fixture`
- L382-398 `_tooling_fixture`
- L401-419 `_feature_fixture`
- L422-432 `_test_fixture`
- L447-457 `_bulk_fixture`
- L595-599 `_finding_of`
- L737-746 `_comment_fixture`

Uses: CodeIndexParser, DiffReviewFormatter, DiffReviewParser
Used by: —
Loads: —

