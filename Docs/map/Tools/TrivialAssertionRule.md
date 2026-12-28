<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/TrivialAssertionRule.gd` — `class_name TrivialAssertionRule` extends `RefCounted`

`158` lines · [back to the map](../../CODEBASE_MAP.md)

> Presence-only test rule behind Tools/review_diff.gd: a newly added `GDTest/` test whose every assertion is `is_not_null` / `is_not_empty` proves a value exists,…

Sections: Constants · Public Methods · Private Methods

Constants:
- L13 `TEST_DIR: String = "GDTest/"`
- L14 `SCRIPT_SUFFIX: String = ".gd"`
- L15 `RULE: String = "trivial_new_assertion"`
- L16 `TEST_PREFIX: String = "test_"`
- L18 `ASSERT_MARKERS: Array[String] = ["assert_", "assert("]` — Markers that identify an assertion call on one line (`assert_int(x)`, `assert(x)`).
- L20 `WEAK_MATCHERS: Array[String] = [".is_not_null(", ".is_not_empty("]` — Matchers that prove presence only; a test whose assertions are all these names no value.
- L22 `IDENTIFIER_CHARS: String` — Characters that make `assert_` the tail of a longer identifier (`_assert_value`).

Public API:
- L28-35 `static findings(files: Array[Dictionary]) -> Array[Dictionary]` — Findings for a parsed diff: `trivial_new_assertion` on every added `test_*` function whose added assertions are all weak matchers.

Private:
- L39-51 `_file_findings`
- L54-73 `_body_status`
- L76-81 `_continues_body`
- L84-94 `_calls_assert`
- L97-102 `_is_weak`
- L105-123 `_strip_quoted`
- L126-137 `_declared_name`
- L140-149 `_finding`
- L152-156 `_dict`

Uses: CodeIndexParser
Used by: Tools/DiffReviewParser.gd
Loads: —

