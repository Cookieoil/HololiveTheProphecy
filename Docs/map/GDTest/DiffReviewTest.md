<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/DiffReviewTest.gd` — `class_name DiffReviewTest` extends `GdUnitTestSuite`

`901` lines · [back to the map](../../CODEBASE_MAP.md)

> Fixture tests for the review layer behind Tools/review_diff.gd: the rules in Tools/DiffReviewParser.gd and the rendering in Tools/DiffReviewFormatter.gd. Each f…

Public API:
- L117-123 `test_parse_diff_reads_paths_counts_and_lines() -> void`
- L126-129 `test_hunk_start_line_reads_the_new_file_side() -> void`
- L132-136 `test_banned_patterns_are_reported_on_the_added_line() -> void`
- L139-143 `test_a_changed_script_without_its_test_is_flagged() -> void`
- L146-151 `test_an_undocumented_public_function_is_flagged_only_without_a_doc_line() -> void`
- L158-160 `test_a_renamed_signature_is_not_a_new_undocumented_function() -> void` — Renaming a parameter is not new API. The doc above the signature is still there, so the rule has to read the line that survives above the addition instead of th…
- L163-170 `test_core_purity_is_advisory_until_strict() -> void`
- L173-183 `test_a_todo_in_added_code_is_flagged() -> void`
- L187-227 `test_a_quoted_marker_or_a_docs_line_is_not_a_todo() -> void` — The marker naming the rule (and a docs page quoting it) is not a leftover TODO.
- L230-234 `test_markdown_report_lists_the_findings() -> void`
- L241-254 `test_a_test_that_fakes_the_click_is_flagged() -> void` — A test that fakes a UI interaction - emitting the signal or calling the handler - never runs the engine's hit test, so it cannot see a backdrop over the button…
- L257-267 `test_a_widget_handling_its_own_gui_input_is_not_flagged() -> void`
- L270-280 `test_a_quoted_bypass_call_is_not_flagged() -> void`
- L286-297 `test_a_fixture_defining_the_handler_is_not_flagged() -> void` — A test fixture that *defines* the handler is writing the widget, not driving one: the rule is about a test faking an interaction, and a false positive here woul…
- L300-330 `test_a_test_may_wait_for_a_layout_frame_but_shipped_code_may_not() -> void`
- L333-339 `test_a_scene_change_asks_for_the_interaction_proof_too() -> void`
- L343-363 `test_a_banned_pattern_inside_a_string_literal_is_not_flagged() -> void` — A fixture that feeds the parser a banned-looking string is data, not a call.
- L367-377 `test_a_banned_pattern_documented_in_markdown_is_not_flagged() -> void` — Documentation mentions the ban on purpose; only GDScript can call the API.
- L381-391 `test_test_suite_methods_are_not_treated_as_public_api() -> void` — GDScript has no private tests, so a suite's method names are not "new API surface".
- L472-481 `test_review_tier_covers_folders_files_and_measured_fan_in() -> void`
- L497-501 `test_oversize_counts_source_churn_but_not_regenerated_docs() -> void`
- L504-515 `test_oversize_hard_ceiling_is_advisory_until_strict() -> void`
- L518-549 `test_a_docs_mention_of_the_flag_registry_is_not_a_feature_gate() -> void`
- L552-556 `test_fan_in_from_map_reads_the_used_by_line() -> void`
- L559-562 `test_blast_radius_follows_the_trunk_rule() -> void`
- L565-568 `test_markdown_report_leads_with_the_blast_radius() -> void`
- L573-588 `test_a_blank_line_inside_a_new_test_does_not_hide_its_assertion() -> void` — A blank line between arrange and act must not be read as the end of the test: every suite here writes it that way, and the rule is blocking under --strict.
- L594-610 `test_a_rewritten_test_keeps_the_assertion_its_new_body_adds() -> void` — A test rewritten in place keeps the assertion its new body adds, even though the body the diff shows mixes unchanged and removed lines: the rule walks the body'…
- L615-629 `test_a_rewrite_that_drops_its_assertion_is_flagged() -> void` — The other half of the same walk: a test rewritten without an assertion is still flagged, even though the hunk above it still carries the assertion it deleted -…
- L633-646 `test_a_wrapped_test_signature_still_finds_its_assertion() -> void` — A wrapped signature keeps the body open until the `:` closes it.
- L650-661 `test_a_comment_mentioning_assert_does_not_count_as_an_assertion() -> void` — A test whose only mention of the word is a comment still cannot fail.
- L666-684 `test_an_empty_test_does_not_borrow_the_next_tests_assertion() -> void` — Two tests added back to back: the first one's empty body must not borrow the second one's assertion.
- L694-700 `test_adversarial_section_names_the_deep_context_and_the_invariants() -> void`
- L706-714 `test_the_adversarial_brief_points_at_the_glossary_and_the_two_axes() -> void` — The brief hands a fresh reviewer the repo's rules and its vocabulary, not only the invariants, and names both axes: a scope-creep or vocabulary miss is a fit fa…
- L718-721 `test_a_collapsible_adversarial_brief_is_wrapped_in_details() -> void` — The brief is collapsed in the pull-request comment so the report stays a screenful.
- L726-731 `test_fan_in_counts_runtime_dependents_only() -> void` — Only what ships decides the fan-in: otherwise adding unit tests to an isolated leaf widget would promote it to trunk and demand a line-by-line read of a HUD too…
- L736-741 `test_a_scene_or_shader_change_asks_for_visual_proof() -> void` — A flagged change that touches scenes or shaders needs the rendered snapshot: the headless gates rasterise nothing.
- L746-761 `test_the_report_caps_its_finding_list() -> void` — A report longer than the cap is cut with a footer, not dumped: the reviewer exists to lower review cost.
- L765-775 `test_a_comment_naming_the_flag_api_is_not_a_feature_gate() -> void` — A note-to-self that names a flag is prose: only a real read counts as a gate.
- L779-789 `test_a_banned_pattern_in_a_comment_is_not_flagged() -> void` — Documenting a ban in a comment is not a call to the banned API.
- L795-833 `test_a_staged_rollout_is_judged_on_its_own_entry() -> void` — Each flag is judged on its own entry, so a declared canary beside an undeclared one neither explains for it nor hides behind it - and a reason already sitting o…
- L836-842 `test_a_feature_gated_change_is_reported_and_an_undeclared_rollout_is_flagged() -> void`
- L845-853 `test_a_new_test_without_an_assertion_is_flagged_and_promoted_by_strict() -> void`
- L881-885 `test_vendored_code_is_not_reviewed_as_project_code() -> void` — Third-party code is judged by its upstream tag: the compile, lint, index and architecture gates all skip `addons/`, so the review must not fail a pre-push run o…
- L889-892 `test_a_project_edit_beside_a_vendored_tree_is_still_reviewed() -> void` — Skipping the vendor tree must not swallow the project's own line beside it.
- L896-900 `test_vendored_files_have_their_own_area_and_no_oversize() -> void` — A vendored file is not game code, and a 500-line import is not a diff to split.

Private:
- L8-16 `_rules`
- L19-27 `_where`
- L30-31 `_review`
- L34-45 `_banned_fixture`
- L48-66 `_game_change_fixture`
- L69-81 `_api_fixture`
- L84-95 `_renamed_signature_fixture`
- L98-114 `_core_fixture`
- L394-403 `_trunk_fixture`
- L406-415 `_leaf_fixture`
- L418-434 `_tooling_fixture`
- L437-456 `_feature_fixture`
- L459-469 `_test_fixture`
- L484-494 `_bulk_fixture`
- L687-691 `_finding_of`
- L856-875 `_vendored_fixture`

Uses: CodeIndexParser, DiffReviewFormatter, DiffReviewParser
Used by: —
Loads: —

