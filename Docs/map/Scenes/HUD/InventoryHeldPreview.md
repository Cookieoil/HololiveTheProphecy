<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryHeldPreview.gd` — `class_name InventoryHeldPreview` extends `Control`

`137` lines · [back to the map](../../../CODEBASE_MAP.md)

> The piece a player is carrying, drawn under the pointer instead of only as the faint footprint the grid leaves behind. The footprint says *where* the item would…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L20 `POINTER_OFFSET: Vector2 = Vector2(16.0, 12.0)` — Space between the pointer and the piece's top-left corner, in canvas pixels.
- L23 `PREVIEW_CELL: float = InventoryGridCanvas.CELL_SIZE` — How big one cell of the carried piece is drawn: a grid cell, exactly, so the carried piece is the item rather than a scaled sketch of it.
- L27 `PREVIEW_ALPHA: float = 0.8` — Faint enough to read the grid through it, solid enough that the player still sees what they hold. At the item's own cell size the piece covers the cells it is a…

State:
- L32 `canvas: InventoryGridCanvas = null` — The canvas the silhouette is built with, so the carried piece wears the same tiles as the grid.
- L36 `_definition: ItemDefinition = null`
- L37 `_rotation: int = 0`
- L38 `_content: Control = null`
- L41 `_pointer: Vector2 = Vector2.ZERO`

Public API:
- L55-68 `show_item(p_canvas: InventoryGridCanvas, definition: ItemDefinition, rotation: int, pointer_position: Vector2) -> void` — Lifts `definition`, turned `rotation`, and puts it under `pointer`. An empty definition clears the piece instead - the same call a let-go makes.
- L75-80 `rotate(rotation: int) -> void` — Turns the piece already in hand, rebuilding its silhouette so the new footprint is what the player sees - a rotation that only changed a number would be invisib…
- L85-93 `move_to(pointer_position: Vector2) -> void` — Follows the pointer. The piece hangs off the pointer's right and below it, and is pulled back inside the window on a pointer near an edge rather than hanging ha…
- L97-103 `clear() -> void` — Drops the piece - the player put the item down, let it go, or the window closed.
- L107-108 `has_item() -> bool` — True while a piece is on screen.
- L112-113 `content_position() -> Vector2` — The top-left corner the piece is drawn at, so tooling can prove it followed the pointer.
- L117-118 `content_size() -> Vector2` — The size of the drawn silhouette, so tooling can prove a turn rebuilt it.

Private:
- L45-48 `_init`
- L122-128 `_build`
- L131-135 `_clear_children`

Uses: InventoryGridCanvas, ItemDefinition
Used by: GDTest/InventoryPlaytestTest.gd, Scenes/HUD/InventoryPopup.gd
Loads: —

