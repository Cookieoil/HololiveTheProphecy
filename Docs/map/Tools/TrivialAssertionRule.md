<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/TrivialAssertionRule.gd` — `class_name TrivialAssertionRule` extends `RefCounted`

`211` lines · [back to the map](../../CODEBASE_MAP.md)

> Presence-only test rule behind Tools/review_diff.gd: a newly added `GDTest/` test whose every assertion is `is_not_null` / `is_not_empty` proves a value exists,…

Sections: Constants · Public Methods · Private Methods

Constants:
- L13 `TEST_DIR: String = "GDTest/"`
- L14 `SCRIPT_SUFFIX: String = ".gd"`
- L15 `RULE: String = "trivial_new_assertion"`
- L16 `TEST_PREFIX: String = "test_"`
- L18 `ASSERT_MARKERS: Array[String] = ["assert_", "assert("]` — Markers that identify an assertion call on one line (`assert_int(x)`, `assert(x)`).
- L20 `WEAK_MATCHERS: Array[String] = ["is_not_null", "is_not_empty"]` — Matchers that prove presence only; a test whose assertions are all these names no value.
- L22 `MESSAGE_METHODS: Array[String]` — Assertion methods that only attach a failure message, never a value check.
- L24 `IDENTIFIER_CHARS: String` — Characters that make `assert_` the tail of a longer identifier (`_assert_value`).

Public API:
- L30-37 `static findings(files: Array[Dictionary]) -> Array[Dictionary]` — Findings for a parsed diff: `trivial_new_assertion` on every added `test_*` function whose added assertions are all weak matchers.

Private:
- L41-53 `_file_findings`
- L56-79 `_body_status`
- L82-87 `_continues_body`
- L90-100 `_calls_assert`
- L103-110 `_is_weak`
- L113-123 `_assertion_tail`
- L126-136 `_paren_close`
- L139-155 `_matcher_names`
- L158-176 `_strip_quoted`
- L179-190 `_declared_name`
- L193-202 `_finding`
- L205-209 `_dict`

Uses: CodeIndexParser
Used by: Tools/DiffReviewParser.gd
Loads: —

