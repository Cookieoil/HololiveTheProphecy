<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryChrome.gd` — `class_name InventoryChrome` extends `RefCounted`

`61` lines · [back to the map](../../../CODEBASE_MAP.md)

> The boxes the shared inventory draws its surfaces with: the panel that holds the window, the well a grid, an inspector or a stash tray sits in, and the chip a s…

Sections: Constants · Public Methods

Constants:
- L12 `PANEL_BG: Color = DebugMenuPopup.PANEL_BG` — The palette the pile viewer and the debug palette share, so the panels are one chrome.
- L13 `PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER`
- L15 `WELL_BG: Color = Color(0.055, 0.065, 0.085, 1.0)` — The recessed surface the grid, the inspector and the stash tray sit in: one step below the panel.
- L16 `WELL_BORDER: Color = Color(0.20, 0.25, 0.32, 1.0)`
- L17 `CHIP_ALPHA: float = 0.18`

Public API:
- L22-28 `static panel_box(radius: int, border_width: int) -> StyleBoxFlat` — The window's own surface.
- L32-42 `static well_box(pad: int, radius: int, border_width: int) -> StyleBoxFlat` — A recessed surface with the same padding on every edge.
- L47-59 `static chip_box(fill: Color, border: Color, radius: int, pad_h: float, pad_v: float) -> StyleBoxFlat` — A stash chip in the fill of the item it carries. The fill is decided by `InventoryItemVisuals`, which is what knows a component from a finished item, and the bo…

Uses: DebugMenuPopup
Used by: Scenes/HUD/InventoryInspector.gd, Scenes/HUD/InventoryItemVisuals.gd, Scenes/HUD/InventoryPopup.gd, Scenes/HUD/InventoryStashView.gd
Loads: —

