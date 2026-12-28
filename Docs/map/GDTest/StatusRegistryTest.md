<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/StatusRegistryTest.gd` — `class_name StatusRegistryTest` extends `GdUnitTestSuite`

`166` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks `Core/StatusRegistry.gd`: the lazy read of `statuses.json`, the typed accessors, the `set_defs()`/`reset()` test seam, and the schema rule `validate()` ap…

Public API:
- L6-7 `after_test() -> void`
- L10-13 `test_the_shipped_file_names_regeneration_and_gloom() -> void`
- L16-22 `test_the_typed_accessors_read_the_shipped_values() -> void`
- L25-29 `test_an_unknown_id_reads_the_fallback() -> void`
- L32-38 `test_set_defs_replaces_the_cache_and_reset_drops_it() -> void`
- L41-42 `test_validate_accepts_the_shipped_file() -> void`
- L45-49 `test_validate_rejects_a_malformed_entry() -> void`
- L52-56 `test_validate_rejects_a_non_positive_tick_amount() -> void`
- L60-65 `test_validate_rejects_a_fractional_tick_amount() -> void` — A fractional amount is a data error, not the floor the tick loop would silently apply.
- L69-77 `test_validate_rejects_an_unknown_key() -> void` — A misspelled key would otherwise be ignored, and the status would silently tick nothing.
- L82-87 `test_validate_rejects_an_id_that_is_not_normalized() -> void` — `Unit` looks a status up by its lowered, trimmed id, so any other spelling would validate and then never match the status the data declared.
- L90-95 `test_validate_rejects_tick_fields_without_a_tick_kind() -> void`
- L98-107 `test_validate_allows_the_modifier_keys_a_status_may_declare() -> void`
- L112-118 `test_a_failed_read_does_not_cache_an_empty_table() -> void` — A read that cannot happen must not leave an empty table cached as the truth: the next lookup has to retry the file, and the failure is pushed as an error naming…
- L123-137 `test_an_empty_statuses_object_is_not_cached_as_a_table() -> void` — A file that parses to an empty object is not a usable table either: the read reports and leaves the cache unloaded, the same way `DataLoader._build_statuses()`…
- L142-149 `test_reset_drops_the_dictionary_instead_of_emptying_a_shared_one() -> void` — `all_defs()` hands the cached dictionary out, so a reset must drop it rather than empty it: a caller that kept the result keeps its snapshot instead of losing e…
- L154-165 `test_a_data_reload_seeds_the_registry_from_the_database() -> void` — `DataLoader` seeds the registry from the same parsed dictionary it stores on the database, so a reload cannot leave combat ticking values the database no longer…

Uses: DataLoader, GameDatabase, ModifierKeys, StatusRegistry
Used by: —
Loads: res://Data/json/no_such_statuses.json

