class_name ItemShapeIconTest
extends GdUnitTestSuite
## Pins the silhouette's geometry: cells that touch are painted as one piece, the border runs once
## around the outside of the piece, and a cell that stands off the rest of the shape keeps all four
## of its sides instead of losing the one that faces the notch.

#region Constants
# TURN: per turn, the elbow's turning cell then the corner facing the notch it steps around.
const TURN_CELLS: Array[Vector2i] = [
	Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)
]
const TURN_CORNERS: Array[Vector2i] = [
	Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1), Vector2i(1, -1)
]
#endregion

#region Tests
## Cells that touch must not leave the grid's gap showing between them: each cell reaches half the
## gap toward its neighbour and the two rects meet, so an item reads as one shape.
func test_touching_cells_are_painted_as_one_fill() -> void:
	var cells: Array[Vector2i] = _domino()
	var cell: float = InventoryInspector.SHAPE_CELL
	var gap: float = ItemShapeIcon.DEFAULT_CELL_GAP
	var left: Rect2 = ItemShapeIcon.fill_rect(cells[0], cell, gap)
	var right: Rect2 = ItemShapeIcon.fill_rect(cells[1], cell, gap)
	assert_float(left.end.x).is_equal(right.position.x)
	assert_float(left.position.x).is_equal(-gap * 0.5)
	assert_float(right.end.x).is_equal(_footprint(cells, cell, gap).x + gap * 0.5)


## The cell that stands off the rest of the piece is the one a per-cell outline broke: its four
## sides have to be painted at the icon's cell size and at the grid's, whose gap is three pixels.
func test_a_cell_that_stands_alone_keeps_all_four_of_its_sides() -> void:
	for cell: float in [InventoryInspector.SHAPE_CELL, InventoryGridCanvas.CELL_SIZE]:
		var gap: float = (
			ItemShapeIcon.DEFAULT_CELL_GAP if cell == InventoryInspector.SHAPE_CELL
			else InventoryGridCanvas.CELL_GAP
		)
		var rects: Array[Rect2] = ItemShapeIcon.border_rects(_pointed(), cell, gap, 1.0)
		var point: Rect2 = ItemShapeIcon.fill_rect(Vector2i(1, 2), cell, gap)
		var middle: float = point.size.y * 0.5
		assert_bool(_covered(rects, point.position + Vector2(0.5, middle))).is_true()
		assert_bool(_covered(rects, point.position + Vector2(point.size.x - 0.5, middle))).is_true()
		assert_bool(_covered(rects, point.position + Vector2(middle, 0.5))).is_true()
		assert_bool(_covered(rects, point.position + Vector2(middle, point.size.y - 0.5))).is_true()


## The border belongs to the outside of the piece: a line through the middle would show as a seam
## between two cells that are one shape.
func test_no_border_runs_inside_the_piece() -> void:
	var cell: float = InventoryInspector.SHAPE_CELL
	var rects: Array[Rect2] = ItemShapeIcon.border_rects(_domino(), cell, 1.0, 1.0)
	var left: Rect2 = ItemShapeIcon.fill_rect(Vector2i.ZERO, cell, 1.0)
	assert_bool(_covered(rects, left.get_center())).is_false()
	assert_bool(_covered(rects, Vector2(cell + 0.5, left.get_center().y))).is_false()


## Where the shape turns inwards, the corner of the piece is a right angle: the two cells beside it
## meet the one diagonal square the shape steps around, so there is no square to puncture.
func test_the_corner_where_the_shape_turns_is_solid() -> void:
	var cell: float = InventoryInspector.SHAPE_CELL
	assert_bool(_filled(_elbow(), Vector2(cell - 0.5, cell - 0.5), cell, 1.0)).is_true()


## The two sides that meet at the corner where the shape turns inwards have to reach it, or the
## outline stops short of the point a player reads as a missing line.
func test_the_outline_turns_the_corner_where_the_shape_steps_in() -> void:
	for cell: float in [InventoryInspector.SHAPE_CELL, InventoryGridCanvas.CELL_SIZE]:
		var gap: float = (
			ItemShapeIcon.DEFAULT_CELL_GAP if cell == InventoryInspector.SHAPE_CELL
			else InventoryGridCanvas.CELL_GAP
		)
		var rects: Array[Rect2] = ItemShapeIcon.border_rects(_elbow(), cell, gap, 1.0)
		var seam: float = cell + gap * 0.5
		assert_bool(_covered(rects, Vector2(seam + 1.0, seam - 0.5))).is_true()
		assert_bool(_covered(rects, Vector2(seam - 0.5, seam + 1.0))).is_true()


## Every border rectangle has to stay inside the piece's own painted extent, or the outline is drawn
## somewhere a player reads as a stray line instead of the edge of the item.
func test_every_border_rect_stays_inside_the_piece() -> void:
	for cell: float in [InventoryInspector.SHAPE_CELL, InventoryGridCanvas.CELL_SIZE]:
		var gap: float = (
			ItemShapeIcon.DEFAULT_CELL_GAP if cell == InventoryInspector.SHAPE_CELL
			else InventoryGridCanvas.CELL_GAP
		)
		var grow: float = gap * 0.5
		var bounds: Rect2 = Rect2(
			Vector2(-grow, -grow), _footprint(_pointed(), cell, gap) + Vector2(gap, gap)
		)
		for rect: Rect2 in ItemShapeIcon.border_rects(_pointed(), cell, gap, 1.0):
			assert_bool(bounds.encloses(rect)).override_failure_message(
				"%s is painted outside %s" % [rect, bounds]
			).is_true()


