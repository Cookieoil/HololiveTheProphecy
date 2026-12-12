<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/DiffReviewCommentTest.gd` — `class_name DiffReviewCommentTest` extends `GdUnitTestSuite`

`118` lines · [back to the map](../../CODEBASE_MAP.md)

> Fixture tests for the comment-hygiene rule in Tools/DiffReviewParser.gd: the shapes that always rot, reported on the exact added line (`junk_comment`). Split ou…

Public API:
- L50-61 `test_junk_comments_are_flagged_on_the_added_line() -> void`
- L65-70 `test_a_why_comment_is_not_junk() -> void` — A `#` line that states a real constraint is the point of the rule, not a victim of it.
- L74-96 `test_a_doc_block_on_a_private_declaration_is_flagged() -> void` — The generator drops a private function's doc, so publishing one is writing to /dev/null.
- L100-110 `test_a_comment_inside_a_string_literal_is_not_flagged() -> void` — A fixture that feeds the parser a comment-shaped *string* is data, not a comment.
- L113-118 `test_junk_comment_is_advisory_until_strict() -> void`

Private:
- L11-19 `_rules`
- L22-30 `_where`
- L33-34 `_review`
- L38-47 `_comment_fixture`

Uses: CodeIndexParser, DiffReviewParser
Used by: —
Loads: —

