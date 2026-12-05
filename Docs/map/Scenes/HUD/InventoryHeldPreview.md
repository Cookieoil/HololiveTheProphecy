<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryHeldPreview.gd` — `class_name InventoryHeldPreview` extends `Control`

`158` lines · [back to the map](../../../CODEBASE_MAP.md)

> The piece a player is carrying, drawn under the pointer instead of only as the faint footprint the grid leaves behind. The footprint says *where* the item would…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L27 `PREVIEW_CELL: float = InventoryGridCanvas.CELL_SIZE` — How big one cell of the carried piece is drawn: a grid cell, exactly, so the carried piece is the item rather than a scaled sketch of it.
- L31 `PREVIEW_ALPHA: float = 0.8` — Faint enough to read the grid through it, solid enough that the player still sees what they hold. At the item's own cell size the piece covers the cells it is a…

State:
- L36 `canvas: InventoryGridCanvas = null` — The canvas the silhouette is built with, so the carried piece wears the same tiles as the grid.
- L40 `_definition: ItemDefinition = null`
- L41 `_rotation: int = 0`
- L42 `_content: Control = null`
- L45 `_pointer: Vector2 = Vector2.ZERO`

Public API:
- L59-72 `show_item(p_canvas: InventoryGridCanvas, definition: ItemDefinition, rotation: int, pointer_position: Vector2) -> void` — Lifts `definition`, turned `rotation`, and hangs it on `pointer`. An empty definition clears the piece instead - the same call a let-go makes.
- L79-84 `rotate(rotation: int) -> void` — Turns the piece already in hand, rebuilding its silhouette so the new footprint is what the player sees - a rotation that only changed a number would be invisib…
- L90-92 `move_to(pointer_position: Vector2) -> void` — Follows the pointer: the piece's own first cell is centred on it, so the cursor sits inside the piece instead of beside it. Pulled back inside the window on a p…
- L98-100 `snap_to(top_left: Vector2) -> void` — Puts the piece's top-left corner exactly on `top_left`, which is where the drop would land. The owner calls this whenever the pointer is over a cell, so the pie…
- L104-110 `clear() -> void` — Drops the piece - the player put the item down, let it go, or the window closed.
- L114-115 `has_item() -> bool` — True while a piece is on screen.
- L119-120 `content_position() -> Vector2` — The top-left corner the piece is drawn at, so tooling can prove it followed the pointer.
- L124-125 `content_size() -> Vector2` — The size of the drawn silhouette, so tooling can prove a turn rebuilt it.

Private:
- L49-52 `_init`
- L129-135 `_build`
- L138-145 `_place`
- L148-149 `_half_cell`
- L152-156 `_clear_children`

Uses: InventoryGridCanvas, ItemDefinition
Used by: GDTest/InventoryPlaytestTest.gd, Scenes/HUD/InventoryPopup.gd
Loads: —

