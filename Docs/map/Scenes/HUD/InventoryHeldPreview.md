<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryHeldPreview.gd` — `class_name InventoryHeldPreview` extends `Control`

`230` lines · [back to the map](../../../CODEBASE_MAP.md)

> The piece a player is carrying, drawn under the pointer instead of only as the faint footprint the grid leaves behind. The footprint says *where* the item would…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L31 `PREVIEW_CELL: float = InventoryGridCanvas.CELL_SIZE` — How big one cell of the carried piece is drawn: a grid cell, exactly, so the carried piece is the item rather than a scaled sketch of it.
- L35 `PREVIEW_ALPHA: float = 0.8` — Faint enough to read the grid through it, solid enough that the player still sees what they hold. At the item's own cell size the piece covers the cells it is a…

State:
- L40 `canvas: InventoryGridCanvas = null` — The canvas the silhouette is built with, so the carried piece wears the same tiles as the grid.
- L44 `_definition: ItemDefinition = null`
- L45 `_rotation: int = 0`
- L46 `_content: Control = null`
- L49 `_pointer: Vector2 = Vector2.ZERO`
- L52 `_chip_mode: bool = false`
- L53 `_return_tween: Tween = null`

Public API:
- L67-80 `show_item(p_canvas: InventoryGridCanvas, definition: ItemDefinition, rotation: int, pointer_position: Vector2) -> void` — Lifts `definition`, turned `rotation`, and hangs it on `pointer`. An empty definition clears the piece instead - the same call a let-go makes.
- L86-93 `set_chip_mode(active: bool) -> void` — Draws the piece as the stash chip it was lifted from instead of as the grid piece. Calling it with the mode already on screen does nothing, so the owner can ans…
- L97-98 `is_chip_mode() -> bool` — True while the piece is drawn as a stash chip.
- L105-110 `rotate(rotation: int) -> void` — Turns the piece already in hand, rebuilding its silhouette so the new footprint is what the player sees - a rotation that only changed a number would be invisib…
- L116-118 `move_to(pointer_position: Vector2) -> void` — Follows the pointer: the piece's own first cell is centred on it, so the cursor sits inside the piece instead of beside it. Pulled back inside the window on a p…
- L124-126 `snap_to(top_left: Vector2) -> void` — Puts the piece's top-left corner exactly on `top_left`, which is where the drop would land. The owner calls this whenever the pointer is over a cell, so the pie…
- L132-140 `return_to(target: Vector2, duration: float, on_arrived: Callable = Callable()) -> void` — Sends the piece home to `target`, the top-left corner of the chip it was lifted from. A stashed item let go over the tray has not moved, so the piece travels ba…
- L144-149 `clear() -> void` — Drops the piece - the player put the item down, let it go, or the window closed.
- L153-154 `has_item() -> bool` — True while a piece is on screen.
- L158-159 `content_position() -> Vector2` — The top-left corner the piece is drawn at, so tooling can prove it followed the pointer.
- L163-164 `content_size() -> Vector2` — The size of the drawn silhouette, so tooling can prove a turn rebuilt it.

Private:
- L57-60 `_init`
- L168-179 `_build`
- L182-187 `_make_content`
- L190-197 `_place`
- L200-203 `_centre_offset`
- L206-207 `_half_cell`
- L210-213 `_kill_return`
- L216-220 `_clear_children`
- L224-228 `_on_return_finished`

Uses: InventoryGridCanvas, InventoryItemVisuals, ItemDefinition
Used by: GDTest/InventoryPlaytestTest.gd, Scenes/HUD/InventoryPopup.gd
Loads: —

