class_name InventoryHeldPreview
extends Control
## The piece a player is carrying, drawn under the pointer instead of only as the faint footprint
## the grid leaves behind: the footprint says *where* it would land, this says *what* is in hand,
## so a component picked up to socket it stays readable while the pointer travels.
##
## The silhouette is the grid's own - one tile per occupied cell, its cells the grid's own size -
## so the piece in hand is exactly the piece that lands and a turn is visible the frame it
## happens. It hangs freely on the pointer wherever it goes, held by the grab offset it was lifted
## from, and stays translucent enough for the grid's landing highlight to read under it.
##
## Display-only: `MOUSE_FILTER_IGNORE` all the way down, so the pointer keeps reaching the cells
## and socket controls under it. The owner drives it from `_input()`, the one place real and
## synthetic pointer events both arrive.

#region Constants
## How big one cell of the carried piece is drawn: a grid cell, exactly, so the carried piece is the
## item rather than a scaled sketch of it.
const PREVIEW_CELL: float = InventoryGridCanvas.CELL_SIZE
## Translucent enough that the grid's green/red landing highlight reads through the carried piece
## when the pointer lines the two up, solid enough that the piece still reads as the item itself.
const PREVIEW_ALPHA: float = 0.8
## What the piece is tinted when it cannot land where the pointer is: the refusal is said by both
## the piece and the red cells of the grid highlight under it.
const INVALID_TINT: Color = Color(1.0, 0.42, 0.42)
#endregion

#region Public Variables
## The canvas the silhouette is built with, so the carried piece wears the same tiles as the grid.
var canvas: InventoryGridCanvas = null
## How far from the piece's top-left corner the pointer holds it, in canvas pixels: the offset the
## piece was lifted from, so it stays where the hand picked it up instead of jumping its first cell
## under the pointer. A lift from the tray or a turn resets it to the first cell's centre.
var grab_offset: Vector2 = Vector2.ZERO
#endregion

#region Private Variables
var _definition: ItemDefinition = null
var _rotation: int = 0
var _content: Control = null
var _pointer: Vector2 = Vector2.ZERO
var _chip_mode: bool = false
var _return_tween: Tween = null
var _placement_valid: bool = true
#endregion

#region Lifecycle Methods
func _init() -> void:
	name = "HeldCursorPreview"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grab_offset = _half_cell()
#endregion

#region Public Methods
## Lifts `definition`, turned `rotation`, and hangs it on `pointer`. An empty definition clears the
## piece instead - the same call a let-go makes.
## @param pointer_position where the pointer is, in this control's own space
func show_item(
	p_canvas: InventoryGridCanvas,
	definition: ItemDefinition,
	rotation: int,
	pointer_position: Vector2
) -> void:
	canvas = p_canvas
	_definition = definition
	_rotation = rotation
	_chip_mode = false
	_placement_valid = true
	if _definition == null or canvas == null:
		clear()
		return
	_build()
	_pointer = pointer_position
	_place(pointer_position - _centre_offset())


## Draws the piece as the stash chip it was lifted from instead of as the grid piece. Calling it
## with the mode already on screen does nothing, so the owner can answer it from the pointer on
## every frame: a stashed item is a chip inside the tray and a polyomino once it leaves it.
func set_chip_mode(active: bool) -> void:
	if _chip_mode == active:
		return
	_chip_mode = active
	if _definition == null:
		return
	_build()
	_place(_pointer - _centre_offset())


## True while the piece is drawn as a stash chip.
func is_chip_mode() -> bool:
	return _chip_mode


## Says whether the piece could land where it is drawn. A piece that can land wears the item's own
## colours - what is in the hand is what will be on the board - and one that cannot is tinted.
func set_placement_valid(valid: bool) -> void:
	if _placement_valid == valid:
		return
	_placement_valid = valid
	_tint()


## True while the piece could land where it is drawn, so tooling can read the answer back.
func placement_valid() -> bool:
	return _placement_valid


