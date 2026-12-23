<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/AllyKitHitTestTest.gd` — `class_name AllyKitHitTestTest` extends `GdUnitTestSuite`

`89` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks down which board click opens an ally's kit: the unit under the point, and only when the engine's own hit test says that unit is what the pointer is actual…

Sections: Helpers · Finding the unit · Whether the click is aimed at it · Finding either side

Public API:
- L35-37 `test_no_ally_under_a_point_reads_as_nothing() -> void`
- L40-45 `test_the_ally_whose_rect_holds_the_point_is_the_one_returned() -> void`
- L50-56 `test_a_click_lands_on_the_unit_itself_or_on_anything_it_draws() -> void`
- L59-64 `test_a_click_on_anything_else_is_not_aimed_at_the_unit() -> void`
- L69-71 `test_no_unit_under_a_point_reads_as_nothing() -> void`
- L74-79 `test_an_enemy_rect_holds_the_point_for_the_inspector() -> void`
- L82-86 `test_a_dead_unit_still_owning_its_rect_is_not_under_the_point() -> void`

Private:
- L11-19 `_ally_ui`
- L21-30 `_enemy_ui`

Uses: AllyKitHitTest, Unit, UnitData, UnitUI
Used by: —
Loads: —

