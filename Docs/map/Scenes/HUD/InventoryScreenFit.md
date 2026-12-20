<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryScreenFit.gd` — `class_name InventoryScreenFit` extends `RefCounted`

`115` lines · [back to the map](../../../CODEBASE_MAP.md)

> The bag window's layout metrics and screen fit: the spacing its pieces use, the panel size, the grid cell size and the tray height that keep it inside the logic…

Sections: Constants · Public Methods · Private Methods
- L10 `class Fit extends RefCounted` (members are not indexed)

Constants:
- L20 `PADDING: int = 14`
- L21 `ROW_SEPARATION: int = 8`
- L22 `COLUMN_SEPARATION: int = 16`
- L23 `CORNER_RADIUS: int = 0`
- L24 `BORDER_WIDTH: int = 2`
- L27 `GRID_PAD: int = 8` — The well the grid sits in is padded less than a text panel: the cells carry their own gap, and every pixel here is a pixel the squares cannot use.
- L28 `PANEL_WIDTH: float = 1180.0`
- L29 `PANEL_HEIGHT: float = 688.0`
- L30 `VIEWPORT_MARGIN: float = 16.0`
- L32 `BAG_COLUMN_WIDTH: float = 440.0` — How wide the bag column is: the grid well at full cell size, with the item viewer beside it.
- L34 `HEADER_RESERVE: float = 44.0` — The header height the fit reserves: the title row, the hint's one line and its line box.
- L36 `BAND_RESERVE: float = 26.0` — The band height the fit reserves when the band has not measured itself yet.
- L38 `MIN_CELL_SIZE: float = 24.0` — The smallest cell the window shrinks the grid to when the viewport is tighter than the panel.
- L41 `MIN_DETAIL_WIDTH: float = 360.0` — The width the item viewer is always left when the grid shrinks: its title row holds the lock button and the footprint, and those must stay reachable at the larg…

Public API:
- L46-48 `static panel_size(screen: Vector2) -> Vector2` — The largest panel that fits `screen` with the viewport margin kept clear on every edge.
- L54-76 `static fit(panel: Vector2, bag: Vector2i, band: Vector2, inset: float, row_gap: float, column_gap: float, grid_pad: int) -> Fit` — The layout `panel` supports for a `bag` of the given shape and `band` measurements: the grid cell, the tray height that cell was measured with, and the bag colu…
- L80-81 `static body_minimum_size(main_min: Vector2, column_gap: float) -> Vector2` — The body's minimum size from the main column's: the rail and its gap sit beside the column.

Private:
- L85-94 `_bag_width`
- L97-99 `_cell_for_width`
- L102-106 `_cell_for_height`
- L109-113 `_cell_for`

Uses: InventoryGridCanvas, InventorySidebar, InventoryStashView
Used by: GDTest/InventoryGuardPlaytestTest.gd, GDTest/InventoryInspectorPlaytestTest.gd, GDTest/InventoryScreenFitTest.gd, GDTest/InventoryViewportPlaytestTest.gd, Scenes/HUD/InventoryBodyView.gd, Scenes/HUD/InventoryHeaderView.gd, Scenes/HUD/InventoryPopup.gd
Loads: —

