class_name InventoryScreenFitTest
extends GdUnitTestSuite
## Pins the single screen-fit call: the grid cell, the viewer and tray heights and the bag column
## width come from the same calculation, including the band between the offered UI scales. The tray
## shares the detail column with the viewer, so it no longer takes height from the grid.


func test_a_full_size_panel_keeps_the_full_viewer_tray_and_bag_column() -> void:
	var fit: InventoryScreenFit.Fit = _fit(
		Vector2(InventoryScreenFit.PANEL_WIDTH, InventoryScreenFit.PANEL_HEIGHT)
	)
	assert_float(fit.cell_size).is_equal(InventoryGridCanvas.CELL_SIZE)
	assert_float(fit.inspector_height).is_equal(InventoryInspector.HEIGHT)
	assert_float(fit.stash_height).is_equal(InventoryStashView.MIN_HEIGHT)
	assert_float(fit.bag_width).is_equal(InventoryScreenFit.BAG_COLUMN_WIDTH)


## A window shorter than the full one shrinks the cell first: the viewer keeps its height and the tray
## keeps its floor until the detail column itself no longer fits.
func test_a_shorter_panel_shrinks_the_cell_before_the_tray() -> void:
	var fit: InventoryScreenFit.Fit = _fit(Vector2(InventoryScreenFit.PANEL_WIDTH, 500.0))
	assert_float(fit.cell_size).is_less(InventoryGridCanvas.CELL_SIZE)
	assert_float(fit.inspector_height).is_equal(InventoryInspector.HEIGHT)
	assert_float(fit.stash_height).is_equal(InventoryStashView.MIN_HEIGHT)


## The tray used to sit under the grid and take 96 pixels of the 150% viewport from it, which drove
## the cell to its floor. Beside the grid it costs the cell nothing: the cell stays above the floor and
## only the detail column pays for the compact stop.
func test_a_150_percent_viewport_keeps_the_grid_above_its_floor() -> void:
	var fit: InventoryScreenFit.Fit = _fit(InventoryScreenFit.panel_size(Vector2(853.0, 480.0)))
	assert_float(fit.cell_size).is_equal(36.0)
	assert_float(fit.cell_size).is_greater(InventoryScreenFit.MIN_CELL_SIZE)
	assert_float(fit.inspector_height).is_equal(InventoryInspector.COMPACT_HEIGHT)
	assert_float(fit.stash_height).is_equal(InventoryStashView.COMPACT_HEIGHT)
	assert_float(fit.bag_width).is_equal(325.0)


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
