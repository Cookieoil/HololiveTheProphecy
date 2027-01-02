class_name ItemShapeIcon
extends Control
## A polyomino silhouette at a fixed cell size: the footprint an item takes, shrunk.
##
## The grid canvas gives every cell its own control because every cell takes a click. A chip in
## the stash, the inspector or the crafting bench takes no click per cell, so it is drawn here
## with two rectangles per cell instead of a node per cell - which is why a bench listing a dozen
## recipes costs no more than the labels it already draws.
##
## Cells that touch are drawn as one piece: each cell's fill reaches across the gap to its
## neighbour and the border is painted once, on the sides that face out, so an L reads as an L
## instead of as three squares that happen to sit next to each other.

#region Constants
const DEFAULT_CELL_SIZE: float = 8.0
const DEFAULT_CELL_GAP: float = 1.0
const DEFAULT_FILL: Color = Color(0.14, 0.20, 0.27, 1.0)
const DEFAULT_BORDER: Color = Color(0.45, 0.78, 0.95, 0.75)
const OUTLINE_WIDTH: float = 1.0
## The four diagonal neighbours of a cell, in the order `border_rects` checks a concave turn.
const DIAGONALS: Array[Vector2i] = [
	Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)
]
#endregion

#region Public Variables
## The occupied cells, as offsets from the shape's top-left cell.
var cells: Array[Vector2i] = []
var cell_size: float = DEFAULT_CELL_SIZE
var cell_gap: float = DEFAULT_CELL_GAP
var fill_color: Color = DEFAULT_FILL
var border_color: Color = DEFAULT_BORDER
## How thick the piece's own outline is drawn, in pixels. The grid wears a thicker one than a chip.
var outline_width: float = OUTLINE_WIDTH
## The box the silhouette is drawn inside, in cells. Zero draws it at its own footprint; a set box
## reserves the same square for every shape, so a one-cell item is not drawn smaller than a
## three-cell one and the column holding it never changes width between two items.
var box_cells: Vector2i = Vector2i.ZERO
#endregion

#region Lifecycle Methods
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


## The rectangle one cell of a silhouette fills: the cell grown by half the gap on every side, so two
## cells that touch meet exactly, a lone cell stands the same distance out all round, and a corner
## where the shape turns inwards is a right angle instead of a gap square with a rim to repair.
## @param p_gap  the grid's gap; the piece takes half of it from each side of the seam
static func fill_rect(cell: Vector2i, p_cell_size: float, p_gap: float) -> Rect2:
	var step: float = p_cell_size + p_gap
	var grow: float = p_gap * 0.5
	return Rect2(
		Vector2(float(cell.x) * step - grow, float(cell.y) * step - grow),
		Vector2(step, step)
	)


## Where a silhouette's border is painted: one rectangle per side that faces out, inside the cell's
## own rect, so the outline runs once around the piece and the sides that face a neighbour carry
## nothing at all. A turn where the shape steps inwards also caps its concave corner.
static func border_rects(
	p_cells: Array[Vector2i], p_cell_size: float, p_gap: float, width: float
) -> Array[Rect2]:
	var occupied: Dictionary = {}
	for cell: Vector2i in p_cells:
		occupied[cell] = true
	var thick: float = clampf(width, 0.0, p_cell_size)
	var made: Array[Rect2] = []
	for cell: Vector2i in p_cells:
		var rect: Rect2 = fill_rect(cell, p_cell_size, p_gap)
		if not occupied.has(cell + Vector2i.LEFT):
			made.append(Rect2(rect.position.x, rect.position.y, thick, rect.size.y))
		if not occupied.has(cell + Vector2i.RIGHT):
			made.append(Rect2(rect.end.x - thick, rect.position.y, thick, rect.size.y))
		if not occupied.has(cell + Vector2i.UP):
			made.append(Rect2(rect.position.x, rect.position.y, rect.size.x, thick))
		if not occupied.has(cell + Vector2i.DOWN):
			made.append(Rect2(rect.position.x, rect.end.y - thick, rect.size.x, thick))
		# CORNER: an inner turn needs a square cap or the two outer strips meet at one point.
		for corner: Vector2i in DIAGONALS:
			if (
				occupied.has(cell + Vector2i(corner.x, 0))
				and occupied.has(cell + Vector2i(0, corner.y))
				and not occupied.has(cell + corner)
			):
				var cap_x: float = rect.position.x if corner.x < 0 else rect.end.x - thick
				var cap_y: float = rect.position.y if corner.y < 0 else rect.end.y - thick
				made.append(Rect2(cap_x, cap_y, thick, thick))
	return made
#endregion

#region Private Methods
func _draw() -> void:
	if cells.is_empty():
		return
	for cell: Vector2i in cells:
		draw_rect(fill_rect(cell, cell_size, cell_gap), fill_color)
	for rect: Rect2 in border_rects(cells, cell_size, cell_gap, outline_width):
		draw_rect(rect, border_color)
#endregion
