<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryHeldPreview.gd` — `class_name InventoryHeldPreview` extends `Control`

`131` lines · [back to the map](../../../CODEBASE_MAP.md)

> The piece a player is carrying, drawn under the pointer instead of only as the faint footprint the grid leaves behind. The footprint says *where* the item would…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L19 `POINTER_OFFSET: Vector2 = Vector2(16.0, 12.0)` — Space between the pointer and the piece's top-left corner, in canvas pixels.
- L22 `PREVIEW_CELL: float = 42.0` — How big one cell of the carried piece is drawn. Smaller than a grid cell, so a long item does not cover the cells it is being aimed at.
- L24 `PREVIEW_ALPHA: float = 0.92` — Faint enough to read the grid through, solid enough that the player still sees what they hold.

State:
- L29 `canvas: InventoryGridCanvas = null` — The canvas the silhouette is built with, so the carried piece wears the same tiles as the grid.
- L33 `_definition: ItemDefinition = null`
- L34 `_rotation: int = 0`
- L35 `_content: Control = null`

Public API:
- L49-62 `show_item(p_canvas: InventoryGridCanvas, definition: ItemDefinition, rotation: int, pointer_position: Vector2) -> void` — Lifts `definition`, turned `rotation`, and puts it under `pointer`. An empty definition clears the piece instead - the same call a let-go makes.
- L67-71 `rotate(rotation: int) -> void` — Turns the piece already in hand, rebuilding its silhouette so the new footprint is what the player sees - a rotation that only changed a number would be invisib…
- L76-83 `move_to(pointer_position: Vector2) -> void` — Follows the pointer. The piece hangs off the pointer's right and below it, and is pulled back inside the window on a pointer near an edge rather than hanging ha…
- L87-93 `clear() -> void` — Drops the piece - the player put the item down, let it go, or the window closed.
- L97-98 `has_item() -> bool` — True while a piece is on screen.
- L102-103 `content_position() -> Vector2` — The top-left corner the piece is drawn at, so tooling can prove it followed the pointer.
- L107-108 `content_size() -> Vector2` — The size of the drawn silhouette, so tooling can prove a turn rebuilt it.

Private:
- L39-42 `_init`
- L112-122 `_build`
- L125-129 `_clear_children`

Uses: CardUI, InventoryGridCanvas, ItemDefinition
Used by: Scenes/HUD/InventoryPopup.gd
Loads: —

