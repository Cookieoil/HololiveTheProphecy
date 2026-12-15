<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryChrome.gd` — `class_name InventoryChrome` extends `RefCounted`

`167` lines · [back to the map](../../../CODEBASE_MAP.md)

> The boxes the shared inventory draws its surfaces with: the panel that holds the window, the well a grid, an inspector or a stash tray sits in, and the chip a s…

Sections: Constants · Public Methods

Constants:
- L12 `PANEL_BG: Color = DebugMenuPopup.PANEL_BG` — The palette the pile viewer and the debug palette share, so the panels are one chrome.
- L13 `PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER`
- L15 `WELL_BG: Color = Color(0.055, 0.065, 0.085, 1.0)` — The recessed surface the grid, the inspector and the stash tray sit in: one step below the panel.
- L16 `WELL_BORDER: Color = Color(0.20, 0.25, 0.32, 1.0)`
- L17 `CHIP_ALPHA: float = 0.18`
- L19 `RAIL_BG: Color = Color(0.075, 0.090, 0.115, 1.0)` — The rail a collapsible sidebar keeps on the window's left edge.
- L20 `RAIL_BORDER: Color = Color(0.162, 0.204, 0.260, 1.0)`
- L22 `DRAWER_BG: Color = Color(0.086, 0.102, 0.128, 1.0)` — The drawer a sidebar section opens onto the main area, one step above the rail.
- L24 `SEGMENT_BG: Color = Color(0.075, 0.090, 0.115, 1.0)` — A segmented switch cell (Items / Stones); the selected one wears the accent underline.
- L25 `SEGMENT_SELECTED_BG: Color = Color(0.130, 0.180, 0.240, 1.0)`
- L26 `SEGMENT_BORDER: Color = Color(0.20, 0.25, 0.32, 1.0)`
- L27 `ACCENT: Color = Color(0.34, 0.62, 0.80, 0.9)`
- L28 `ACCENT_BRIGHT: Color = Color(0.62, 0.88, 1.0)`
- L30 `LOCK_ACCENT: Color = Color(0.96, 0.78, 0.34, 0.95)` — The frame an item wears while it is locked in the viewer for socketing.
- L32 `BAND_BG: Color = Color(0.13, 0.19, 0.26, 1.0)` — The heading band above the grid and the tray, at the options window's band tones.
- L33 `BAND_TEXT: Color = Color(0.74, 0.86, 0.97)`
- L34 `BAND_FONT_SIZE: int = 13`
- L35 `BAND_WIDTH: int = 2`
- L36 `BAND_PAD_H: float = 6.0`
- L37 `BAND_PAD_V: float = 2.0`

Public API:
- L42-48 `static panel_box(radius: int, border_width: int) -> StyleBoxFlat` — The window's own surface.
- L52-62 `static well_box(pad: int, radius: int, border_width: int) -> StyleBoxFlat` — A recessed surface with the same padding on every edge.
- L67-79 `static chip_box(fill: Color, border: Color, radius: int, pad_h: float, pad_v: float) -> StyleBoxFlat` — A stash chip in the fill of the item it carries. The fill is decided by `InventoryItemVisuals`, which is what knows a component from a finished item, and the bo…
- L83-89 `static rail_box() -> StyleBoxFlat` — The sidebar rail: a recessed strip one step below the panel, separated from the main area.
- L93-103 `static drawer_box(pad: int) -> StyleBoxFlat` — The drawer a sidebar section opens onto the main area: the panel tone with even padding.
- L108-122 `static segment_box(selected: bool, lit: bool = false) -> StyleBoxFlat` — A segment of the Items / Stones switch: the selected one is filled and underlined; `lit` is the hover and press state, a step brighter than the resting segment.
- L126-129 `static locked_well_box(pad: int) -> StyleBoxFlat` — The inspector's well while an item is locked: the same well, framed in the lock accent.
- L133-143 `static band_box() -> StyleBoxFlat` — The heading band above the grid and the tray, matching the options window's bands.
- L148-165 `static add_band(page: VBoxContainer, band_name: String, text: String) -> HBoxContainer` — Opens a heading band on `page` and returns the row inside it, so a caller can put a control - the rotate button - on the same line as the title.

Uses: DebugMenuPopup
Used by: Scenes/HUD/InventoryBodyView.gd, Scenes/HUD/InventoryGridCanvas.gd, Scenes/HUD/InventoryInspector.gd, Scenes/HUD/InventoryItemVisuals.gd, Scenes/HUD/InventoryPopup.gd, Scenes/HUD/InventorySidebar.gd, Scenes/HUD/InventoryStashView.gd
Loads: —

