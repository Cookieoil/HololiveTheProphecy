<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/ReportsDirTest.gd` — `class_name ReportsDirTest` extends `GdUnitTestSuite`

`97` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the output-directory helper every capturing tool goes through (Tools/ReportsDir.gd): the directory it creates and the import guard it leaves behind. Nothi…

Constants:
- L13 `SCRATCH_ROOT: String = "user://_reports_dir_test"`
- L17 `NESTED_CAPTURE: String` — A capture folder under the real reports root, removed again in `after_test`. Guarding a tree at its root is only proven by a *nested* capture, because that is t…
- L22 `USER_ROOT_GUARD: String = "user://" + ReportsDir.GUARD_NAME` — The guard an empty output path must not fall back to. The user root is not a reports tree, so "nowhere" has to mean nowhere rather than "wherever was convenient…

Public API:
- L25-26 `before_test() -> void`
- L29-31 `after_test() -> void`
- L34-49 `test_a_capture_inside_the_reports_tree_is_guarded_at_the_shared_root() -> void`
- L52-60 `test_a_capture_outside_the_reports_tree_is_guarded_at_itself() -> void`
- L63-76 `test_a_guard_already_in_place_is_left_exactly_as_it_is() -> void`
- L83-86 `test_an_empty_path_prepares_nothing() -> void` — An empty output path is the caller's only way to say "nowhere", and it has to stay that way: no directory created, and no guard dropped at the user root as a fa…

Private:
- L89-97 `_remove_tree`

Uses: ReportsDir
Used by: —
Loads: res://reports/_reports_dir_test_capture/before, res://reports/_reports_dir_test_capture

