<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/ItemShapeIcon.gd` — `class_name ItemShapeIcon` extends `Control`

`127` lines · [back to the map](../../../CODEBASE_MAP.md)

> A polyomino silhouette at a fixed cell size: the footprint an item takes, shrunk. The grid canvas gives every cell its own control because every cell takes a cl…

Sections: Constants · Public Variables · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L15 `DEFAULT_CELL_SIZE: float = 8.0`
- L16 `DEFAULT_CELL_GAP: float = 1.0`
- L17 `DEFAULT_FILL: Color = Color(0.14, 0.20, 0.27, 1.0)`
- L18 `DEFAULT_BORDER: Color = Color(0.45, 0.78, 0.95, 0.75)`
- L19 `OUTLINE_WIDTH: float = 1.0`

State:
- L24 `cells: Array[Vector2i] = []` — The occupied cells, as offsets from the shape's top-left cell.
- L25 `cell_size: float = DEFAULT_CELL_SIZE`
- L26 `cell_gap: float = DEFAULT_CELL_GAP`
- L27 `fill_color: Color = DEFAULT_FILL`
- L28 `border_color: Color = DEFAULT_BORDER`
- L30 `outline_width: float = OUTLINE_WIDTH` — How thick the piece's own outline is drawn, in pixels. The grid wears a thicker one than a chip.
- L34 `box_cells: Vector2i = Vector2i.ZERO` — The box the silhouette is drawn inside, in cells. Zero draws it at its own footprint; a set box reserves the same square for every shape, so a one-cell item is…

Public API:
- L45-58 `setup(p_cells: Array[Vector2i], p_cell_size: float, p_fill: Color, p_border: Color, p_box_cells: Vector2i = Vector2i.ZERO) -> void` — Draws `p_cells` at `p_cell_size`, in the item's own fill and border tones. `p_box_cells` reserves a fixed box for the drawing, which is what keeps one shape's s…
- L62-69 `footprint() -> Vector2` — The size the silhouette needs, so a caller can reserve the room before drawing it.
- L73-78 `cell_extent() -> Vector2i` — How many cells wide and tall the shape itself is, ignoring the box it is drawn in.
- L85-91 `static fill_rect(cell: Vector2i, p_cell_size: float, p_gap: float) -> Rect2` — The rectangle one cell of a silhouette fills: the cell grown by half the gap on every side, so two cells that touch meet exactly, a lone cell stands the same di…
- L97-115 `static border_rects(p_cells: Array[Vector2i], p_cell_size: float, p_gap: float, width: float) -> Array[Rect2]` — Where a silhouette's border is painted: one rectangle per side that faces out, inside the cell's own rect, so the outline runs once around the piece and the sid…

Private:
- L38-39 `_init`
- L119-125 `_draw`

Uses: —
Used by: GDTest/ItemShapeIconTest.gd, Scenes/HUD/InventoryGridCanvas.gd, Scenes/HUD/InventoryInspector.gd, Scenes/HUD/InventoryItemVisuals.gd
Loads: —