## Where the shape turns inwards, the two outer strips meet only at a point; the turning cell has to
## cap its corner or the outline reads as broken at every turn - in all four rotations.
func test_an_inner_corner_is_capped_in_every_turn() -> void:
	var elbow: ItemShape = ItemShape.from_rows(["XX", "X."])
	for turn: int in 4:
		var cells: Array[Vector2i] = elbow.rotated(turn).cells
		var turn_cell: Vector2i = TURN_CELLS[turn]
		var corner: Vector2i = TURN_CORNERS[turn]
		for cell: float in [InventoryInspector.SHAPE_CELL, InventoryGridCanvas.CELL_SIZE]:
			var gap: float = (
				ItemShapeIcon.DEFAULT_CELL_GAP if cell == InventoryInspector.SHAPE_CELL
				else InventoryGridCanvas.CELL_GAP
			)
			for width: float in [1.0, float(InventoryGridCanvas.TILE_BORDER_WIDTH)]:
				var rects: Array[Rect2] = ItemShapeIcon.border_rects(cells, cell, gap, width)
				var framed: Rect2 = ItemShapeIcon.fill_rect(turn_cell, cell, gap)
				var cap_x: float = framed.position.x if corner.x < 0 else framed.end.x - width
				var cap_y: float = framed.position.y if corner.y < 0 else framed.end.y - width
				var cap: Rect2 = Rect2(cap_x, cap_y, width, width)
				assert_array(rects).contains([cap]).override_failure_message(
					"turn %d drew no cap at %s" % [turn, cap]
				)


## The corner cap belongs to an inner turn only: a solid shape carries no extra rectangle. A domino
## needs three outer strips per cell, so a cap would show as a seventh.
func test_a_shape_without_an_inner_turn_carries_no_corner_cap() -> void:
	var rects: Array[Rect2] = ItemShapeIcon.border_rects(
		_domino(), InventoryInspector.SHAPE_CELL, ItemShapeIcon.DEFAULT_CELL_GAP, 1.0
	)
	assert_int(rects.size()).is_equal(6)


## The grid's outline must step by the grid's own gap: left on the icon default it drifts a pixel
## inside the tiles it wraps and loses two pixels per further cell.
func test_the_grid_outline_steps_by_the_grid_gap() -> void:
	var catalogue: Dictionary = _catalogue()
	var bag: GridInventory = GridInventory.new(5, 5)
	var item: PlacedItem = bag.place(ItemDefinition.find(catalogue, "elbow"), Vector2i(0, 0))
	var canvas: InventoryGridCanvas = auto_free(InventoryGridCanvas.new())
	canvas.setup(bag, catalogue)
	var tile: Control = canvas.item_control(item.instance_id)
	assert_object(tile).is_not_null()
	if tile == null:
		return
	var wrapper: Control = canvas.get_node_or_null(
		"Items/Item_%d" % item.instance_id
	) as Control
	assert_object(wrapper).is_not_null()
	if wrapper == null:
		return
	var outline: ItemShapeIcon = wrapper.get_node_or_null("ItemOutline") as ItemShapeIcon
	assert_object(outline).is_not_null()
	if outline == null:
		return
	assert_float(outline.cell_gap).is_equal_approx(InventoryGridCanvas.CELL_GAP, 0.001)
	var drawn: Array[Rect2] = ItemShapeIcon.border_rects(
		outline.cells, outline.cell_size, outline.cell_gap, outline.outline_width
	)
	var expected: Array[Rect2] = ItemShapeIcon.border_rects(
		item.offsets(), InventoryGridCanvas.CELL_SIZE, InventoryGridCanvas.CELL_GAP,
		float(InventoryGridCanvas.TILE_BORDER_WIDTH)
	)
	assert_array(drawn).is_equal(expected)
#endregion

#region Private Methods
func _domino() -> Array[Vector2i]:
	return [Vector2i(0, 0), Vector2i(1, 0)]


func _elbow() -> Array[Vector2i]:
	return [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]


# POINT: the warblade's shape - a bar of two with a cell standing off the bar's right end.
func _pointed() -> Array[Vector2i]:
	return [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 2)]


func _footprint(cells: Array[Vector2i], cell: float, gap: float) -> Vector2:
	var extent: Vector2i = Vector2i.ZERO
	for offset: Vector2i in cells:
		extent.x = maxi(extent.x, offset.x + 1)
		extent.y = maxi(extent.y, offset.y + 1)
	return Vector2(
		float(extent.x) * cell + float(extent.x - 1) * gap,
		float(extent.y) * cell + float(extent.y - 1) * gap
	)


func _covered(rects: Array[Rect2], point: Vector2) -> bool:
	for rect: Rect2 in rects:
		if rect.has_point(point):
			return true
	return false


func _filled(cells: Array[Vector2i], point: Vector2, cell: float, gap: float) -> bool:
	for offset: Vector2i in cells:
		if ItemShapeIcon.fill_rect(offset, cell, gap).has_point(point):
			return true
	return false


func _catalogue() -> Dictionary:
	var catalogue: Dictionary = {}
	catalogue["elbow"] = ItemDefinition.from_data("elbow", {
		"display_name": "Elbow",
		"description": "d",
		"tier": ItemDefinition.TIER_COMPONENT,
		"shape": ["XX", "X."],
		"damage_dealt_flat": 1,
	})
	return catalogue
#endregion
