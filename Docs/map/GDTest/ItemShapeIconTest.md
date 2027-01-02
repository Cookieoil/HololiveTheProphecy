<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/ItemShapeIconTest.gd` — `class_name ItemShapeIconTest` extends `GdUnitTestSuite`

`213` lines · [back to the map](../../CODEBASE_MAP.md)

> Pins the silhouette's geometry: cells that touch are painted as one piece, the border runs once around the outside of the piece, and a cell that stands off the…

Sections: Constants · Tests · Private Methods

Constants:
- L9 `TURN_CELLS: Array[Vector2i] = [`
- L12 `TURN_CORNERS: Array[Vector2i] = [`

Public API:
- L20-28 `test_touching_cells_are_painted_as_one_fill() -> void` — Cells that touch must not leave the grid's gap showing between them: each cell reaches half the gap toward its neighbour and the two rects meet, so an item read…
- L33-45 `test_a_cell_that_stands_alone_keeps_all_four_of_its_sides() -> void` — The cell that stands off the rest of the piece is the one a per-cell outline broke: its four sides have to be painted at the icon's cell size and at the grid's,…
- L50-55 `test_no_border_runs_inside_the_piece() -> void` — The border belongs to the outside of the piece: a line through the middle would show as a seam between two cells that are one shape.
- L60-62 `test_the_corner_where_the_shape_turns_is_solid() -> void` — Where the shape turns inwards, the corner of the piece is a right angle: the two cells beside it meet the one diagonal square the shape steps around, so there i…
- L67-76 `test_the_outline_turns_the_corner_where_the_shape_steps_in() -> void` — The two sides that meet at the corner where the shape turns inwards have to reach it, or the outline stops short of the point a player reads as a missing line.
- L81-94 `test_every_border_rect_stays_inside_the_piece() -> void` — Every border rectangle has to stay inside the piece's own painted extent, or the outline is drawn somewhere a player reads as a stray line instead of the edge o…
- L99-118 `test_an_inner_corner_is_capped_in_every_turn() -> void` — Where the shape turns inwards, the two outer strips meet only at a point; the turning cell has to cap its corner or the outline reads as broken at every turn -…
- L123-127 `test_a_shape_without_an_inner_turn_carries_no_corner_cap() -> void` — The corner cap belongs to an inner turn only: a solid shape carries no extra rectangle. A domino needs three outer strips per cell, so a cap would show as a sev…
- L132-160 `test_the_grid_outline_steps_by_the_grid_gap() -> void` — The grid's outline must step by the grid's own gap: left on the icon default it drifts a pixel inside the tiles it wraps and loses two pixels per further cell.

Private:
- L164-165 `_domino`
- L168-169 `_elbow`
- L173-174 `_pointed`
- L177-185 `_footprint`
- L188-192 `_covered`
- L195-199 `_filled`
- L202-211 `_catalogue`

Uses: GridInventory, InventoryGridCanvas, InventoryInspector, ItemDefinition, ItemShape, ItemShapeIcon, PlacedItem
Used by: —
Loads: —

