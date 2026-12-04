<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/ReportsDirTest.gd` — `class_name ReportsDirTest` extends `GdUnitTestSuite`

`90` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the output-directory helper every capturing tool goes through (Tools/ReportsDir.gd): the directory it creates and the import guard it leaves behind. Nothi…

Constants:
- L13 `SCRATCH_ROOT: String = "user://_reports_dir_test"`
- L17 `NESTED_CAPTURE: String` — A capture folder under the real reports root, removed again in `after_test`. Guarding a tree at its root is only proven by a *nested* capture, because that is t…

Public API:
- L20-21 `before_test() -> void`
- L24-26 `after_test() -> void`
- L29-44 `test_a_capture_inside_the_reports_tree_is_guarded_at_the_shared_root() -> void`
- L47-55 `test_a_capture_outside_the_reports_tree_is_guarded_at_itself() -> void`
- L58-71 `test_a_guard_already_in_place_is_left_exactly_as_it_is() -> void`
- L74-79 `test_an_empty_path_prepares_nothing() -> void`

Private:
- L82-90 `_remove_tree`

Uses: ReportsDir
Used by: —
Loads: res://reports/_reports_dir_test_capture/before, res://reports/_reports_dir_test_capture

