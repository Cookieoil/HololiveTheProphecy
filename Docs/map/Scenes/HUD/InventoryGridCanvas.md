<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryGridCanvas.gd` — `class_name InventoryGridCanvas` extends `Control`

`568` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L35 `CELL_SIZE: float = 48.0` — The bag is the window's subject, so its squares are the largest thing on screen: the widest cell the 1000-wide window fits beside the 440-wide detail column, an…
- L36 `CELL_GAP: float = 3.0`
- L39 `CELL_BG: Color = Color(0.095, 0.115, 0.150, 1.0)` — A cell is its own tile one step above the well behind the grid, so an empty bag reads as a grid of slots rather than as one dark void with items floating on it.
- L40 `CELL_BORDER: Color = Color(0.25, 0.31, 0.40, 1.0)`
- L41 `CELL_BORDER_WIDTH: int = 1`
- L44 `CELL_CORNER_RADIUS: int = 0` — Slots and the pieces that fill them are square: a rounded corner on a cell that has to butt up against its neighbour reads as a gap the packing rules do not hav…
- L45 `COMPONENT_BG: Color = Color(0.14, 0.20, 0.27, 1.0)`
- L46 `FINISHED_BG: Color = Color(0.26, 0.18, 0.33, 1.0)`
- L50 `STONE_BG: Color = Color(0.36, 0.27, 0.10, 1.0)` — A stone's own tone. It is not a component and not a built item: it is the one piece whose home is another item's slot, so it has to be told apart from both at a…
- L51 `STONE_BORDER: Color = Color(0.96, 0.78, 0.34, 0.85)`
- L52 `ITEM_BORDER: Color = Color(0.45, 0.78, 0.95, 0.75)`
- L55 `PREVIEW_OK: Color = Color(0.25, 0.92, 0.50, 0.85)` — The highlight that marks the cells the piece in hand would fill: bright enough to read around the solid piece that hangs over it, and only drawn for cells insid…
- L56 `PREVIEW_BAD: Color = Color(0.94, 0.26, 0.26, 0.85)`
- L57 `PREVIEW_BORDER_WIDTH: int = 2`
- L58 `TILE_BORDER_WIDTH: int = 2`
- L59 `TILE_CORNER_RADIUS: int = 0`
- L61 `LOCK_BORDER_COLOR: Color = InventoryChrome.LOCK_ACCENT` — The outline the item the viewer is holding wears: the same accent the locked panel frames.
- L62 `LOCK_BORDER_WIDTH: int = 3`
- L65 `HELD_ALPHA: float = 0.22` — What an item in hand is drawn at: faint enough to read the grid through it, solid enough that the player still sees what they picked up and which way it will la…
- L66 `TILE_PREFIX: String = "Tile_"`
- L70 `PIP_SIZE: float = 6.0` — The pip an item wears per filled stone slot: small enough to sit in the silhouette's corner without hiding the shape, big enough to count at a glance. The prima…
- L71 `PIP_MARGIN: float = 3.0`
- L72 `PIP_GAP: int = 2`
- L73 `PIP_PRIMARY_BORDER: Color = Color(0.85, 0.92, 1.0, 1.0)`

State:
- L78 `inventory: GridInventory = null` — The bag this canvas draws. Never written here.
- L80 `definitions: Dictionary = {}` — Item id -> ItemDefinition, for the names and the tiers the panels wear.
- L82 `preview_item_id: String = ""` — The item in the player's hand and how it is turned, or an empty id for none.
- L83 `preview_rotation: int = 0`
- L85 `preview_ignore_id: int = -1` — The instance the preview is allowed to overlap - the one being moved - or -1 for a new item.
- L88 `preview_force_valid: bool = false` — Draws the preview as a valid landing where the bag cannot hold the piece: a stone over a socket it can fill is a real drop. The window decides it; the canvas ne…
- L89 `_preview_valid: bool = true`
- L91 `locked_instance_id: int = 0` — The instance the item viewer is holding, so its tiles wear the lock accent - or 0 for none.
- L93 `cell_size: float = CELL_SIZE` — How big one cell is drawn: `CELL_SIZE` unless the window shrank it to fit the viewport.
- L96 `tooltip_guard: Callable = Callable()` — Answers `(item_id, instance_id)` true when the window already describes the item, so the floating hover card stays shut instead of repeating the item viewer.
- L100 `_cells: Control`
- L101 `_items: Control`
- L102 `_preview: Control`
- L103 `_hover_cell: Vector2i = Vector2i(-1, -1)`

Public API:
- L122-125 `setup(p_inventory: GridInventory, p_definitions: Dictionary) -> void` — Binds the bag to draw and rebuilds every cell and item panel.
- L129-134 `set_cell_size(p_cell_size: float) -> void` — Resizes every cell so the bag fits a smaller viewport, rebuilding the drawn grid once it moved.
- L138-139 `local_point(point: Vector2) -> Vector2` — `point` (in the viewport's canvas space) in this canvas's own pixels.
- L144-151 `cell_at(point: Vector2) -> Vector2i` — The cell a canvas-local `point` sits in, or (-1, -1) outside the bag's grid. A point in the gap between two cells belongs to the cell before it, so a drag never…
- L157-162 `origin_at(point: Vector2, grab_offset: Vector2) -> Vector2i` — The origin cell a piece grabbed at `grab_offset` (canvas-local pixels from its top-left corner) lands on when the pointer is at `point`. Not clamped to the grid…
- L168-176 `grab_offset_for(instance: PlacedItem, point: Vector2) -> Vector2` — The offset from `instance`'s footprint top-left corner to `point` (canvas-local pixels), so a piece lifted off the grid stays under the hand that picked it up i…
- L183-191 `static fill_of(definition: ItemDefinition) -> Color` — The fill an item's own cells are drawn with: the finished tone for a built item, the warm stone tone for a socketable one, the component tone otherwise. Every s…
- L196-199 `static border_of(definition: ItemDefinition) -> Color` — The outline an item's cells wear: gold on a stone, so a piece whose home is another item's slot reads as one even where the fill is a single small square.
- L209-231 `build_silhouette(definition: ItemDefinition, p_rotation: int, p_cell_size: float, alpha: float) -> Control` — The silhouette of `definition`, turned `p_rotation`, as a free-standing control: one tile per occupied cell with the seams inside the shape filled in. The grid…
- L235-245 `rebuild() -> void` — Redraws the cells, the placed items and the preview from the bag as it stands.
- L250-254 `set_preview(item_id: String, p_rotation: int, cell: Vector2i) -> void` — Shows where `item_id`, turned `p_rotation`, would land if it were dropped on `cell`. An empty id clears the preview.
- L258-264 `clear_preview() -> void` — Drops the preview - the player put the item down or let it go.
- L269-270 `preview_fits() -> bool` — Whether the item in hand could land where the last preview put it. True while nothing is previewed, so a piece held over the panels is never painted as a refusa…
- L274-277 `cell_control(cell: Vector2i) -> Control` — The cell control at `cell`, so a test can drive it with a real pointer event.
- L282-293 `item_control(instance_id: int) -> Control` — One tile of the item `instance_id`, so a test can click it where a player would. The first occupied cell is always returned, so a click aimed at it can never la…

Private:
- L107-117 `_init`
- L297-310 `_build_cells`
- L313-319 `_cell_box`
- L322-324 `_build_items`
- L327-348 `_item_node`
- L351-369 `_item_tile`
- L372-405 `_socket_pips`
- L409-414 `_pip_corner`
- L418-420 `_pip_size`
- L424-425 `_pip_width`
- L429-436 `_pip_box`
- L439-444 `_tooltip_content`
- L447-471 `_refresh_preview`
- L474-476 `_cell_rect`
- L479-480 `_footprint_size`
- L483-491 `_footprint_of`
- L494-498 `_grid_size`
- L501-505 `_fill_box`
- L509-520 `_outline_of`
- L523-529 `_preview_box`
- L532-537 `_clear`
- L541-548 `_on_cell_input`
- L551-552 `_on_cell_entered`
- L555-556 `_on_item_entered`
- L559-566 `_on_item_input`

Uses: GridInventory, HudTooltipOverlay, InventoryChrome, InventoryTooltipBuilder, ItemDefinition, ItemShapeIcon, PlacedItem, StoneEffect
Used by: GDTest/InventoryDragPlaytestTest.gd, GDTest/InventoryGuardPlaytestTest.gd, GDTest/InventoryPlaytestTest.gd, GDTest/InventoryScreenFitTest.gd, GDTest/InventoryViewportPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, GDTest/ItemShapeIconTest.gd, Scenes/HUD/InventoryBodyView.gd, Scenes/HUD/InventoryHeldPreview.gd, Scenes/HUD/InventoryInspector.gd, Scenes/HUD/InventoryItemVisuals.gd, Scenes/HUD/InventoryPopup.gd, Scenes/HUD/InventoryScreenFit.gd, Scenes/HUD/InventoryTooltipBuilder.gd
Loads: —

