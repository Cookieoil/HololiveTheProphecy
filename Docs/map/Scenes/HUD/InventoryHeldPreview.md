<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/InventoryHeldPreview.gd` — `class_name InventoryHeldPreview` extends `Control`

`292` lines · [back to the map](../../../CODEBASE_MAP.md)

> The piece a player is carrying, drawn under the pointer instead of only as the faint footprint the grid leaves behind: the footprint says *where* it would land,…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L23 `PREVIEW_CELL: float = InventoryGridCanvas.CELL_SIZE` — How big one cell of the carried piece is drawn: a grid cell, exactly, so the carried piece is the item rather than a scaled sketch of it.
- L27 `PREVIEW_ALPHA: float = 1.0` — Solid. A piece being carried is the item itself, so the cells underneath it are the cells it is about to fill, not a grid to be read through it: at anything sho…
- L30 `INVALID_TINT: Color = Color(1.0, 0.42, 0.42)` — What the piece is tinted when it cannot land where the pointer is. The ghost under an opaque piece is covered by it, so the refusal has to be said by the piece…
- L35 `FOLLOW_TIME: float = 0.08` — How long the piece takes to reach the spot it is heading for, in seconds. The pointer arrives in jumps - a cell at a time over the grid, a few pixels at a time…

State:
- L40 `canvas: InventoryGridCanvas = null` — The canvas the silhouette is built with, so the carried piece wears the same tiles as the grid.
- L44 `_definition: ItemDefinition = null`
- L45 `_rotation: int = 0`
- L46 `_content: Control = null`
- L47 `_pointer: Vector2 = Vector2.ZERO`
- L48 `_chip_mode: bool = false`
- L49 `_return_tween: Tween = null`
- L50 `_follow_tween: Tween = null`
- L51 `_target: Vector2 = Vector2(-1.0, -1.0)`
- L52 `_placement_valid: bool = true`

Public API:
- L66-82 `show_item(p_canvas: InventoryGridCanvas, definition: ItemDefinition, rotation: int, pointer_position: Vector2) -> void` — Lifts `definition`, turned `rotation`, and hangs it on `pointer`. An empty definition clears the piece instead - the same call a let-go makes.
- L88-95 `set_chip_mode(active: bool) -> void` — Draws the piece as the stash chip it was lifted from instead of as the grid piece. Calling it with the mode already on screen does nothing, so the owner can ans…
- L99-100 `is_chip_mode() -> bool` — True while the piece is drawn as a stash chip.
- L106-110 `set_placement_valid(valid: bool) -> void` — Says whether the piece could land where it is drawn. A piece that can land wears the item's own colours - what is in the hand is what will be on the board - and…
- L114-115 `placement_valid() -> bool` — True while the piece could land where it is drawn, so tooling can read the answer back.
- L122-127 `rotate(rotation: int) -> void` — Turns the piece already in hand, rebuilding its silhouette so the new footprint is what the player sees - a rotation that only changed a number would be invisib…
- L133-135 `move_to(pointer_position: Vector2) -> void` — Follows the pointer: the piece's own first cell is centred on it, so the cursor sits inside the piece instead of beside it. Pulled back inside the window on a p…
- L141-143 `snap_to(top_left: Vector2) -> void` — Puts the piece's top-left corner exactly on `top_left`, which is where the drop would land. The owner calls this whenever the pointer is over a cell, so the pie…
- L150-161 `return_to(target: Vector2, duration: float, on_arrived: Callable = Callable()) -> void` — Sends the piece home to `target`, the top-left corner of the chip it was lifted from. A stashed item let go over the tray has not moved, so the piece travels ba…
- L165-173 `clear() -> void` — Drops the piece - the player put the item down, let it go, or the window closed.
- L177-178 `has_item() -> bool` — True while a piece is on screen.
- L182-183 `content_position() -> Vector2` — The top-left corner the piece is drawn at, so tooling can prove it followed the pointer.
- L187-188 `content_size() -> Vector2` — The size of the drawn silhouette, so tooling can prove a turn rebuilt it.

Private:
- L56-59 `_init`
- L192-203 `_build`
- L206-211 `_make_content`
- L214-239 `_place`
- L242-245 `_centre_offset`
- L248-249 `_cell_size`
- L252-253 `_half_cell`
- L256-259 `_tint`
- L262-265 `_kill_return`
- L268-271 `_kill_follow`
- L274-278 `_clear_children`
- L282-286 `_on_return_finished`
- L289-290 `_on_follow_finished`

Uses: AccessibilityProfile, InventoryGridCanvas, InventoryItemVisuals, ItemDefinition
Used by: GDTest/InventoryPlaytestTest.gd, Scenes/HUD/InventoryPopup.gd
Loads: —

