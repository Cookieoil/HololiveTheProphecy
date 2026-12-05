class_name ItemShapeIcon
extends Control
## A polyomino silhouette at a fixed cell size: the footprint an item takes, shrunk.
##
## The grid canvas gives every cell its own control because every cell takes a click. A chip in
## the stash, the inspector or the crafting bench takes no click per cell, so it is drawn here
## with two rectangles per cell instead of a node per cell - which is why a bench listing a dozen
## recipes costs no more than the labels it already draws.

#region Constants
const DEFAULT_CELL_SIZE: float = 8.0
const DEFAULT_CELL_GAP: float = 1.0
const DEFAULT_FILL: Color = Color(0.14, 0.20, 0.27, 1.0)
const DEFAULT_BORDER: Color = Color(0.45, 0.78, 0.95, 0.75)
const OUTLINE_WIDTH: float = 1.0
#endregion

#region Public Variables
## The occupied cells, as offsets from the shape's top-left cell.
var cells: Array[Vector2i] = []
var cell_size: float = DEFAULT_CELL_SIZE
var cell_gap: float = DEFAULT_CELL_GAP
var fill_color: Color = DEFAULT_FILL
var border_color: Color = DEFAULT_BORDER
## The box the silhouette is drawn inside, in cells. Zero draws it at its own footprint; a set box
## reserves the same square for every shape, so a one-cell item is not drawn smaller than a
## three-cell one and the column holding it never changes width between two items.
var box_cells: Vector2i = Vector2i.ZERO
#endregion

#region Lifecycle Methods
# A silhouette is a drawing, not a target: whatever holds it - a chip, a card row, a socket - owns
# the pointer, and an icon that took the hover would starve the control around it.
func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
#endregion

#region Public Methods
## Draws `p_cells` at `p_cell_size`, in the item's own fill and border tones. `p_box_cells` reserves
## a fixed box for the drawing, which is what keeps one shape's size the same as the next.
func setup(
	p_cells: Array[Vector2i],
	p_cell_size: float,
	p_fill: Color,
	p_border: Color,
	p_box_cells: Vector2i = Vector2i.ZERO
) -> void:
	cells = p_cells.duplicate()
	cell_size = p_cell_size
	fill_color = p_fill
	border_color = p_border
	box_cells = p_box_cells
	custom_minimum_size = footprint()
	queue_redraw()


## The size the silhouette needs, so a caller can reserve the room before drawing it.
func footprint() -> Vector2:
	var extent: Vector2i = box_cells if box_cells.x > 0 and box_cells.y > 0 else cell_extent()
	if extent.x <= 0 or extent.y <= 0:
		return Vector2.ZERO
	return Vector2(
		float(extent.x) * cell_size + float(extent.x - 1) * cell_gap,
		float(extent.y) * cell_size + float(extent.y - 1) * cell_gap
	)


## How many cells wide and tall the shape itself is, ignoring the box it is drawn in.
func cell_extent() -> Vector2i:
	var extent: Vector2i = Vector2i(0, 0)
	for cell: Vector2i in cells:
		extent.x = maxi(extent.x, cell.x + 1)
		extent.y = maxi(extent.y, cell.y + 1)
	return extent
#endregion

#region Private Methods
func _draw() -> void:
	var step: float = cell_size + cell_gap
	for cell: Vector2i in cells:
		var rect: Rect2 = Rect2(Vector2(float(cell.x) * step, float(cell.y) * step), Vector2(cell_size, cell_size))
		draw_rect(rect, fill_color)
		draw_rect(rect, border_color, false, OUTLINE_WIDTH)
#endregion
