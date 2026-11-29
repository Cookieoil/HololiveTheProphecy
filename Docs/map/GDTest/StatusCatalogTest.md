<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/StatusCatalogTest.gd` — `class_name StatusCatalogTest` extends `GdUnitTestSuite`

`137` lines · [back to the map](../../CODEBASE_MAP.md)

> Tests for the buff/debuff status system: Unit.statuses + StatusIconCatalog.
- L91 `class FlatBuffUnit extends RefCounted` (members are not indexed)
- L99 `class SloppyBuffUnit extends RefCounted` (members are not indexed)

Constants:
- L5 `CATALOG_PATH: String`

Public API:
- L14-23 `test_catalog_resolves_sample_icons() -> void`
- L26-37 `test_regeneration_counts_down_and_heals() -> void`
- L40-50 `test_gloom_stacks_and_damages() -> void`
- L53-60 `test_statuses_clear_when_a_unit_dies() -> void`
- L63-86 `test_catalog_extracts_buff_and_debuff() -> void`
- L105-122 `test_catalog_reads_flat_buff_properties_and_their_charges() -> void`
- L125-136 `test_catalog_falls_back_to_properties_named_like_a_buff() -> void`

Private:
- L7-11 `_make_unit`

Uses: StatusIconCatalog, Unit, UnitData
Used by: —
Loads: res://Scenes/BattleScene/Assets/StatusIcons.tres

