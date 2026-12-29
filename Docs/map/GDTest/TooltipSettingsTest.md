<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/TooltipSettingsTest.gd` — `class_name TooltipSettingsTest` extends `GdUnitTestSuite`

`98` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the TooltipSettings record and the TooltipProfile mirror the hover slab reads.

Constants:
- L5 `PATH: String = "user://_tooltip_settings_test.json"`
- L7 `UNWRITABLE_PATH: String` — A file inside a folder this suite never creates, so the write cannot open.

Public API:
- L10-11 `after_test() -> void`
- L14-19 `test_shipped_record_is_the_normal_delay_with_every_hint_on() -> void`
- L22-29 `test_a_value_between_stops_snaps_to_the_nearer_one() -> void`
- L32-51 `test_a_snapshot_round_trips_and_a_foreign_value_falls_back() -> void`
- L54-63 `test_a_tie_takes_the_shorter_stop_and_delay_at_clamps_to_the_default() -> void`
- L66-75 `test_save_and_load_round_trip_and_a_missing_folder_refuses_the_write() -> void`
- L79-84 `test_the_profile_strip_routing_toggles_and_resets() -> void` — The description-strip routing is a toggle the kill switch turns off and reset restores.
- L87-97 `test_the_profile_mirrors_the_record_and_resets() -> void`

Uses: TooltipProfile, TooltipSettings
Used by: —
Loads: —

