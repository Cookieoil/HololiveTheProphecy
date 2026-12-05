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
## Display-only: `MOUSE_FILTER_IGNORE` all the way down, so the pointer keeps reaching the cells and
## socket controls under it. The owner drives it from `_input()`, which is the one place both real
## pointer events and a playtest's synthetic ones arrive.

#region Constants
## How big one cell of the carried piece is drawn: a grid cell, exactly, so the carried piece is the
## item rather than a scaled sketch of it.
const PREVIEW_CELL: float = InventoryGridCanvas.CELL_SIZE
## Faint enough to read the grid through it, solid enough that the player still sees what they hold.
## At the item's own cell size the piece covers the cells it is aimed at, so the grid has to show
## through it - and the footprint underneath still says exactly where it will land.
const PREVIEW_ALPHA: float = 0.8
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
	move_to(pointer_position)


## Turns the piece already in hand, rebuilding its silhouette so the new footprint is what the
## player sees - a rotation that only changed a number would be invisible until the drop. The new
## silhouette is put back where the old one was: a rebuild makes a fresh control, and a fresh
## control sits at the origin, which is the corner of the screen rather than the hand.
func rotate(rotation: int) -> void:
	if _definition == null:
		return
	_rotation = rotation
	_build()
	_place(_pointer - _half_cell())


## Follows the pointer: the piece's own first cell is centred on it, so the cursor sits inside the
## piece instead of beside it. Pulled back inside the window on a pointer near an edge rather than
## hanging half off the screen.
func move_to(pointer_position: Vector2) -> void:
	_pointer = pointer_position
	_place(pointer_position - _half_cell())


## Puts the piece's top-left corner exactly on `top_left`, which is where the drop would land. The
## owner calls this whenever the pointer is over a cell, so the piece and the landing ghost are one
## rectangle and no arithmetic sits between what the player sees and where the item goes.
func snap_to(top_left: Vector2) -> void:
	_pointer = top_left + _half_cell()
	_place(top_left)


## Drops the piece - the player put the item down, let it go, or the window closed.
func clear() -> void:
	_definition = null
	_rotation = 0
	if _content != null and is_instance_valid(_content):
		remove_child(_content)
		_content.queue_free()
	_content = null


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
	_clear_children()
	_content = canvas.build_silhouette(_definition, _rotation, PREVIEW_CELL, PREVIEW_ALPHA)
	if _content == null:
		return
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content)


func _place(origin: Vector2) -> void:
	if _content == null:
		return
	var room: Vector2 = size - _content.size
	_content.position = Vector2(
		clampf(origin.x, 0.0, maxf(0.0, room.x)),
		clampf(origin.y, 0.0, maxf(0.0, room.y))
	)


func _half_cell() -> Vector2:
	return Vector2(PREVIEW_CELL, PREVIEW_CELL) * 0.5


func _clear_children() -> void:
	if _content != null and is_instance_valid(_content):
		remove_child(_content)
		_content.queue_free()
		_content = null
#endregion
