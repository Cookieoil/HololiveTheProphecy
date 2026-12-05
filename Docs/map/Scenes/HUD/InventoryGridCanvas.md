<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryGridCanvas.gd` — `class_name InventoryGridCanvas` extends `Control`

`358` lines · [back to the map](../../../CODEBASE_MAP.md)

> The drawn half of the shared inventory: one cell per grid square, one tile per occupied cell of every placed item, and a green/red preview of where the item in…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Signals:
- L18 `cell_pressed(cell: Vector2i)` — A cell was clicked. The window decides whether that places the item in hand.
- L20 `cell_hovered(cell: Vector2i)` — The pointer entered a cell, so the window can preview the item in hand there.
- L22 `item_pressed(instance_id: int)` — A placed item was clicked, so the window can pick it up.
- L24 `item_alt_pressed(instance_id: int)` — A placed item was right-clicked, so the window can hand it back to the stash.
- L26 `item_hovered(instance_id: int)` — The pointer entered one of a placed item's tiles, so the window can describe it.
- L28 `rotate_requested` — The pointer was over the grid and asked for a rotation.

Constants:
- L32 `CELL_SIZE: float = 56.0`
- L33 `CELL_GAP: float = 3.0`
- L36 `CELL_BG: Color = Color(0.095, 0.115, 0.150, 1.0)` — A cell is its own tile one step above the well behind the grid, so an empty bag reads as a grid of slots rather than as one dark void with items floating on it.
- L37 `CELL_BORDER: Color = Color(0.25, 0.31, 0.40, 1.0)`
- L38 `CELL_BORDER_WIDTH: int = 1`
- L39 `CELL_CORNER_RADIUS: int = 3`
- L40 `COMPONENT_BG: Color = Color(0.14, 0.20, 0.27, 1.0)`
- L41 `FINISHED_BG: Color = Color(0.26, 0.18, 0.33, 1.0)`
- L42 `ITEM_BORDER: Color = Color(0.45, 0.78, 0.95, 0.75)`
- L43 `ITEM_TEXT: Color = Color(0.86, 0.92, 0.98)`
- L44 `PREVIEW_OK: Color = Color(0.30, 0.80, 0.45, 0.55)`
- L45 `PREVIEW_BAD: Color = Color(0.88, 0.28, 0.28, 0.55)`
- L46 `LABEL_FONT_SIZE: int = 9`
- L47 `TILE_BORDER_WIDTH: int = 2`
- L48 `TILE_CORNER_RADIUS: int = 3`
- L51 `HELD_ALPHA: float = 0.22` — What an item in hand is drawn at: faint enough to read the grid through it, solid enough that the player still sees what they picked up and which way it will la…
- L52 `TILE_PREFIX: String = "Tile_"`

State:
- L57 `inventory: GridInventory = null` — The bag this canvas draws. Never written here.
- L59 `definitions: Dictionary = {}` — Item id -> ItemDefinition, for the names and the tiers the panels wear.
- L61 `preview_item_id: String = ""` — The item in the player's hand and how it is turned, or an empty id for none.
- L62 `preview_rotation: int = 0`
- L64 `preview_ignore_id: int = -1` — The instance the preview is allowed to overlap - the one being moved - or -1 for a new item.
- L68 `_cells: Control`
- L69 `_items: Control`
- L70 `_preview: Control`
- L71 `_hover_cell: Vector2i = Vector2i(-1, -1)`

Public API:
- L90-93 `setup(p_inventory: GridInventory, p_definitions: Dictionary) -> void` — Binds the bag to draw and rebuilds every cell and item panel.
- L97-107 `rebuild() -> void` — Redraws the cells, the placed items and the preview from the bag as it stands.
- L112-116 `set_preview(item_id: String, rotation: int, cell: Vector2i) -> void` — Shows where `item_id`, turned `rotation`, would land if it were dropped on `cell`. An empty id clears the preview.
- L120-124 `clear_preview() -> void` — Drops the preview - the player put the item down or let it go.
- L128-131 `cell_control(cell: Vector2i) -> Control` — The cell control at `cell`, so a test can drive it with a real pointer event.
- L136-147 `item_control(instance_id: int) -> Control` — One tile of the item `instance_id`, so a test can click it where a player would. The first occupied cell is always returned, so a click aimed at it can never la…

Private:
- L75-85 `_init`
- L154-167 `_build_cells`
- L170-176 `_cell_box`
- L179-181 `_build_items`
- L187-202 `_item_node`
- L205-228 `_item_tile`
- L231-246 `_item_label`
- L249-267 `_refresh_preview`
- L270-272 `_cell_rect`
- L277-285 `_footprint_size`
- L288-292 `_grid_size`
- L297-308 `_item_box`
- L311-317 `_preview_box`
- L322-327 `_clear`
- L331-338 `_on_cell_input`
- L341-342 `_on_cell_entered`
- L345-346 `_on_item_entered`
- L349-356 `_on_item_input`

Uses: GridInventory, ItemDefinition, PlacedItem
Used by: Scenes/HUD/InventoryItemVisuals.gd, Scenes/HUD/InventoryPopup.gd
Loads: —

