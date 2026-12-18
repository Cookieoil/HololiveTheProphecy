class_name InventoryScreenFitTest
extends GdUnitTestSuite
## Pins the single screen-fit call: the grid cell, the tray height it was measured with and the bag
## column width come from the same calculation, including the band between the offered UI scales.


func test_a_full_size_panel_keeps_the_full_tray_and_bag_column() -> void:
	var fit: InventoryScreenFit.Fit = _fit(
		Vector2(InventoryScreenFit.PANEL_WIDTH, InventoryScreenFit.PANEL_HEIGHT)
	)
	assert_float(fit.cell_size).is_equal(InventoryGridCanvas.CELL_SIZE)
	assert_float(fit.stash_height).is_equal(InventoryStashView.MIN_HEIGHT)
	assert_float(fit.bag_width).is_equal(InventoryScreenFit.BAG_COLUMN_WIDTH)


func test_the_compact_tray_stays_chosen_when_its_cell_reaches_full_size() -> void:
	var fit: InventoryScreenFit.Fit = _fit(Vector2(InventoryScreenFit.PANEL_WIDTH, 643.0))
	assert_float(fit.cell_size).is_equal(InventoryGridCanvas.CELL_SIZE)
	assert_float(fit.stash_height).is_equal(InventoryStashView.COMPACT_HEIGHT)
	assert_float(fit.bag_width).is_equal(InventoryScreenFit.BAG_COLUMN_WIDTH)


func test_a_150_percent_viewport_shrinks_the_cell_to_the_minimum_floor() -> void:
	var fit: InventoryScreenFit.Fit = _fit(InventoryScreenFit.panel_size(Vector2(853.0, 480.0)))
	assert_float(fit.cell_size).is_equal(InventoryScreenFit.MIN_CELL_SIZE)
	assert_float(fit.stash_height).is_equal(InventoryStashView.COMPACT_HEIGHT)
	assert_float(fit.bag_width).is_equal(229.0)


func _fit(panel: Vector2) -> InventoryScreenFit.Fit:
	return InventoryScreenFit.fit(
		panel,
		Vector2i(GridInventory.DEFAULT_WIDTH, GridInventory.DEFAULT_HEIGHT),
		Vector2(0.0, InventoryScreenFit.BAND_RESERVE),
		float(InventoryScreenFit.PADDING + InventoryScreenFit.BORDER_WIDTH) * 2.0,
		float(InventoryScreenFit.ROW_SEPARATION),
		float(InventoryScreenFit.COLUMN_SEPARATION),
		InventoryScreenFit.GRID_PAD
	)
