<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/RunSaveStoreTest.gd` — `class_name RunSaveStoreTest` extends `GdUnitTestSuite`

`154` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the crash-safe half of the run checkpoint (Core/Save/RunSaveStore.gd). The store is the only part of the feature that can destroy a player's run, so what…

Sections: Constants · Private Variables · Harness · Saving and reading

Constants:
- L11 `TEMP_ROOT: String = "user://run_save_store_test"`
- L12 `PRIMARY_NAME: String = "run_save.json"`

State:
- L16 `_dir: String = ""`
- L17 `_path: String = ""`

Public API:
- L21-24 `before_test() -> void`
- L27-29 `after_test() -> void`
- L59-66 `test_a_written_snapshot_reads_back() -> void`
- L69-74 `test_nothing_stored_reads_back_empty() -> void`
- L77-81 `test_an_empty_snapshot_is_refused() -> void`
- L84-92 `test_a_second_write_keeps_the_first_as_the_fallback() -> void`
- L95-102 `test_a_missing_primary_falls_back_and_still_reports_a_save() -> void`
- L105-115 `test_clear_removes_every_copy() -> void`
- L118-127 `test_clearing_a_path_hands_it_back_and_drops_a_fallback_beside_it() -> void`
- L130-136 `test_clearing_an_empty_path_is_refused() -> void`
- L139-143 `test_the_storage_override_is_what_a_bare_store_uses() -> void`
- L146-152 `test_a_headless_process_keeps_no_run() -> void`

Private:
- L32-42 `_remove_tree`
- L45-46 `_store`
- L49-54 `_write_raw`

Uses: RunSaveStore, TelemetrySchema
Used by: —
Loads: —

