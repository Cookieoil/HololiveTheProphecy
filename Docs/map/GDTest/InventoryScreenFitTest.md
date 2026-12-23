<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/InventoryScreenFitTest.gd` — `class_name InventoryScreenFitTest` extends `GdUnitTestSuite`

`49` lines · [back to the map](../../CODEBASE_MAP.md)

> Pins the single screen-fit call: the grid cell, the viewer and tray heights and the bag column width come from the same calculation, including the band between…

Public API:
- L8-15 `test_a_full_size_panel_keeps_the_full_viewer_tray_and_bag_column() -> void`
- L20-24 `test_a_shorter_panel_shrinks_the_cell_before_the_tray() -> void` — A window shorter than the full one shrinks the cell first: the viewer keeps its height and the tray keeps its floor until the detail column itself no longer fit…
- L30-36 `test_a_150_percent_viewport_keeps_the_grid_above_its_floor() -> void` — The tray used to sit under the grid and take 96 pixels of the 150% viewport from it, which drove the cell to its floor. Beside the grid it costs the cell nothin…

Private:
- L39-48 `_fit`

Uses: GridInventory, InventoryGridCanvas, InventoryInspector, InventoryScreenFit, InventoryStashView
Used by: —
Loads: —

