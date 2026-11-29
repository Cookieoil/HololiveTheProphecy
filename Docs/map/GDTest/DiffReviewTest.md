<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/DiffReviewTest.gd` — `class_name DiffReviewTest` extends `GdUnitTestSuite`

`724` lines · [back to the map](../../CODEBASE_MAP.md)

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
- L217-237 `test_a_banned_pattern_inside_a_string_literal_is_not_flagged() -> void` — A fixture that feeds the parser a banned-looking string is data, not a call.
- L241-251 `test_a_banned_pattern_documented_in_markdown_is_not_flagged() -> void` — Documentation mentions the ban on purpose; only GDScript can call the API.
- L255-265 `test_test_suite_methods_are_not_treated_as_public_api() -> void` — GDScript has no private tests, so a suite's method names are not "new API surface".
- L345-354 `test_review_tier_covers_folders_files_and_measured_fan_in() -> void`
- L370-374 `test_oversize_counts_source_churn_but_not_regenerated_docs() -> void`
- L377-408 `test_a_docs_mention_of_the_flag_registry_is_not_a_feature_gate() -> void`
- L411-415 `test_fan_in_from_map_reads_the_used_by_line() -> void`
- L418-421 `test_blast_radius_follows_the_trunk_rule() -> void`
- L424-427 `test_markdown_report_leads_with_the_blast_radius() -> void`
- L432-447 `test_a_blank_line_inside_a_new_test_does_not_hide_its_assertion() -> void` — A blank line between arrange and act must not be read as the end of the test: every suite here writes it that way, and the rule is blocking under --strict.
- L451-464 `test_a_wrapped_test_signature_still_finds_its_assertion() -> void` — A wrapped signature keeps the body open until the `:` closes it.
- L468-479 `test_a_comment_mentioning_assert_does_not_count_as_an_assertion() -> void` — A test whose only mention of the word is a comment still cannot fail.
- L484-502 `test_an_empty_test_does_not_borrow_the_next_tests_assertion() -> void` — Two tests added back to back: the first one's empty body must not borrow the second one's assertion.
- L512-518 `test_adversarial_section_names_the_deep_context_and_the_invariants() -> void`
- L522-525 `test_a_collapsible_adversarial_brief_is_wrapped_in_details() -> void` — The brief is collapsed in the pull-request comment so the report stays a screenful.
- L530-535 `test_fan_in_counts_runtime_dependents_only() -> void` — Only what ships decides the fan-in: otherwise adding unit tests to an isolated leaf widget would promote it to trunk and demand a line-by-line read of a HUD too…
- L540-545 `test_a_scene_or_shader_change_asks_for_visual_proof() -> void` — A flagged change that touches scenes or shaders needs the rendered snapshot: the headless gates rasterise nothing.
- L550-565 `test_the_report_caps_its_finding_list() -> void` — A report longer than the cap is cut with a footer, not dumped: the reviewer exists to lower review cost.
- L569-579 `test_a_comment_naming_the_flag_api_is_not_a_feature_gate() -> void` — A note-to-self that names a flag is prose: only a real read counts as a gate.
- L583-593 `test_a_banned_pattern_in_a_comment_is_not_flagged() -> void` — Documenting a ban in a comment is not a call to the banned API.
- L598-623 `test_unstaged_rollout_is_judged_per_flag() -> void` — Each enabled flag is judged on its own rollout, so a second one cannot hide behind the first, and a staged value already on an unchanged line still counts as st…
- L626-632 `test_a_feature_gated_change_is_reported_and_an_unstaged_rollout_is_flagged() -> void`
- L635-643 `test_a_new_test_without_an_assertion_is_flagged_and_promoted_by_strict() -> void`
- L659-667 `test_junk_comments_are_flagged_on_the_added_line() -> void`
- L671-675 `test_a_why_comment_is_not_junk() -> void` — A `#` line that states a real constraint is the point of the rule, not a victim of it.
- L679-701 `test_a_doc_block_on_a_private_declaration_is_flagged() -> void` — The generator drops a private function's doc, so publishing one is writing to /dev/null.
- L705-715 `test_a_comment_inside_a_string_literal_is_not_flagged() -> void` — A fixture that feeds the parser a comment-shaped *string* is data, not a comment.
- L718-723 `test_junk_comment_is_advisory_until_strict() -> void`

Private:
- L8-16 `_rules`
- L19-27 `_where`
- L30-31 `_review`
- L34-45 `_banned_fixture`
- L48-66 `_game_change_fixture`
- L69-81 `_api_fixture`
- L86-102 `_core_fixture`
- L268-277 `_trunk_fixture`
- L280-289 `_leaf_fixture`
- L292-308 `_tooling_fixture`
- L311-329 `_feature_fixture`
- L332-342 `_test_fixture`
- L357-367 `_bulk_fixture`
- L505-509 `_finding_of`
- L647-656 `_comment_fixture`

Uses: CodeIndexParser, DiffReviewFormatter, DiffReviewParser
Used by: —
Loads: —

