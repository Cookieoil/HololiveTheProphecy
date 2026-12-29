<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/SettingsStorageTest.gd` — `class_name SettingsStorageTest` extends `GdUnitTestSuite`

`74` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the shared settings file contract: schema-versioned write, read back, missing file and corrupt payload.

Sections: Constants · Private Variables · Lifecycle Methods · Helpers · Contracts

Constants:
- L7 `TEMP_ROOT: String = "user://settings_storage_test"`

State:
- L11 `_temp_dir: String = ""`
- L12 `_settings_path: String = ""`

Public API:
- L16-17 `before() -> void`
- L20-22 `after() -> void`
- L25-27 `before_test() -> void`
- L48-58 `test_write_adds_schema_version_without_mutating_the_source() -> void`
- L61-63 `test_write_schema_json_returns_false_when_the_target_cannot_be_opened() -> void`
- L66-67 `test_read_json_returns_null_for_a_missing_file() -> void`
- L70-72 `test_read_json_returns_null_for_corrupt_text() -> void`

Private:
- L31-38 `_remove_tree`
- L41-44 `_write_text`

Uses: JsonCoerce, SettingsStorage, TelemetrySchema
Used by: —
Loads: —

