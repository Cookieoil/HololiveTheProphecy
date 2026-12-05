<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryGridCanvas.gd` — `class_name InventoryGridCanvas` extends `Control`

`340` lines · [back to the map](../../../CODEBASE_MAP.md)

> The drawn half of the shared bag: one cell per grid square, one tile per occupied cell of every placed item, and a green/red preview of where the item in hand w…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L17 `cell_pressed(cell: Vector2i)` — A cell was clicked. The window decides whether that places the item in hand.
- L19 `cell_hovered(cell: Vector2i)` — The pointer entered a cell, so the window can preview the item in hand there.
- L21 `item_pressed(instance_id: int)` — A placed item was clicked, so the window can pick it up.
- L23 `item_alt_pressed(instance_id: int)` — A placed item was right-clicked, so the window can hand it back to the stash.
- L25 `item_hovered(instance_id: int)` — The pointer entered one of a placed item's tiles, so the window can describe it.
- L27 `rotate_requested` — The pointer was over the grid and asked for a rotation.

Constants:
- L31 `CELL_SIZE: float = 56.0`
- L32 `CELL_GAP: float = 3.0`
- L33 `CELL_BG: Color = Color(0.055, 0.065, 0.085, 1.0)`
- L34 `CELL_BORDER: Color = Color(0.20, 0.25, 0.32, 1.0)`
- L35 `COMPONENT_BG: Color = Color(0.14, 0.20, 0.27, 1.0)`
- L36 `FINISHED_BG: Color = Color(0.26, 0.18, 0.33, 1.0)`
- L37 `ITEM_BORDER: Color = Color(0.45, 0.78, 0.95, 0.75)`
- L38 `ITEM_TEXT: Color = Color(0.86, 0.92, 0.98)`
- L39 `PREVIEW_OK: Color = Color(0.30, 0.80, 0.45, 0.55)`
- L40 `PREVIEW_BAD: Color = Color(0.88, 0.28, 0.28, 0.55)`
- L41 `LABEL_FONT_SIZE: int = 9`
- L42 `TILE_BORDER_WIDTH: int = 2`
- L43 `TILE_CORNER_RADIUS: int = 3`
- L46 `HELD_ALPHA: float = 0.22` — What an item in hand is drawn at: faint enough to read the grid through it, solid enough that the player still sees what they picked up and which way it will la…
- L47 `TILE_PREFIX: String = "Tile_"`

State:
- L52 `inventory: GridInventory = null` — The bag this canvas draws. Never written here.
- L54 `definitions: Dictionary = {}` — Item id -> ItemDefinition, for the names and the tiers the panels wear.
- L56 `preview_item_id: String = ""` — The item in the player's hand and how it is turned, or an empty id for none.
- L57 `preview_rotation: int = 0`
- L59 `preview_ignore_id: int = -1` — The instance the preview is allowed to overlap - the one being moved - or -1 for a new item.
- L63 `_cells: Control`
- L64 `_items: Control`
- L65 `_preview: Control`
- L66 `_hover_cell: Vector2i = Vector2i(-1, -1)`

Public API:
- L85-88 `setup(p_inventory: GridInventory, p_definitions: Dictionary) -> void` — Binds the bag to draw and rebuilds every cell and item panel.
- L92-102 `rebuild() -> void` — Redraws the cells, the placed items and the preview from the bag as it stands.
- L107-111 `set_preview(item_id: String, rotation: int, cell: Vector2i) -> void` — Shows where `item_id`, turned `rotation`, would land if it were dropped on `cell`. An empty id clears the preview.
- L115-119 `clear_preview() -> void` — Drops the preview - the player put the item down or let it go.
- L123-126 `cell_control(cell: Vector2i) -> Control` — The cell control at `cell`, so a test can drive it with a real pointer event.
- L131-142 `item_control(instance_id: int) -> Control` — One tile of the item `instance_id`, so a test can click it where a player would. The first occupied cell is always returned, so a click aimed at it can never la…

Private:
- L70-80 `_init`
- L146-158 `_build_cells`
- L161-163 `_build_items`
- L169-184 `_item_node`
- L187-210 `_item_tile`
- L213-228 `_item_label`
- L231-249 `_refresh_preview`
- L252-254 `_cell_rect`
- L259-267 `_footprint_size`
- L270-274 `_grid_size`
- L279-290 `_item_box`
- L293-299 `_preview_box`
- L304-309 `_clear`
- L313-320 `_on_cell_input`
- L323-324 `_on_cell_entered`
- L327-328 `_on_item_entered`
- L331-338 `_on_item_input`

Uses: GridInventory, ItemDefinition, PlacedItem
Used by: Scenes/HUD/InventoryItemVisuals.gd, Scenes/HUD/InventoryPopup.gd
Loads: —

