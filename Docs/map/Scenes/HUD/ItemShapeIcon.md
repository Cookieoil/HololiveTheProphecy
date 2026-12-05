<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/ItemShapeIcon.gd` — `class_name ItemShapeIcon` extends `Control`

`67` lines · [back to the map](../../../CODEBASE_MAP.md)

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

Public API:
- L36-42 `setup(p_cells: Array[Vector2i], p_cell_size: float, p_fill: Color, p_border: Color) -> void` — Draws `p_cells` at `p_cell_size`, in the item's own fill and border tones.
- L46-56 `footprint() -> Vector2` — The size the silhouette needs, so a caller can reserve the room before drawing it.

Private:
- L30-31 `_init`
- L60-65 `_draw`

Uses: —
Used by: GDTest/InventoryPlaytestTest.gd, Scenes/HUD/InventoryBenchView.gd, Scenes/HUD/InventoryInspector.gd, Scenes/HUD/InventoryItemVisuals.gd, Scenes/HUD/InventoryPopup.gd
Loads: —

