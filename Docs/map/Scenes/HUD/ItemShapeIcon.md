<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/ItemShapeIcon.gd` — `class_name ItemShapeIcon` extends `Control`

`85` lines · [back to the map](../../../CODEBASE_MAP.md)

> A polyomino silhouette at a fixed cell size: the footprint an item takes, shrunk. The grid canvas gives every cell its own control because every cell takes a cl…

Sections: Constants · Public Variables · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L11 `DEFAULT_CELL_SIZE: float = 8.0`
- L12 `DEFAULT_CELL_GAP: float = 1.0`
- L13 `DEFAULT_FILL: Color = Color(0.14, 0.20, 0.27, 1.0)`
- L14 `DEFAULT_BORDER: Color = Color(0.45, 0.78, 0.95, 0.75)`
- L15 `OUTLINE_WIDTH: float = 1.0`

State:
- L20 `cells: Array[Vector2i] = []` — The occupied cells, as offsets from the shape's top-left cell.
- L21 `cell_size: float = DEFAULT_CELL_SIZE`
- L22 `cell_gap: float = DEFAULT_CELL_GAP`
- L23 `fill_color: Color = DEFAULT_FILL`
- L24 `border_color: Color = DEFAULT_BORDER`
- L28 `box_cells: Vector2i = Vector2i.ZERO` — The box the silhouette is drawn inside, in cells. Zero draws it at its own footprint; a set box reserves the same square for every shape, so a one-cell item is…

Public API:
- L41-54 `setup(p_cells: Array[Vector2i], p_cell_size: float, p_fill: Color, p_border: Color, p_box_cells: Vector2i = Vector2i.ZERO) -> void` — Draws `p_cells` at `p_cell_size`, in the item's own fill and border tones. `p_box_cells` reserves a fixed box for the drawing, which is what keeps one shape's s…
- L58-65 `footprint() -> Vector2` — The size the silhouette needs, so a caller can reserve the room before drawing it.
- L69-74 `cell_extent() -> Vector2i` — How many cells wide and tall the shape itself is, ignoring the box it is drawn in.

Private:
- L34-35 `_init`
- L78-83 `_draw`

Uses: —
Used by: Scenes/HUD/InventoryInspector.gd, Scenes/HUD/InventoryItemVisuals.gd
Loads: —