## Turns the piece already in hand, rebuilding its silhouette so the new footprint is what the
## player sees - a rotation that only changed a number would be invisible until the drop. The new
## silhouette is put back on the pointer, centred on its first cell: a rebuild makes a fresh
## control, and a fresh control sits at the origin, which is the corner of the window rather than
## the hand.
func rotate(rotation: int) -> void:
	if _definition == null:
		return
	_rotation = rotation
	grab_offset = _half_cell()
	_build()
	_place(_pointer - _centre_offset())


## Follows the pointer: the piece keeps the offset it was grabbed by, so the cursor sits where the
## player picked it up instead of pulling the piece's corner under it. Pulled back inside the window
## on a pointer near an edge rather than hanging half off the screen.
func move_to(pointer_position: Vector2) -> void:
	_pointer = pointer_position
	_place(pointer_position - _centre_offset())


## Sends the piece home to `target`, the top-left corner of the chip it was lifted from. A stashed
## item let go over the tray has not moved, so the piece travels back to its slot instead of
## snapping or staying in the hand - decelerating into it, because a chip that arrived at a constant
## speed read as being thrown rather than set down. `on_arrived` runs once the travel is over.
func return_to(target: Vector2, duration: float, on_arrived: Callable = Callable()) -> void:
	_kill_return()
	if _content == null:
		if on_arrived.is_valid():
			on_arrived.call()
		return
	_return_tween = create_tween()
	_return_tween.tween_property(_content, "position", target, maxf(duration, 0.0)).set_trans(
		Tween.TRANS_CUBIC
	).set_ease(Tween.EASE_OUT)
	_return_tween.finished.connect(_on_return_finished.bind(on_arrived))


## Drops the piece - the player put the item down, let it go, or the window closed.
func clear() -> void:
	_kill_return()
	_definition = null
	_rotation = 0
	_chip_mode = false
	_placement_valid = true
	grab_offset = _half_cell()
	_clear_children()


## True while a piece is on screen.
func has_item() -> bool:
	return _content != null


## The top-left corner the piece is drawn at, so tooling can prove it followed the pointer.
func content_position() -> Vector2:
	return _content.position if _content != null else Vector2.ZERO


## The size of the drawn silhouette, so tooling can prove a turn rebuilt it.
func content_size() -> Vector2:
	return _content.size if _content != null else Vector2.ZERO
#endregion

#region Private Methods
func _build() -> void:
	_kill_return()
	_clear_children()
	_content = _make_content()
	if _content == null:
		return
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content)
	if _chip_mode:
		_content.size = _content.get_combined_minimum_size()
	_tint()


func _make_content() -> Control:
	if _definition == null or canvas == null:
		return null
	if _chip_mode:
		return InventoryItemVisuals.chip_panel(canvas.definitions, _definition.item_id)
	return canvas.build_silhouette(_definition, _rotation, _cell_size(), PREVIEW_ALPHA)


func _place(origin: Vector2) -> void:
	if _content == null:
		return
	var room: Vector2 = size - _content.size
	_content.position = Vector2(
		clampf(origin.x, 0.0, maxf(0.0, room.x)),
		clampf(origin.y, 0.0, maxf(0.0, room.y))
	)


func _centre_offset() -> Vector2:
	if _chip_mode and _content != null:
		return _content.size * 0.5
	return grab_offset


func _cell_size() -> float:
	return canvas.cell_size if canvas != null else PREVIEW_CELL


func _half_cell() -> Vector2:
	return Vector2(_cell_size(), _cell_size()) * 0.5


func _tint() -> void:
	if _content == null:
		return
	_content.modulate = Color.WHITE if _placement_valid else INVALID_TINT


func _kill_return() -> void:
	if _return_tween != null and _return_tween.is_valid():
		_return_tween.kill()
	_return_tween = null


func _clear_children() -> void:
	if _content != null and is_instance_valid(_content):
		remove_child(_content)
		_content.queue_free()
		_content = null
#endregion

#region Signal Handlers
func _on_return_finished(on_arrived: Callable) -> void:
	_return_tween = null
	clear()
	if on_arrived.is_valid():
		on_arrived.call()
#endregion
