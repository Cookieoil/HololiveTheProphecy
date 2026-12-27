<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/WeakenedAssertionRule.gd` — `class_name WeakenedAssertionRule` extends `RefCounted`

`180` lines · [back to the map](../../CODEBASE_MAP.md)

> Assertion-strength rule behind Tools/review_diff.gd: a diff that only deletes or relaxes a `GDTest/` assertion while no code under test changed is the RT-14 sha…

Sections: Constants · Public Methods · Private Methods

Constants:
- L13 `TEST_DIR: String = "GDTest/"`
- L14 `SCRIPT_SUFFIX: String = ".gd"`
- L15 `RULE: String = "weakened_assertion"`
- L17 `ASSERT_MARKERS: Array[String] = ["assert_", "assert("]` — Markers that identify an assertion call on one line (`assert_int(x)`, `assert(x)`).
- L20 `WEAKER_MATCHERS: Array[String] = [".is_not_null(", ".is_not_empty("]` — Matchers that only prove a value exists, not that it is the one the spec names. `is_equal(3)` becoming `is_not_null` is the exact shape this rule exists to catc…
- L23 `CODE_UNDER_TEST_PREFIXES: Array[String] = [` — Paths the `GDTest/` suites exercise: a change there explains a test update, so the rule stays silent. `Tools/` counts because GDTest/ pins the offline tools too…
- L26 `CODE_UNDER_TEST_FILES: Array[String] = ["project.godot"]`
- L27 `SHADER_SUFFIXES: Array[String] = [".gdshader", ".gdshaderinc"]`
- L29 `IDENTIFIER_CHARS: String` — Characters that make `assert_` the tail of a longer identifier (`_assert_value`).

Public API:
- L35-44 `static findings(files: Array[Dictionary]) -> Array[Dictionary]` — Findings for a parsed diff: `weakened_assertion` on a `GDTest/` file whose diff removes an assertion or relaxes it to a weaker matcher while no changed path is…

Private:
- L48-52 `_changes_code_under_test`
- L55-64 `_is_code_under_test`
- L67-82 `_file_findings`
- L85-88 `_flush_block`
- L91-98 `_starts_new_hunk`
- L101-119 `_block_findings`
- L122-139 `_relaxed_findings`
- L142-152 `_calls_assert`
- L155-159 `_is_weak`
- L162-171 `_finding`
- L174-178 `_dict`

Uses: CodeIndexParser
Used by: Tools/DiffReviewParser.gd
Loads: —

