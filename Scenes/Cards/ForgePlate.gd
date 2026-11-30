class_name ForgePlate
extends Control
## One of the two cards in a merge, drawn as a real fake-3D quad.
##
## A merge has to show two cards banking and folding into each other, so a flat
## copy of a card face is not enough. This wraps a copy of one card's face in the
## same perspective-warped rig a resting card uses (see
## res://Shaders/FakeCard3D.gdshader): a SubViewport holding the face, and a quad
## that samples it through the warp.
##
## It only poses: the owner drives its centre and tilt and frees it when the
## merge is over. It is drawn in viewport space (`top_level`), because a merge
## glides between the point a card was released at and the slot it lands in,
## neither of which is this node's own position in the hand.

#region Constants
## The face's layout, borrowed from the rig that composites it (Scenes/Cards/CardSurfaceRig.gd).
const CARD_SIZE: Vector2 = CardSurfaceRig.CARD_SIZE
const CARD_PADDING: Vector2 = CardSurfaceRig.CARD_PADDING
const QUAD_SIZE: Vector2 = CardSurfaceRig.QUAD_SIZE
#endregion

#region Private Variables
var _rig: CardSurfaceRig
#endregion

#region Lifecycle Methods
func _init() -> void:
	name = "ForgePlate"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	size = CARD_SIZE
	custom_minimum_size = CARD_SIZE
	# No pivot. The card is scaled about the corner it is drawn from, so
	# `position` is always that corner and the centre maths below never has to
	# guess how the engine folds a pivot into `global_position`.
	pivot_offset = Vector2.ZERO


func _ready() -> void:
	# Set here rather than in `_init`, because a control can only be detached
	# from its parent transform once it is in the tree.
	top_level = true
	if _rig != null:
		_rig.apply_density()
	# Connected from this Node, not from the rig: a plate is freed when its merge ends, and a
	# Node frees its own connections instead of leaving one on the window.
	var viewport: Viewport = get_viewport()
	if viewport != null and not viewport.size_changed.is_connected(_on_viewport_resized):
		viewport.size_changed.connect(_on_viewport_resized)


func _exit_tree() -> void:
	if _rig != null:
		_rig.surface.render_target_update_mode = SubViewport.UPDATE_DISABLED
#endregion

#region Public Methods
## Builds the warp around a flat copy of one card's face. The face is reparented
## into the offscreen surface, so the caller must not keep using the node it
## passes in.
##
## The two cards fold edge on and are done at that point, so the printed back has no part to
## play: drawing it would flash a card back at the seam the merged card is about to come out of.
func setup(face: Control) -> void:
	_rig = CardSurfaceRig.new()
	_rig.build(self, face, false)
	face.pivot_offset = Vector2.ZERO
	face.scale = Vector2.ONE
	face.rotation = 0.0
	if is_inside_tree():
		_rig.apply_density()


## Puts this card's centre at `target_centre` in viewport coordinates, whatever size
## the card is currently drawn at.
func set_centre(target_centre: Vector2) -> void:
	global_position = target_centre - CARD_SIZE * 0.5 * scale


## Where this card's centre is on screen, whatever size it is drawn at. With no
## pivot the card is scaled about its drawn corner, so the centre sits half a
## card away from it at the card's current size.
func centre() -> Vector2:
	return global_position + CARD_SIZE * 0.5 * scale


## Banks and folds the card in fake 3D, the same way a card being dealt does.
func set_tilt(yaw: float, pitch: float) -> void:
	if _rig == null:
		return
	_rig.material.set_shader_parameter("y_rot", yaw)
	_rig.material.set_shader_parameter("x_rot", pitch)


## How far the card is banked and folded right now, in degrees.
func tilt() -> Vector2:
	if _rig == null:
		return Vector2.ZERO
	var raw_yaw: Variant = _rig.material.get_shader_parameter("y_rot")
	var raw_pitch: Variant = _rig.material.get_shader_parameter("x_rot")
	var yaw: float = raw_yaw
	var pitch: float = raw_pitch
	return Vector2(yaw, pitch)
#endregion


#region Signal Handlers
func _on_viewport_resized() -> void:
	if _rig != null:
		_rig.apply_density.call_deferred()
#endregion
