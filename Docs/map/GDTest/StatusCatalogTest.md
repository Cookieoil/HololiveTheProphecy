<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/StatusCatalogTest.gd` — `class_name StatusCatalogTest` extends `GdUnitTestSuite`

`230` lines · [back to the map](../../CODEBASE_MAP.md)

> Tests for the buff/debuff status system: Unit.statuses + StatusIconCatalog.

Sections: The tick table
- L87 `class FlatBuffUnit extends RefCounted` (members are not indexed)
- L95 `class SloppyBuffUnit extends RefCounted` (members are not indexed)

Constants:
- L5 `CATALOG_PATH: String`
- L7 `UNIT_PATH: String = "res://Core/Unit.gd"` — The model the tick table lives on, read as source for the audit below.

Public API:
- L16-23 `test_catalog_resolves_sample_icons() -> void`
- L26-37 `test_regeneration_counts_down_and_heals() -> void`
- L40-48 `test_gloom_stacks_and_damages() -> void`
- L51-57 `test_statuses_clear_when_a_unit_dies() -> void`
- L60-82 `test_catalog_extracts_buff_and_debuff() -> void`
- L101-116 `test_catalog_reads_flat_buff_properties_and_their_charges() -> void`
- L119-129 `test_catalog_falls_back_to_properties_named_like_a_buff() -> void`
- L135-176 `test_every_status_def_is_well_formed() -> void` — A malformed entry is a data bug that would otherwise read as a silent no-op: the round would tick the status, find no usable effect and move on without an error…
- L180-185 `test_the_vocabulary_matches_the_registry() -> void` — Unit re-states the vocabulary StatusRegistry owns, so the two copies must not drift.
- L190-197 `test_an_unknown_status_ticks_without_an_effect_and_keeps_its_badge() -> void` — An id the table does not know still applies and keeps its counter - it just does nothing at the end of the round, which is the TICK_NONE default rather than a c…
- L204-218 `test_the_tick_loop_names_no_status_id() -> void` — The point of the table is that a new status is an entry, not a branch - so the loop that applies them may never name one. Without this, the dispatch can rot bac…

Private:
- L9-13 `_make_unit`
- L222-229 `_body_of`

Uses: StatusIconCatalog, StatusRegistry, Unit, UnitData
Used by: —
Loads: res://Scenes/BattleScene/Assets/StatusIcons.tres, res://Core/Unit.gd

