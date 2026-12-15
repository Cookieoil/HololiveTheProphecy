<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryScreenFit.gd` — `class_name InventoryScreenFit` extends `RefCounted`

`107` lines · [back to the map](../../../CODEBASE_MAP.md)

> The bag window's layout metrics and screen fit: the spacing its pieces use, the panel size, the grid cell size and the tray height that keep it inside the logic…

Sections: Constants · Public Methods · Private Methods

Constants:
- L7 `PADDING: int = 14`
- L8 `ROW_SEPARATION: int = 8`
- L9 `COLUMN_SEPARATION: int = 16`
- L10 `CORNER_RADIUS: int = 0`
- L11 `BORDER_WIDTH: int = 2`
- L14 `GRID_PAD: int = 8` — The well the grid sits in is padded less than a text panel: the cells carry their own gap, and every pixel here is a pixel the squares cannot use.
- L15 `PANEL_WIDTH: float = 1180.0`
- L16 `PANEL_HEIGHT: float = 688.0`
- L17 `VIEWPORT_MARGIN: float = 16.0`
- L19 `BAG_COLUMN_WIDTH: float = 440.0` — How wide the bag column is: the grid well at full cell size, with the item viewer beside it.
- L21 `HEADER_RESERVE: float = 44.0` — The header height the fit reserves: the title row, the hint's one line and its line box.
- L23 `BAND_RESERVE: float = 26.0` — The band height the fit reserves when the band has not measured itself yet.
- L25 `MIN_CELL_SIZE: float = 24.0` — The smallest cell the window shrinks the grid to when the viewport is tighter than the panel.
- L28 `MIN_DETAIL_WIDTH: float = 360.0` — The width the item viewer is always left when the grid shrinks: its title row holds the lock button and the footprint, and those must stay reachable at the larg…

Public API:
- L33-35 `static panel_size(screen: Vector2) -> Vector2` — The largest panel that fits `screen` with the viewport margin kept clear on every edge.
- L40-58 `static cell_size(panel: Vector2, bag: Vector2i, band_height: float, inset: float, row_gap: float, column_gap: float, grid_pad: int) -> float` — The cell size that fits the panel: the default, or smaller when the grid and the tray would overflow the height or the item viewer would lose its width.
- L63-66 `static stash_height(cell: float) -> float` — The tray height that goes with `cell`: the two-row tray at full size, the one-row tray once the grid has shrunk.
- L71-80 `static bag_width(cell: float, columns: int, band_width: float, grid_pad: int) -> float` — The bag column's minimum width for `cell`: the default column at full size, the well itself once the grid has shrunk, never narrower than the band it carries.
- L84-85 `static body_minimum_size(main_min: Vector2, column_gap: float) -> Vector2` — The body's minimum size from the main column's: the rail and its gap sit beside the column.

Private:
- L89-91 `_cell_for_width`
- L94-98 `_cell_for_height`
- L101-105 `_cell_for`

Uses: InventoryGridCanvas, InventorySidebar, InventoryStashView
Used by: Scenes/HUD/InventoryBodyView.gd, Scenes/HUD/InventoryPopup.gd
Loads: —

