<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/AllyKitHitTestTest.gd` — `class_name AllyKitHitTestTest` extends `GdUnitTestSuite`

`167` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks down which board click opens an ally's kit: the unit under the point, and only when the engine's own hit test says that unit is what the pointer is actual…

Sections: Helpers · Finding the unit · Whether the click is aimed at it · Finding either side · The click zone is the face

Constants:
- L14 `UNIT_SCENE_PATH: String = "res://Scenes/BattleUnit/UnitUI.tscn"`

Public API:
- L66-68 `test_no_ally_under_a_point_reads_as_nothing() -> void`
- L71-76 `test_the_ally_whose_rect_holds_the_point_is_the_one_returned() -> void`
- L81-87 `test_a_click_lands_on_the_unit_itself_or_on_anything_it_draws() -> void`
- L90-95 `test_a_click_on_anything_else_is_not_aimed_at_the_unit() -> void`
- L100-102 `test_no_unit_under_a_point_reads_as_nothing() -> void`
- L105-110 `test_an_enemy_rect_holds_the_point_for_the_inspector() -> void`
- L113-117 `test_a_dead_unit_still_owning_its_rect_is_not_under_the_point() -> void`
- L124-140 `test_a_click_reaches_the_unit_only_on_its_face() -> void` — A click reaches a unit on its face and nowhere else: the badge strip and the HP readout above the art are the board, so a click there closes a frame instead of…
- L145-155 `test_the_sky_above_the_face_is_not_the_unit() -> void` — The empty column above the face is not the unit either, and the frame still anchors to the wider well the face sits in: narrowing the click zone never moved whe…
- L160-164 `test_a_widget_with_no_face_falls_back_to_its_own_rect() -> void` — A widget with no scene behind it keeps the behaviour it had before the zone was narrowed: the fallback is the frame's own rect, so a headless unit still answers…

Private:
- L17-25 `_ally_ui`
- L27-36 `_enemy_ui`
- L40-56 `_mounted`
- L59-61 `_frames`

Uses: AllyKitHitTest, Unit, UnitData, UnitUI
Used by: —
Loads: res://Scenes/BattleUnit/UnitUI.tscn

