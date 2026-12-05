class_name InventoryHeldPreview
extends Control
## The piece a player is carrying, drawn under the pointer instead of only as the faint footprint the
## grid leaves behind. The footprint says *where* the item would land; this says *what* is in hand, so
## a player who picked up a component to socket it can still read it while the pointer travels to the
## item it is meant for.
##
## The silhouette is the same one the grid draws - one tile per occupied cell, the borders between
## two of a shape's own cells dropped - rebuilt on every rotation so a turn is visible the frame it
## happens. Its cells are the grid's own size, at no extra scale, so the piece in hand is exactly
## the piece that lands: what the player sees under the pointer is what fills the cells they drop it
## on, and a turn can never make it a different-looking item.
##
## Where the piece sits is the whole gesture. Over the grid it is snapped onto the cell the drop
## would land on, so the piece and the green/red ghost are the same rectangle and a release puts it
## exactly there. Anywhere else it hangs on the pointer, centred on its own first cell: the offset
## a piece used to carry - down and to the right of the cursor - read as the item being dragged
## somewhere other than where the player was pointing.
##
## Every one of those places is reached with a tween rather than written straight in. The pointer
## arrives in jumps - a cell at a time over the grid, a few pixels at a time anywhere else - and a
## piece teleported to each one read as the window stuttering under the hand. A pick-up, a rotation
## and a let-go are the exceptions: those are the piece *arriving* or *changing*, not travelling.
##
## Display-only: `MOUSE_FILTER_IGNORE` all the way down, so the pointer keeps reaching the cells and
## socket controls under it. The owner drives it from `_input()`, which is the one place both real
## pointer events and a playtest's synthetic ones arrive.
##
## A stashed item is lifted as the chip it sits in and only becomes the polyomino once it leaves the
## tray: what a player picks out of a slot is what they carry, and a piece let go back over the tray
## travels home to that slot instead of staying in the hand.

#region Constants
## How big one cell of the carried piece is drawn: a grid cell, exactly, so the carried piece is the
## item rather than a scaled sketch of it.
const PREVIEW_CELL: float = InventoryGridCanvas.CELL_SIZE
## Solid. A piece being carried is the item itself, so the cells underneath it are the cells it is
## about to fill, not a grid to be read through it: at anything short of opaque the slot borders and
## the landing ghost show through the piece and the hand looks like a stain on the board.
const PREVIEW_ALPHA: float = 1.0
## What the piece is tinted when it cannot land where the pointer is. The ghost under an opaque piece
## is covered by it, so the refusal has to be said by the piece itself.
const INVALID_TINT: Color = Color(1.0, 0.42, 0.42)
## How long the piece takes to reach the spot it is heading for, in seconds. The pointer arrives in
## jumps - a cell at a time over the grid, a few pixels at a time anywhere else - and a piece that
## teleported to each one read as the window stuttering under the hand. Short enough that the piece is
## never behind the pointer, long enough that a jump between two cells reads as travel.
const FOLLOW_TIME: float = 0.08
#endregion

#region Public Variables
## The canvas the silhouette is built with, so the carried piece wears the same tiles as the grid.
var canvas: InventoryGridCanvas = null
#endregion

#region Private Variables
var _definition: ItemDefinition = null
var _rotation: int = 0
var _content: Control = null
# Where the pointer was: a turn rebuilds the silhouette, and a fresh control sits at the origin, so
# the rebuild is put back here rather than at the corner of the screen.
var _pointer: Vector2 = Vector2.ZERO
# Whether the piece is drawn as the chip it was lifted off the tray. A stashed item is carried as
# its chip until it leaves the tray; a placed one is the grid piece from the first frame.
var _chip_mode: bool = false
var _return_tween: Tween = null
# The tween that carries the piece toward the spot it is heading for. One per move, replaced when the
# target moves again: an eased glide that is restarted from wherever the piece has got to is the
# smooth follow, where setting the position straight from the pointer is the stutter this removes.
var _follow_tween: Tween = null
# Where the piece is going, so a repeated answer - the same cell, the same pixel - does not restart
# the glide the piece is already in the middle of.
var _target: Vector2 = Vector2(-1.0, -1.0)
# Whether the piece could land where it is drawn: the grid answers it, and the piece wears the answer.
var _placement_valid: bool = true
#endregion

#region Lifecycle Methods
func _init() -> void:
	name = "HeldCursorPreview"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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
	if _definition == null or canvas == null:
		clear()
		return
	_build()
	# The first frame of a pick-up is where the piece already is: a piece that glided in from the
	# corner of the window would be a travel the player never made.
	_pointer = pointer_position
	_place(pointer_position - _centre_offset(), false)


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
	# The shape changed with the size, so the piece is put where it belongs rather than grown into
	# place: a chip turning into a footprint is a change of what is drawn, not a move.
	_place(_pointer - _centre_offset(), false)


