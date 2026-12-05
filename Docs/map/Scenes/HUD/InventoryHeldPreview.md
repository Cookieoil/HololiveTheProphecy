<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryHeldPreview.gd` — `class_name InventoryHeldPreview` extends `Control`

`318` lines · [back to the map](../../../CODEBASE_MAP.md)

> The piece a player is carrying, drawn under the pointer instead of only as the faint footprint the grid leaves behind. The footprint says *where* the item would…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L36 `PREVIEW_CELL: float = InventoryGridCanvas.CELL_SIZE` — How big one cell of the carried piece is drawn: a grid cell, exactly, so the carried piece is the item rather than a scaled sketch of it.
- L40 `PREVIEW_ALPHA: float = 1.0` — Solid. A piece being carried is the item itself, so the cells underneath it are the cells it is about to fill, not a grid to be read through it: at anything sho…
- L43 `INVALID_TINT: Color = Color(1.0, 0.42, 0.42)` — What the piece is tinted when it cannot land where the pointer is. The ghost under an opaque piece is covered by it, so the refusal has to be said by the piece…
- L48 `FOLLOW_TIME: float = 0.08` — How long the piece takes to reach the spot it is heading for, in seconds. The pointer arrives in jumps - a cell at a time over the grid, a few pixels at a time…

State:
- L53 `canvas: InventoryGridCanvas = null` — The canvas the silhouette is built with, so the carried piece wears the same tiles as the grid.
- L57 `_definition: ItemDefinition = null`
- L58 `_rotation: int = 0`
- L59 `_content: Control = null`
- L62 `_pointer: Vector2 = Vector2.ZERO`
- L65 `_chip_mode: bool = false`
- L66 `_return_tween: Tween = null`
- L70 `_follow_tween: Tween = null`
- L73 `_target: Vector2 = Vector2(-1.0, -1.0)`
- L75 `_placement_valid: bool = true`

Public API:
- L89-105 `show_item(p_canvas: InventoryGridCanvas, definition: ItemDefinition, rotation: int, pointer_position: Vector2) -> void` — Lifts `definition`, turned `rotation`, and hangs it on `pointer`. An empty definition clears the piece instead - the same call a let-go makes.
- L111-120 `set_chip_mode(active: bool) -> void` — Draws the piece as the stash chip it was lifted from instead of as the grid piece. Calling it with the mode already on screen does nothing, so the owner can ans…
- L124-125 `is_chip_mode() -> bool` — True while the piece is drawn as a stash chip.
- L131-135 `set_placement_valid(valid: bool) -> void` — Says whether the piece could land where it is drawn. A piece that can land wears the item's own colours - what is in the hand is what will be on the board - and…
- L139-140 `placement_valid() -> bool` — True while the piece could land where it is drawn, so tooling can read the answer back.
- L147-153 `rotate(rotation: int) -> void` — Turns the piece already in hand, rebuilding its silhouette so the new footprint is what the player sees - a rotation that only changed a number would be invisib…
- L159-161 `move_to(pointer_position: Vector2) -> void` — Follows the pointer: the piece's own first cell is centred on it, so the cursor sits inside the piece instead of beside it. Pulled back inside the window on a p…
- L167-169 `snap_to(top_left: Vector2) -> void` — Puts the piece's top-left corner exactly on `top_left`, which is where the drop would land. The owner calls this whenever the pointer is over a cell, so the pie…
- L176-187 `return_to(target: Vector2, duration: float, on_arrived: Callable = Callable()) -> void` — Sends the piece home to `target`, the top-left corner of the chip it was lifted from. A stashed item let go over the tray has not moved, so the piece travels ba…
- L191-199 `clear() -> void` — Drops the piece - the player put the item down, let it go, or the window closed.
- L203-204 `has_item() -> bool` — True while a piece is on screen.
- L208-209 `content_position() -> Vector2` — The top-left corner the piece is drawn at, so tooling can prove it followed the pointer.
- L213-214 `content_size() -> Vector2` — The size of the drawn silhouette, so tooling can prove a turn rebuilt it.

Private:
- L79-82 `_init`
- L218-231 `_build`
- L234-239 `_make_content`
- L242-269 `_place`
- L272-275 `_centre_offset`
- L278-279 `_half_cell`
- L282-285 `_tint`
- L288-291 `_kill_return`
- L294-297 `_kill_follow`
- L300-304 `_clear_children`
- L308-312 `_on_return_finished`
- L315-316 `_on_follow_finished`

Uses: AccessibilityProfile, InventoryGridCanvas, InventoryItemVisuals, ItemDefinition
Used by: GDTest/InventoryPlaytestTest.gd, Scenes/HUD/InventoryPopup.gd
Loads: —

