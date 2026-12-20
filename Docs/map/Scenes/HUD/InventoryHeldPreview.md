<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryHeldPreview.gd` — `class_name InventoryHeldPreview` extends `Control`

`247` lines · [back to the map](../../../CODEBASE_MAP.md)

> The piece a player is carrying, drawn under the pointer instead of only as the faint footprint the grid leaves behind: the footprint says *where* it would land,…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L19 `PREVIEW_CELL: float = InventoryGridCanvas.CELL_SIZE` — How big one cell of the carried piece is drawn: a grid cell, exactly, so the carried piece is the item rather than a scaled sketch of it.
- L22 `PREVIEW_ALPHA: float = 0.8` — Translucent enough that the grid's green/red landing highlight reads through the carried piece when the pointer lines the two up, solid enough that the piece st…
- L25 `INVALID_TINT: Color = Color(1.0, 0.42, 0.42)` — What the piece is tinted when it cannot land where the pointer is: the refusal is said by both the piece and the red cells of the grid highlight under it.

State:
- L30 `canvas: InventoryGridCanvas = null` — The canvas the silhouette is built with, so the carried piece wears the same tiles as the grid.
- L34 `grab_offset: Vector2 = Vector2.ZERO` — How far from the piece's top-left corner the pointer holds it, in canvas pixels: the offset the piece was lifted from, so it stays where the hand picked it up i…
- L38 `_definition: ItemDefinition = null`
- L39 `_rotation: int = 0`
- L40 `_content: Control = null`
- L41 `_pointer: Vector2 = Vector2.ZERO`
- L42 `_chip_mode: bool = false`
- L43 `_return_tween: Tween = null`
- L44 `_placement_valid: bool = true`

Public API:
- L59-75 `show_item(p_canvas: InventoryGridCanvas, definition: ItemDefinition, rotation: int, pointer_position: Vector2) -> void` — Lifts `definition`, turned `rotation`, and hangs it on `pointer`. An empty definition clears the piece instead - the same call a let-go makes.
- L81-88 `set_chip_mode(active: bool) -> void` — Draws the piece as the stash chip it was lifted from instead of as the grid piece. Calling it with the mode already on screen does nothing, so the owner can ans…
- L92-93 `is_chip_mode() -> bool` — True while the piece is drawn as a stash chip.
- L98-102 `set_placement_valid(valid: bool) -> void` — Says whether the piece could land where it is drawn. A piece that can land wears the item's own colours - what is in the hand is what will be on the board - and…
- L106-107 `placement_valid() -> bool` — True while the piece could land where it is drawn, so tooling can read the answer back.
- L115-121 `rotate(rotation: int) -> void` — Turns the piece already in hand, rebuilding its silhouette so the new footprint is what the player sees - a rotation that only changed a number would be invisib…
- L127-129 `move_to(pointer_position: Vector2) -> void` — Follows the pointer: the piece keeps the offset it was grabbed by, so the cursor sits where the player picked it up instead of pulling the piece's corner under…
- L136-146 `return_to(target: Vector2, duration: float, on_arrived: Callable = Callable()) -> void` — Sends the piece home to `target`, the top-left corner of the chip it was lifted from. A stashed item let go over the tray has not moved, so the piece travels ba…
- L150-157 `clear() -> void` — Drops the piece - the player put the item down, let it go, or the window closed.
- L161-162 `has_item() -> bool` — True while a piece is on screen.
- L166-167 `content_position() -> Vector2` — The top-left corner the piece is drawn at, so tooling can prove it followed the pointer.
- L171-172 `content_size() -> Vector2` — The size of the drawn silhouette, so tooling can prove a turn rebuilt it.

Private:
- L48-52 `_init`
- L176-186 `_build`
- L189-194 `_make_content`
- L197-204 `_place`
- L207-210 `_centre_offset`
- L213-214 `_cell_size`
- L217-218 `_half_cell`
- L221-224 `_tint`
- L227-230 `_kill_return`
- L233-237 `_clear_children`
- L241-245 `_on_return_finished`

Uses: InventoryGridCanvas, InventoryItemVisuals, ItemDefinition
Used by: GDTest/InventoryWindowPlaytestTest.gd, Scenes/HUD/InventoryPopup.gd
Loads: —

