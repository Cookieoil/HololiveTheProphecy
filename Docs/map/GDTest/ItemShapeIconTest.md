<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/ItemShapeIconTest.gd` — `class_name ItemShapeIconTest` extends `GdUnitTestSuite`

`125` lines · [back to the map](../../CODEBASE_MAP.md)

> Pins the silhouette's geometry: cells that touch are painted as one piece, the border runs once around the outside of the piece, and a cell that stands off the…

Sections: Tests · Private Methods

Public API:
- L10-18 `test_touching_cells_are_painted_as_one_fill() -> void` — Cells that touch must not leave the grid's gap showing between them: each cell reaches half the gap toward its neighbour and the two rects meet, so an item read…
- L23-35 `test_a_cell_that_stands_alone_keeps_all_four_of_its_sides() -> void` — The cell that stands off the rest of the piece is the one a per-cell outline broke: its four sides have to be painted at the icon's cell size and at the grid's,…
- L40-45 `test_no_border_runs_inside_the_piece() -> void` — The border belongs to the outside of the piece: a line through the middle would show as a seam between two cells that are one shape.
- L50-52 `test_the_corner_where_the_shape_turns_is_solid() -> void` — Where the shape turns inwards, the corner of the piece is a right angle: the two cells beside it meet the one diagonal square the shape steps around, so there i…
- L57-66 `test_the_outline_turns_the_corner_where_the_shape_steps_in() -> void` — The two sides that meet at the corner where the shape turns inwards have to reach it, or the outline stops short of the point a player reads as a missing line.
- L71-84 `test_every_border_rect_stays_inside_the_piece() -> void` — Every border rectangle has to stay inside the piece's own painted extent, or the outline is drawn somewhere a player reads as a stray line instead of the edge o…

Private:
- L88-89 `_domino`
- L92-93 `_elbow`
- L97-98 `_pointed`
- L101-109 `_footprint`
- L112-116 `_covered`
- L119-123 `_filled`

Uses: InventoryGridCanvas, InventoryInspector, ItemShapeIcon
Used by: —
Loads: —

