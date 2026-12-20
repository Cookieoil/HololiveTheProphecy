class_name InventoryScreenFit
extends RefCounted
## The bag window's layout metrics and screen fit: the spacing its pieces use, the panel size, the
## grid cell and the viewer and tray heights that keep it inside the logical viewport at every scale.


## One screen's fitted layout: the grid cell, the viewer and tray heights that go with it and the bag
## column width the cell leaves. They come from one call because the detail column's floors decide
## the height budget the cell was measured against.
class Fit extends RefCounted:
	## The grid cell size the panel fits.
	var cell_size: float = InventoryGridCanvas.CELL_SIZE
	## The item viewer's height on this screen: its full envelope or the compact stop.
	var inspector_height: float = InventoryInspector.HEIGHT
	## The floor the tray docked under the viewer reserves.
	var stash_height: float = InventoryStashView.MIN_HEIGHT
	## The bag column's minimum width for the cell.
	var bag_width: float = 0.0


#region Constants
const PADDING: int = 14
const ROW_SEPARATION: int = 8
const COLUMN_SEPARATION: int = 16
const CORNER_RADIUS: int = 0
const BORDER_WIDTH: int = 2
## The well the grid sits in is padded less than a text panel: the cells carry their own gap, and
## every pixel here is a pixel the squares cannot use.
const GRID_PAD: int = 8
const PANEL_WIDTH: float = 1000.0
const PANEL_HEIGHT: float = 560.0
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


## The layout `panel` supports for a `bag` of the given shape and `band` measurements: the grid
## cell, the viewer and tray heights the detail column can pay for, and the bag column's width. All
## of them come from one call so two of the pieces can never disagree at a scale between two stops.
## The tray sits beside the grid, not under it, so the grid keeps the height the tray used to take:
## only the detail column's floors can ask for the compact stop, and the cell shrinks on its own.
static func fit(
	panel: Vector2, bag: Vector2i, band: Vector2, inset: float,
	row_gap: float, column_gap: float, grid_pad: int
) -> Fit:
	var inner: Vector2 = panel - Vector2(inset, inset)
	var body_h: float = inner.y - HEADER_RESERVE - row_gap
	var main_w: float = inner.x - InventorySidebar.RAIL_WIDTH - column_gap
	var band_h: float = maxf(band.y, BAND_RESERVE)
	var full_detail: float = (
		band_h + row_gap * 2.0 + InventoryInspector.HEIGHT + InventoryStashView.MIN_HEIGHT
	)
	var compact: bool = full_detail > body_h
	var result: Fit = Fit.new()
	result.inspector_height = (
		InventoryInspector.COMPACT_HEIGHT if compact else InventoryInspector.HEIGHT
	)
	result.stash_height = (
		InventoryStashView.COMPACT_HEIGHT if compact else InventoryStashView.MIN_HEIGHT
	)
	var cell: float = minf(
		_cell_for_width(main_w, bag.x, column_gap, grid_pad),
		_cell_for_height(body_h, band_h, bag.y, row_gap, grid_pad)
	)
	result.cell_size = clampf(cell, MIN_CELL_SIZE, InventoryGridCanvas.CELL_SIZE)
	result.bag_width = _bag_width(result.cell_size, bag.x, band.x, grid_pad)
	return result


## The body's minimum size from the main column's: the rail and its gap sit beside the column.
static func body_minimum_size(main_min: Vector2, column_gap: float) -> Vector2:
	return Vector2(InventorySidebar.RAIL_WIDTH + column_gap + main_min.x, main_min.y)
#endregion

#region Private Methods
static func _bag_width(cell: float, columns: int, band_width: float, grid_pad: int) -> float:
	var grid_w: float = (
		float(columns) * cell
		+ float(columns - 1) * InventoryGridCanvas.CELL_GAP
		+ float(grid_pad) * 2.0
	)
	var width: float = maxf(grid_w, band_width)
	if is_equal_approx(cell, InventoryGridCanvas.CELL_SIZE):
		width = maxf(BAG_COLUMN_WIDTH, width)
	return width


static func _cell_for_width(main_w: float, cells: int, column_gap: float, grid_pad: int) -> float:
	var budget: float = main_w - column_gap - MIN_DETAIL_WIDTH
	return _cell_for(budget, cells, grid_pad)


static func _cell_for_height(
	body_h: float, band_h: float, cells: int, row_gap: float, grid_pad: int
) -> float:
	var budget: float = body_h - band_h - row_gap
	return _cell_for(budget, cells, grid_pad)


static func _cell_for(budget: float, cells: int, grid_pad: int) -> float:
	if cells <= 0:
		return InventoryGridCanvas.CELL_SIZE
	var chrome: float = float(grid_pad) * 2.0 + float(cells - 1) * InventoryGridCanvas.CELL_GAP
	return floorf((budget - chrome) / float(cells))
#endregion
