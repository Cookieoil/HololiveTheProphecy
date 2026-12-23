<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryScreenFit.gd` — `class_name InventoryScreenFit` extends `RefCounted`

`122` lines · [back to the map](../../../CODEBASE_MAP.md)

> The bag window's layout metrics and screen fit: the spacing its pieces use, the panel size, the grid cell and the viewer and tray heights that keep it inside th…

Sections: Constants · Public Methods · Private Methods
- L10 `class Fit extends RefCounted` (members are not indexed)

Constants:
- L22 `PADDING: int = 14`
- L23 `ROW_SEPARATION: int = 8`
- L24 `COLUMN_SEPARATION: int = 16`
- L25 `CORNER_RADIUS: int = 0`
- L26 `BORDER_WIDTH: int = 2`
- L29 `GRID_PAD: int = 8` — The well the grid sits in is padded less than a text panel: the cells carry their own gap, and every pixel here is a pixel the squares cannot use.
- L30 `PANEL_WIDTH: float = 1000.0`
- L31 `PANEL_HEIGHT: float = 560.0`
- L32 `VIEWPORT_MARGIN: float = 16.0`
- L34 `BAG_COLUMN_WIDTH: float = 440.0` — How wide the bag column is: the grid well at full cell size, with the item viewer beside it.
- L36 `HEADER_RESERVE: float = 44.0` — The header height the fit reserves: the title row, the hint's one line and its line box.
- L38 `BAND_RESERVE: float = 26.0` — The band height the fit reserves when the band has not measured itself yet.
- L40 `MIN_CELL_SIZE: float = 24.0` — The smallest cell the window shrinks the grid to when the viewport is tighter than the panel.
- L43 `MIN_DETAIL_WIDTH: float = 360.0` — The width the item viewer is always left when the grid shrinks: its title row holds the lock button and the footprint, and those must stay reachable at the larg…

Public API:
- L48-50 `static panel_size(screen: Vector2) -> Vector2` — The largest panel that fits `screen` with the viewport margin kept clear on every edge.
- L58-83 `static fit(panel: Vector2, bag: Vector2i, band: Vector2, inset: float, row_gap: float, column_gap: float, grid_pad: int) -> Fit` — The layout `panel` supports for a `bag` of the given shape and `band` measurements: the grid cell, the viewer and tray heights the detail column can pay for, an…
- L87-88 `static body_minimum_size(main_min: Vector2, column_gap: float) -> Vector2` — The body's minimum size from the main column's: the rail and its gap sit beside the column.

Private:
- L92-101 `_bag_width`
- L104-106 `_cell_for_width`
- L109-113 `_cell_for_height`
- L116-120 `_cell_for`

Uses: InventoryGridCanvas, InventoryInspector, InventorySidebar, InventoryStashView
Used by: GDTest/InventoryGuardPlaytestTest.gd, GDTest/InventoryInspectorPlaytestTest.gd, GDTest/InventoryScreenFitTest.gd, GDTest/InventoryViewportPlaytestTest.gd, Scenes/HUD/InventoryBodyView.gd, Scenes/HUD/InventoryHeaderView.gd, Scenes/HUD/InventoryPopup.gd
Loads: —

