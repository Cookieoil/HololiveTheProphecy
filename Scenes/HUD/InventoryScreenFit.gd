class_name InventoryScreenFit
extends RefCounted
## The bag window's layout metrics and screen fit: the spacing its pieces use, the panel size, the
## grid cell size and the tray height that keep it inside the logical viewport at every UI scale.

#region Constants
const PADDING: int = 14
const ROW_SEPARATION: int = 8
const COLUMN_SEPARATION: int = 16
const CORNER_RADIUS: int = 0
const BORDER_WIDTH: int = 2
## The well the grid sits in is padded less than a text panel: the cells carry their own gap, and
## every pixel here is a pixel the squares cannot use.
const GRID_PAD: int = 8
const PANEL_WIDTH: float = 1180.0
const PANEL_HEIGHT: float = 688.0
const VIEWPORT_MARGIN: float = 16.0
## How wide the bag column is: the grid well at full cell size, with the item viewer beside it.
const BAG_COLUMN_WIDTH: float = 440.0
## The header height the fit reserves: the title row, the hint's one line and its line box.
const HEADER_RESERVE: float = 44.0
## The band height the fit reserves when the band has not measured itself yet.
const BAND_RESERVE: float = 26.0
## The smallest cell the window shrinks the grid to when the viewport is tighter than the panel.
const MIN_CELL_SIZE: float = 24.0
## The width the item viewer is always left when the grid shrinks: its title row holds the lock
## button and the footprint, and those must stay reachable at the largest UI scale.
const MIN_DETAIL_WIDTH: float = 360.0
#endregion

#region Public Methods
## The largest panel that fits `screen` with the viewport margin kept clear on every edge.
static func panel_size(screen: Vector2) -> Vector2:
	var room: Vector2 = screen - Vector2(VIEWPORT_MARGIN, VIEWPORT_MARGIN) * 2.0
	return Vector2(minf(PANEL_WIDTH, room.x), minf(PANEL_HEIGHT, room.y))


## The cell size that fits the panel: the default, or smaller when the grid and the tray would
## overflow the height or the item viewer would lose its width.
static func cell_size(
	panel: Vector2, bag: Vector2i, band_height: float, inset: float,
	row_gap: float, column_gap: float, grid_pad: int
) -> float:
	var inner: Vector2 = panel - Vector2(inset, inset)
	var body_h: float = inner.y - HEADER_RESERVE - row_gap
	var main_w: float = inner.x - InventorySidebar.RAIL_WIDTH - column_gap
	var stash_h: float = InventoryStashView.MIN_HEIGHT
	var cell: float = minf(
		_cell_for_width(main_w, bag.x, column_gap, grid_pad),
		_cell_for_height(body_h, band_height, stash_h, bag.y, row_gap, grid_pad)
	)
	if cell < InventoryGridCanvas.CELL_SIZE:
		stash_h = InventoryStashView.COMPACT_HEIGHT
		cell = minf(
			_cell_for_width(main_w, bag.x, column_gap, grid_pad),
			_cell_for_height(body_h, band_height, stash_h, bag.y, row_gap, grid_pad)
		)
	return clampf(cell, MIN_CELL_SIZE, InventoryGridCanvas.CELL_SIZE)


## The tray height that goes with `cell`: the two-row tray at full size, the one-row tray once the
## grid has shrunk.
static func stash_height(cell: float) -> float:
	if is_equal_approx(cell, InventoryGridCanvas.CELL_SIZE):
		return InventoryStashView.MIN_HEIGHT
	return InventoryStashView.COMPACT_HEIGHT


## The bag column's minimum width for `cell`: the default column at full size, the well itself once
## the grid has shrunk, never narrower than the band it carries.
static func bag_width(cell: float, columns: int, band_width: float, grid_pad: int) -> float:
	var grid_w: float = (
		float(columns) * cell
		+ float(columns - 1) * InventoryGridCanvas.CELL_GAP
		+ float(grid_pad) * 2.0
	)
	var width: float = maxf(grid_w, band_width)
	if is_equal_approx(cell, InventoryGridCanvas.CELL_SIZE):
		width = maxf(BAG_COLUMN_WIDTH, width)
	return width


## The body's minimum size from the main column's: the rail and its gap sit beside the column.
static func body_minimum_size(main_min: Vector2, column_gap: float) -> Vector2:
	return Vector2(InventorySidebar.RAIL_WIDTH + column_gap + main_min.x, main_min.y)
#endregion

#region Private Methods
static func _cell_for_width(main_w: float, cells: int, column_gap: float, grid_pad: int) -> float:
	var budget: float = main_w - column_gap - MIN_DETAIL_WIDTH
	return _cell_for(budget, cells, grid_pad)


static func _cell_for_height(
	body_h: float, band_h: float, stash_h: float, cells: int, row_gap: float, grid_pad: int
) -> float:
	var budget: float = body_h - band_h - row_gap * 2.0 - stash_h
	return _cell_for(budget, cells, grid_pad)


static func _cell_for(budget: float, cells: int, grid_pad: int) -> float:
	if cells <= 0:
		return InventoryGridCanvas.CELL_SIZE
	var chrome: float = float(grid_pad) * 2.0 + float(cells - 1) * InventoryGridCanvas.CELL_GAP
	return floorf((budget - chrome) / float(cells))
#endregion
