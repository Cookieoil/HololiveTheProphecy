<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryGridCanvas.gd` — `class_name InventoryGridCanvas` extends `Control`

`440` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L34 `CELL_SIZE: float = 56.0` — The bag is the window's subject, so its squares are the largest thing on screen: an 8x8 grid at this size fills the bag column, which is what leaves the panels…
- L35 `CELL_GAP: float = 3.0`
- L38 `CELL_BG: Color = Color(0.095, 0.115, 0.150, 1.0)` — A cell is its own tile one step above the well behind the grid, so an empty bag reads as a grid of slots rather than as one dark void with items floating on it.
- L39 `CELL_BORDER: Color = Color(0.25, 0.31, 0.40, 1.0)`
- L40 `CELL_BORDER_WIDTH: int = 1`
- L43 `CELL_CORNER_RADIUS: int = 0` — Slots and the pieces that fill them are square: a rounded corner on a cell that has to butt up against its neighbour reads as a gap the packing rules do not hav…
- L44 `COMPONENT_BG: Color = Color(0.14, 0.20, 0.27, 1.0)`
- L45 `FINISHED_BG: Color = Color(0.26, 0.18, 0.33, 1.0)`
- L46 `ITEM_BORDER: Color = Color(0.45, 0.78, 0.95, 0.75)`
- L47 `PREVIEW_OK: Color = Color(0.30, 0.80, 0.45, 0.55)`
- L48 `PREVIEW_BAD: Color = Color(0.88, 0.28, 0.28, 0.55)`
- L49 `TILE_BORDER_WIDTH: int = 2`
- L50 `TILE_CORNER_RADIUS: int = 0`
- L53 `HELD_ALPHA: float = 0.22` — What an item in hand is drawn at: faint enough to read the grid through it, solid enough that the player still sees what they picked up and which way it will la…
- L54 `TILE_PREFIX: String = "Tile_"`
- L58 `PIP_SIZE: float = 6.0` — The pip an item wears per filled stone slot: small enough to sit in the silhouette's corner without hiding the shape, big enough to count at a glance. The prima…
- L59 `PIP_MARGIN: float = 3.0`
- L60 `PIP_GAP: int = 2`
- L61 `PIP_PRIMARY_BORDER: Color = Color(0.85, 0.92, 1.0, 1.0)`

State:
- L66 `inventory: GridInventory = null` — The bag this canvas draws. Never written here.
- L68 `definitions: Dictionary = {}` — Item id -> ItemDefinition, for the names and the tiers the panels wear.
- L70 `preview_item_id: String = ""` — The item in the player's hand and how it is turned, or an empty id for none.
- L71 `preview_rotation: int = 0`
- L73 `preview_ignore_id: int = -1` — The instance the preview is allowed to overlap - the one being moved - or -1 for a new item.
- L75 `_preview_valid: bool = true`
- L79 `_cells: Control`
- L80 `_items: Control`
- L81 `_preview: Control`
- L82 `_hover_cell: Vector2i = Vector2i(-1, -1)`

Public API:
- L101-104 `setup(p_inventory: GridInventory, p_definitions: Dictionary) -> void` — Binds the bag to draw and rebuilds every cell and item panel.
- L114-138 `build_silhouette(definition: ItemDefinition, rotation: int, cell_size: float, alpha: float) -> Control` — The silhouette of `definition`, turned `rotation`, as a free-standing control: one tile per occupied cell with the seams inside the shape filled in. The grid us…
- L142-152 `rebuild() -> void` — Redraws the cells, the placed items and the preview from the bag as it stands.
- L157-161 `set_preview(item_id: String, rotation: int, cell: Vector2i) -> void` — Shows where `item_id`, turned `rotation`, would land if it were dropped on `cell`. An empty id clears the preview.
- L165-170 `clear_preview() -> void` — Drops the preview - the player put the item down or let it go.
- L175-176 `preview_fits() -> bool` — Whether the item in hand could land where the last preview put it. True while nothing is previewed, so a piece held over the panels is never painted as a refusa…
- L180-183 `cell_control(cell: Vector2i) -> Control` — The cell control at `cell`, so a test can drive it with a real pointer event.
- L188-199 `item_control(instance_id: int) -> Control` — One tile of the item `instance_id`, so a test can click it where a player would. The first occupied cell is always returned, so a click aimed at it can never la…

Private:
- L86-96 `_init`
- L206-219 `_build_cells`
- L222-228 `_cell_box`
- L231-233 `_build_items`
- L239-254 `_item_node`
- L257-280 `_item_tile`
- L286-310 `_socket_pips`
- L313-322 `_pip_box`
- L325-345 `_refresh_preview`
- L348-350 `_cell_rect`
- L355-356 `_footprint_size`
- L359-367 `_footprint_of`
- L370-374 `_grid_size`
- L379-390 `_item_box`
- L393-399 `_preview_box`
- L404-409 `_clear`
- L413-420 `_on_cell_input`
- L423-424 `_on_cell_entered`
- L427-428 `_on_item_entered`
- L431-438 `_on_item_input`

Uses: GridInventory, ItemDefinition, PlacedItem
Used by: GDTest/InventoryPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, Scenes/HUD/InventoryHeldPreview.gd, Scenes/HUD/InventoryInspector.gd, Scenes/HUD/InventoryItemVisuals.gd, Scenes/HUD/InventoryPopup.gd
Loads: —

