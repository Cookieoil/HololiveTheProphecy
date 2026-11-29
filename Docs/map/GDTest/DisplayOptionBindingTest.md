<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/DisplayOptionBindingTest.gd` — `class_name DisplayOptionBindingTest` extends `GdUnitTestSuite`

`54` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the display binding's record plumbing: both records are saved together and the whole change is bounded by one staged feature flag. The scene-side apply ca…

Constants:
- L7 `TEMP_DIR: String = "user://display_binding_test"`

Public API:
- L10-11 `before() -> void`
- L14-15 `after() -> void`
- L35-36 `test_the_whole_change_is_bounded_by_one_feature_flag() -> void`
- L39-53 `test_save_writes_both_records_together() -> void`

Private:
- L18-24 `_remove_dir`
- L27-32 `_binding`

Uses: AccessibilitySettings, DisplayOptionBinding, GraphicsSettings
Used by: —
Loads: —