## True while the piece is drawn as a stash chip.
func is_chip_mode() -> bool:
	return _chip_mode


## Says whether the piece could land where it is drawn. A piece that can land wears the item's own
## colours - what is in the hand is what will be on the board - and one that cannot is tinted, because
## at full opacity the piece covers the ghost that used to say so.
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
## silhouette is put back where the old one was: a rebuild makes a fresh control, and a fresh
## control sits at the origin, which is the corner of the screen rather than the hand.
func rotate(rotation: int) -> void:
	if _definition == null:
		return
	_rotation = rotation
	_build()
	# A turn rebuilds the silhouette in place: the piece does not move, only what it is made of.
	_place(_pointer - _centre_offset(), false)


## Follows the pointer: the piece's own first cell is centred on it, so the cursor sits inside the
## piece instead of beside it. Pulled back inside the window on a pointer near an edge rather than
## hanging half off the screen.
func move_to(pointer_position: Vector2) -> void:
	_pointer = pointer_position
	_place(pointer_position - _centre_offset())


## Puts the piece's top-left corner exactly on `top_left`, which is where the drop would land. The
## owner calls this whenever the pointer is over a cell, so the piece and the landing ghost are one
## rectangle and no arithmetic sits between what the player sees and where the item goes.
func snap_to(top_left: Vector2) -> void:
	_pointer = top_left + _centre_offset()
	_place(top_left)


## Sends the piece home to `target`, the top-left corner of the chip it was lifted from. A stashed
## item let go over the tray has not moved, so the piece travels back to its slot instead of
## snapping or staying in the hand - decelerating into it, because a chip that arrived at a constant
## speed read as being thrown rather than set down. `on_arrived` runs once the travel is over.
func return_to(target: Vector2, duration: float, on_arrived: Callable = Callable()) -> void:
	_kill_return()
	_kill_follow()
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
	_kill_follow()
	_definition = null
	_rotation = 0
	_chip_mode = false
	_placement_valid = true
	_target = Vector2(-1.0, -1.0)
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
	_kill_follow()
	_clear_children()
	_content = _make_content()
	if _content == null:
		return
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content)
	if _chip_mode:
		# A chip sizes itself from its own label, and a control outside a container keeps whatever
		# size it is handed: reading its minimum is what puts the cursor in the middle of it.
		_content.size = _content.get_combined_minimum_size()
	_tint()


func _make_content() -> Control:
	if _definition == null or canvas == null:
		return null
	if _chip_mode:
		return InventoryItemVisuals.chip_panel(canvas.definitions, _definition.item_id)
	return canvas.build_silhouette(_definition, _rotation, PREVIEW_CELL, PREVIEW_ALPHA)


func _place(origin: Vector2, animated: bool = true) -> void:
	if _content == null:
		return
	var room: Vector2 = size - _content.size
	var target: Vector2 = Vector2(
		clampf(origin.x, 0.0, maxf(0.0, room.x)),
		clampf(origin.y, 0.0, maxf(0.0, room.y))
	)
	if not animated:
		_kill_follow()
		_target = target
		_content.position = target
		return
	# The same answer twice is not a move: leaving the glide running is what makes a still pointer
	# settle instead of restarting a tween every frame.
	if target.is_equal_approx(_target):
		return
	_target = target
	_kill_follow()
	var seconds: float = AccessibilityProfile.motion_duration(FOLLOW_TIME)
	if seconds <= 0.0:
		_content.position = target
		return
	_follow_tween = create_tween()
	_follow_tween.tween_property(_content, "position", target, seconds).set_trans(Tween.TRANS_CUBIC).set_ease(
		Tween.EASE_OUT
	)
	_follow_tween.finished.connect(_on_follow_finished)


func _centre_offset() -> Vector2:
	if _chip_mode and _content != null:
		return _content.size * 0.5
	return _half_cell()


func _half_cell() -> Vector2:
	return Vector2(PREVIEW_CELL, PREVIEW_CELL) * 0.5


func _tint() -> void:
	if _content == null:
		return
	_content.modulate = Color.WHITE if _placement_valid else INVALID_TINT


func _kill_return() -> void:
	if _return_tween != null and _return_tween.is_valid():
		_return_tween.kill()
	_return_tween = null


func _kill_follow() -> void:
	if _follow_tween != null and _follow_tween.is_valid():
		_follow_tween.kill()
	_follow_tween = null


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


func _on_follow_finished() -> void:
	_follow_tween = null
#endregion
