<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryBodyView.gd` — `class_name InventoryBodyView` extends `RefCounted`

`142` lines · [back to the map](../../../CODEBASE_MAP.md)

> The bag window's body furniture, built in one place so the window script stays under its size ceiling: the main column, the grid well, the tray, the item viewer…

Sections: Constants · Public Variables · Public Methods · Private Methods

Constants:
- L8 `KEY_BAG: String = "ui.inventory.section.bag"`
- L9 `SOURCE_BAG: String = "ACTIVE INVENTORY"`
- L10 `KEY_ROTATE: String = "ui.inventory.rotate"`
- L11 `SOURCE_ROTATE: String = "Rotate"`
- L12 `KEY_ROTATE_HINT: String = "ui.inventory.rotate.hint"`
- L13 `SOURCE_ROTATE_HINT: String`
- L14 `KEY_INSPECT: String = "ui.inventory.section.inspect"`
- L15 `SOURCE_INSPECT: String = "ITEM"`

State:
- L20 `body: Control` — The body `Control` everything below hangs off; the window adds it to its column.
- L21 `main: Control`
- L22 `bag_column: Control`
- L23 `bag_band: Control`
- L24 `rotate_button: Button`
- L25 `canvas: InventoryGridCanvas`
- L26 `stash_view: InventoryStashView`
- L27 `inspector: InventoryInspector`
- L28 `sidebar: InventorySidebar`
- L29 `scrim: ColorRect`

Public API:
- L36-57 `build(scrim_color: Color) -> Control` — Builds the body subtree. The caller adds `body` to its column and wires every signal, because the window owns the handlers and the state they read.

Private:
- L61-75 `_build_main_column`
- L78-101 `_build_bag_column`
- L104-120 `_build_grid_well`
- L123-125 `_build_stash_area`
- L128-140 `_build_detail_column`

Uses: InventoryChrome, InventoryGridCanvas, InventoryInspector, InventoryItemVisuals, InventoryScreenFit, InventorySidebar, InventoryStashView
Used by: GDTest/HudTooltipTest.gd, Scenes/HUD/InventoryPopup.gd
Loads: —

