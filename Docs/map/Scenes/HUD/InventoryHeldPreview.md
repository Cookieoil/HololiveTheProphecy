<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryHeldPreview.gd` — `class_name InventoryHeldPreview` extends `Control`

`258` lines · [back to the map](../../../CODEBASE_MAP.md)

> The piece a player is carrying, drawn under the pointer instead of only as the faint footprint the grid leaves behind. The footprint says *where* the item would…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L31 `PREVIEW_CELL: float = InventoryGridCanvas.CELL_SIZE` — How big one cell of the carried piece is drawn: a grid cell, exactly, so the carried piece is the item rather than a scaled sketch of it.
- L35 `PREVIEW_ALPHA: float = 1.0` — Solid. A piece being carried is the item itself, so the cells underneath it are the cells it is about to fill, not a grid to be read through it: at anything sho…
- L38 `INVALID_TINT: Color = Color(1.0, 0.42, 0.42)` — What the piece is tinted when it cannot land where the pointer is. The ghost under an opaque piece is covered by it, so the refusal has to be said by the piece…

State:
- L43 `canvas: InventoryGridCanvas = null` — The canvas the silhouette is built with, so the carried piece wears the same tiles as the grid.
- L47 `_definition: ItemDefinition = null`
- L48 `_rotation: int = 0`
- L49 `_content: Control = null`
- L52 `_pointer: Vector2 = Vector2.ZERO`
- L55 `_chip_mode: bool = false`
- L56 `_return_tween: Tween = null`
- L58 `_placement_valid: bool = true`

Public API:
- L72-85 `show_item(p_canvas: InventoryGridCanvas, definition: ItemDefinition, rotation: int, pointer_position: Vector2) -> void` — Lifts `definition`, turned `rotation`, and hangs it on `pointer`. An empty definition clears the piece instead - the same call a let-go makes.
- L91-98 `set_chip_mode(active: bool) -> void` — Draws the piece as the stash chip it was lifted from instead of as the grid piece. Calling it with the mode already on screen does nothing, so the owner can ans…
- L102-103 `is_chip_mode() -> bool` — True while the piece is drawn as a stash chip.
- L109-113 `set_placement_valid(valid: bool) -> void` — Says whether the piece could land where it is drawn. A piece that can land wears the item's own colours - what is in the hand is what will be on the board - and…
- L117-118 `placement_valid() -> bool` — True while the piece could land where it is drawn, so tooling can read the answer back.
- L125-130 `rotate(rotation: int) -> void` — Turns the piece already in hand, rebuilding its silhouette so the new footprint is what the player sees - a rotation that only changed a number would be invisib…
- L136-138 `move_to(pointer_position: Vector2) -> void` — Follows the pointer: the piece's own first cell is centred on it, so the cursor sits inside the piece instead of beside it. Pulled back inside the window on a p…
- L144-146 `snap_to(top_left: Vector2) -> void` — Puts the piece's top-left corner exactly on `top_left`, which is where the drop would land. The owner calls this whenever the pointer is over a cell, so the pie…
- L152-160 `return_to(target: Vector2, duration: float, on_arrived: Callable = Callable()) -> void` — Sends the piece home to `target`, the top-left corner of the chip it was lifted from. A stashed item let go over the tray has not moved, so the piece travels ba…
- L164-170 `clear() -> void` — Drops the piece - the player put the item down, let it go, or the window closed.
- L174-175 `has_item() -> bool` — True while a piece is on screen.
- L179-180 `content_position() -> Vector2` — The top-left corner the piece is drawn at, so tooling can prove it followed the pointer.
- L184-185 `content_size() -> Vector2` — The size of the drawn silhouette, so tooling can prove a turn rebuilt it.

Private:
- L62-65 `_init`
- L189-201 `_build`
- L204-209 `_make_content`
- L212-219 `_place`
- L222-225 `_centre_offset`
- L228-229 `_half_cell`
- L232-235 `_tint`
- L238-241 `_kill_return`
- L244-248 `_clear_children`
- L252-256 `_on_return_finished`

Uses: InventoryGridCanvas, InventoryItemVisuals, ItemDefinition
Used by: GDTest/InventoryPlaytestTest.gd, Scenes/HUD/InventoryPopup.gd
Loads: —

