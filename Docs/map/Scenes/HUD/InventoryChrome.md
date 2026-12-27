<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryChrome.gd` — `class_name InventoryChrome` extends `RefCounted`

`110` lines · [back to the map](../../../CODEBASE_MAP.md)

> The boxes the shared inventory's views draw their surfaces with: the well a grid, an inspector or a stash tray sits in, the sidebar rail and its drawer, the seg…

Sections: Constants · Public Methods

Constants:
- L12 `WELL_BG: Color = Color(0.055, 0.065, 0.085, 1.0)` — The recessed surface the grid, the inspector and the stash tray sit in: one step below the panel.
- L13 `WELL_BORDER: Color = Color(0.20, 0.25, 0.32, 1.0)`
- L14 `CHIP_ALPHA: float = 0.18`
- L16 `RAIL_BG: Color = Color(0.075, 0.090, 0.115, 1.0)` — The rail a collapsible sidebar keeps on the window's left edge.
- L17 `RAIL_BORDER: Color = Color(0.162, 0.204, 0.260, 1.0)`
- L19 `DRAWER_BG: Color = Color(0.086, 0.102, 0.128, 1.0)` — The drawer a sidebar section opens onto the main area, one step above the rail.
- L21 `SEGMENT_BG: Color = Color(0.075, 0.090, 0.115, 1.0)` — A segmented switch cell (Items / Stones); the selected one wears the accent underline.
- L22 `SEGMENT_SELECTED_BG: Color = Color(0.130, 0.180, 0.240, 1.0)`
- L23 `SEGMENT_BORDER: Color = Color(0.20, 0.25, 0.32, 1.0)`
- L24 `ACCENT_BRIGHT: Color = UiPalette.KEYCAP_ACTIVE_BORDER`
- L26 `LOCK_ACCENT: Color = Color(0.96, 0.78, 0.34, 0.95)` — The frame an item wears while it is locked in the viewer for socketing.

Public API:
- L31-41 `static well_box(pad: int, radius: int, border_width: int) -> StyleBoxFlat` — A recessed surface with the same padding on every edge.
- L46-58 `static chip_box(fill: Color, border: Color, radius: int, pad_h: float, pad_v: float) -> StyleBoxFlat` — A stash chip in the fill of the item it carries. The fill is decided by `InventoryItemVisuals`, which is what knows a component from a finished item, and the bo…
- L62-68 `static rail_box() -> StyleBoxFlat` — The sidebar rail: a recessed strip one step below the panel, separated from the main area.
- L72-82 `static drawer_box(pad: int) -> StyleBoxFlat` — The drawer a sidebar section opens onto the main area: the panel tone with even padding.
- L87-101 `static segment_box(selected: bool, lit: bool = false) -> StyleBoxFlat` — A segment of the Items / Stones switch: the selected one is filled and underlined; `lit` is the hover and press state, a step brighter than the resting segment.
- L105-108 `static locked_well_box(pad: int) -> StyleBoxFlat` — The inspector's well while an item is locked: the same well, framed in the lock accent.

Uses: UiPalette
Used by: GDTest/InventoryStyleTest.gd, Scenes/HUD/InventoryGridCanvas.gd, Scenes/HUD/InventoryInspector.gd, Scenes/HUD/InventoryItemVisuals.gd, Scenes/HUD/InventorySidebar.gd, Scenes/HUD/InventoryStashView.gd
Loads: —

