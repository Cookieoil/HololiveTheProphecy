<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/DiffReviewScopeTest.gd` — `class_name DiffReviewScopeTest` extends `GdUnitTestSuite`

`32` lines · [back to the map](../../CODEBASE_MAP.md)

> Fixture tests for which paths the review rules may read a declaration out of: a GDScript rule that fires on a Python test's fixture string reports API surface n…

Public API:
- L20-31 `test_a_non_gdscript_file_cannot_declare_undocumented_api() -> void` — A `.py` fixture carries GDScript-shaped text in a string literal, so only a `.gd` path can declare new API surface.

Private:
- L7-15 `_rules`

Uses: CodeIndexParser, DiffReviewParser
Used by: —
Loads: —

