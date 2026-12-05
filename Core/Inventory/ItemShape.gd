class_name ItemShape
extends RefCounted
## The cells of the inventory grid an item occupies, as offsets from its top-left cell.
##
## A shape is normalised: the cells always start at (0, 0), are deduplicated and sorted, so two
## shapes drawn differently compare equal and a rotation of a rotation is a shape again. The
## authoring form is one string per row (`"XX"`, `".X"`), because a designer writes a footprint in
## `Data/json/items.json` the way it is drawn.

#region Constants
## The character that marks an occupied cell in an authored row. Anything else is a gap.
const FILLED: String = "X"
## The character a normalised row prints for a gap.
const EMPTY: String = "."
#endregion

#region Public Variables
## The occupied cells, normalised to start at (0, 0) and sorted top-left first.
var cells: Array[Vector2i] = []
#endregion

#region Lifecycle Methods
func _init(p_cells: Array[Vector2i] = []) -> void:
	cells = normalize(p_cells)
#endregion

#region Public Methods
## Builds a shape from authored rows: `["XX", ".X"]` is an L of three cells.
static func from_rows(rows: Array) -> ItemShape:
	var built: Array[Vector2i] = []
	for y: int in rows.size():
		var row: String = str(rows[y])
		for x: int in row.length():
			if row[x] == FILLED:
				built.append(Vector2i(x, y))
	return ItemShape.new(built)


## A full rectangle, for a shape declared as two numbers.
static func from_rect(shape_width: int, shape_height: int) -> ItemShape:
	var built: Array[Vector2i] = []
	for y: int in maxi(0, shape_height):
		for x: int in maxi(0, shape_width):
			built.append(Vector2i(x, y))
	return ItemShape.new(built)


## Shifts, deduplicates and sorts a cell list, so every shape is stored the one same way.
static func normalize(source: Array[Vector2i]) -> Array[Vector2i]:
	if source.is_empty():
		return []
	var min_x: int = source[0].x
	var min_y: int = source[0].y
	for cell: Vector2i in source:
		min_x = mini(min_x, cell.x)
		min_y = mini(min_y, cell.y)
	var shifted: Array[Vector2i] = []
	for cell: Vector2i in source:
		var moved: Vector2i = cell - Vector2i(min_x, min_y)
		if not shifted.has(moved):
			shifted.append(moved)
	shifted.sort_custom(_sorts_before)
	return shifted


## How wide and how tall the shape is, in cells.
func bounds() -> Vector2i:
	var widest: int = 0
	var tallest: int = 0
	for cell: Vector2i in cells:
		widest = maxi(widest, cell.x + 1)
		tallest = maxi(tallest, cell.y + 1)
	return Vector2i(widest, tallest)


## How many cells the shape covers.
func area() -> int:
	return cells.size()


## The same shape turned `turns` quarter turns clockwise. A negative count turns anticlockwise,
## so a left-rotate is one anticlockwise turn rather than three clockwise ones.
func rotated(turns: int) -> ItemShape:
	var turned: Array[Vector2i] = cells.duplicate()
	for _step: int in posmod(turns, 4):
		var next: Array[Vector2i] = []
		for cell: Vector2i in turned:
			next.append(Vector2i(-cell.y, cell.x))
		turned = normalize(next)
	return ItemShape.new(turned)


## True when `cell` is part of the shape.
func has_cell(cell: Vector2i) -> bool:
	return cells.has(cell)


## The authored form: one string per row, `X` for a cell and `.` for a gap.
func to_rows() -> PackedStringArray:
	var extent: Vector2i = bounds()
	var rows: PackedStringArray = PackedStringArray()
	for y: int in extent.y:
		var row: String = ""
		for x: int in extent.x:
			row += FILLED if has_cell(Vector2i(x, y)) else EMPTY
		rows.append(row)
	return rows


## True when the shape covers at least one cell. A shape with none can never be placed.
func is_valid() -> bool:
	return not cells.is_empty()
#endregion

#region Private Methods
static func _sorts_before(a: Vector2i, b: Vector2i) -> bool:
	if a.y != b.y:
		return a.y < b.y
	return a.x < b.x
#endregion
