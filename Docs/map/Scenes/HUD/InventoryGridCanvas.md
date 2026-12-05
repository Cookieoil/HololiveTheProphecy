<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryGridCanvas.gd` — `class_name InventoryGridCanvas` extends `Control`

`273` lines · [back to the map](../../../CODEBASE_MAP.md)

> The drawn half of the shared bag: one cell per grid square, one panel per placed item, and a green/red preview of where the item in hand would land. Cells carry…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L16 `cell_pressed(cell: Vector2i)` — A cell was clicked. The window decides whether that places the item in hand.
- L18 `cell_hovered(cell: Vector2i)` — The pointer entered a cell, so the window can preview the item in hand there.
- L20 `item_pressed(instance_id: int)` — A placed item was clicked, so the window can pick it up.
- L22 `item_alt_pressed(instance_id: int)` — A placed item was right-clicked, so the window can hand it back to the stash.
- L24 `rotate_requested` — The pointer was over the grid and asked for a rotation.

Constants:
- L28 `CELL_SIZE: float = 54.0`
- L29 `CELL_GAP: float = 3.0`
- L30 `CELL_BG: Color = Color(0.055, 0.065, 0.085, 1.0)`
- L31 `CELL_BORDER: Color = Color(0.20, 0.25, 0.32, 1.0)`
- L32 `COMPONENT_BG: Color = Color(0.14, 0.20, 0.27, 1.0)`
- L33 `FINISHED_BG: Color = Color(0.26, 0.18, 0.33, 1.0)`
- L34 `ITEM_BORDER: Color = Color(0.45, 0.78, 0.95, 0.75)`
- L35 `ITEM_TEXT: Color = Color(0.86, 0.92, 0.98)`
- L36 `PREVIEW_OK: Color = Color(0.30, 0.80, 0.45, 0.55)`
- L37 `PREVIEW_BAD: Color = Color(0.88, 0.28, 0.28, 0.55)`
- L38 `LABEL_FONT_SIZE: int = 11`

State:
- L43 `inventory: GridInventory = null` — The bag this canvas draws. Never written here.
- L45 `definitions: Dictionary = {}` — Item id -> ItemDefinition, for the names and the tiers the panels wear.
- L47 `preview_item_id: String = ""` — The item in the player's hand and how it is turned, or an empty id for none.
- L48 `preview_rotation: int = 0`
- L50 `preview_ignore_id: int = -1` — The instance the preview is allowed to overlap - the one being moved - or -1 for a new item.
- L54 `_cells: Control`
- L55 `_items: Control`
- L56 `_preview: Control`
- L57 `_hover_cell: Vector2i = Vector2i(-1, -1)`

Public API:
- L76-79 `setup(p_inventory: GridInventory, p_definitions: Dictionary) -> void` — Binds the bag to draw and rebuilds every cell and item panel.
- L83-93 `rebuild() -> void` — Redraws the cells, the placed items and the preview from the bag as it stands.
- L98-102 `set_preview(item_id: String, rotation: int, cell: Vector2i) -> void` — Shows where `item_id`, turned `rotation`, would land if it were dropped on `cell`. An empty id clears the preview.
- L106-110 `clear_preview() -> void` — Drops the preview - the player put the item down or let it go.
- L114-117 `cell_control(cell: Vector2i) -> Control` — The cell control at `cell`, so a test can drive it with a real pointer event.
- L121-124 `item_control(instance_id: int) -> Control` — The panel drawing the item `instance_id` covers, so a test can click it where a player would.

Private:
- L61-71 `_init`
- L128-140 `_build_cells`
- L143-154 `_build_items`
- L157-170 `_item_label`
- L173-191 `_refresh_preview`
- L194-196 `_cell_rect`
- L201-209 `_footprint_size`
- L212-216 `_grid_size`
- L219-227 `_item_box`
- L230-236 `_preview_box`
- L241-246 `_clear`
- L250-257 `_on_cell_input`
- L260-261 `_on_cell_entered`
- L264-271 `_on_item_input`

Uses: GridInventory, ItemDefinition, PlacedItem
Used by: Scenes/HUD/InventoryPopup.gd
Loads: —

