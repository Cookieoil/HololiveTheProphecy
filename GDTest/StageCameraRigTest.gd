class_name StageCameraRigTest
extends GdUnitTestSuite
## Locks the arithmetic behind the multi-plane battle backdrop
## (Core/Stage/BattleCameraRig.gd): that distance is what separates the planes, that a
## zoom cut arrives where it says it will and always comes back, and that the board a
## player aims at is left exactly where it was drawn.
##
## Nothing here boots a battle. The rig is pure - time goes in through `advance()` and
## numbers come out - so a plane that stops separating, a cut that never eases back, or a
## unit row left mid-zoom fails here rather than only on a player's monitor.

#region Constants
## The viewport the shipped game renders into (`project.godot`), so every expected number
## below is the number the stage really uploads.
const VIEWPORT: Vector2 = Vector2(1280.0, 720.0)
## One frame at the project's 60 fps cap.
const FRAME: float = 1.0 / 60.0
## Comfortably beyond any cut this rig can be asked for, so a case that steps this long is
## asserting the resting state rather than a coincidence of timing.
const SETTLED: float = 10.0
const EPSILON: float = 0.0001
#endregion

#region Helpers
func _make_rig() -> BattleCameraRig:
	var rig: BattleCameraRig = BattleCameraRig.new()
	rig.setup(VIEWPORT)
	return rig


func _layer(depth: float) -> StageLayerDef:
	var layer: StageLayerDef = StageLayerDef.new()
	layer.depth = depth
	return layer


# Advances in whole frames, so no case depends on one big step landing on a boundary.
func _run(rig: BattleCameraRig, seconds: float) -> void:
	var frames: int = maxi(1, roundi(seconds / FRAME))
	for _index: int in frames:
		rig.advance(FRAME)


func _is_identity(transform: Transform2D) -> bool:
	return transform.origin.length() <= EPSILON \
		and absf(transform.get_scale().x - 1.0) <= EPSILON \
		and absf(transform.get_scale().y - 1.0) <= EPSILON
#endregion


#region Depth
## The whole illusion: one camera move, and the planes come apart. The far sky must travel
## least, the foreground most, and the ratio between them must be the ratio of their depths
## - otherwise the stage is just several pictures sliding at arbitrary speeds.
func test_a_far_plane_takes_less_of_the_camera_than_a_near_one() -> void:
	var rig: BattleCameraRig = _make_rig()
	rig.sway_pixels = 0.0
	rig.impact(1.0)
	_run(rig, FRAME)
	var far: StageLayerDef = _layer(0.14)
	var mid: StageLayerDef = _layer(0.42)
	var near: StageLayerDef = _layer(1.35)
	var travel: Vector2 = rig.camera_offset()
	assert_float(travel.length()).is_greater(1.0)
	assert_float(rig.plane_offset(far).length()).is_less(rig.plane_offset(mid).length())
	assert_float(rig.plane_offset(mid).length()).is_less(rig.plane_offset(near).length())
	assert_float(rig.plane_offset(mid).x).is_equal_approx(travel.x * 0.42, EPSILON)
	assert_float(rig.plane_offset(near).x).is_equal_approx(travel.x * 1.35, EPSILON)


## The unit row is the plane at depth 1.0, so it must take the camera move whole - a unit
## that lags the cut it is the subject of would read as pasted on.
func test_the_unit_row_travels_with_the_camera() -> void:
	var rig: BattleCameraRig = _make_rig()
	rig.impact(1.0)
	_run(rig, FRAME)
	assert_float(rig.plane_offset(_layer(1.0)).x).is_equal_approx(rig.camera_offset().x, EPSILON)
	assert_float(rig.plane_offset(_layer(1.0)).y).is_equal_approx(rig.camera_offset().y, EPSILON)
#endregion


#region Resting state
## The property the board depends on: however long the background has been breathing,
## however far the pointer has leaned it, a board nobody is cutting to is drawn exactly
## where it was authored, so every hit box is where the player last saw it.
func test_the_unit_row_is_untouched_while_the_board_rests() -> void:
	var rig: BattleCameraRig = _make_rig()
	rig.set_pointer(Vector2(0.0, 0.0))
	_run(rig, 4.0)
	assert_float(rig.camera_offset().length()).is_greater(0.5)
	assert_bool(_is_identity(rig.unit_transform())).is_true()


## A cut that has run its whole curve leaves nothing behind: no residual zoom, no residual
## offset, and `is_cutting()` false, so the next call cannot be refused as a duplicate.
func test_a_zoom_cut_returns_to_neutral() -> void:
	var rig: BattleCameraRig = _make_rig()
	rig.sway_pixels = 0.0
	rig.cut_to(Vector2(300.0, 360.0), 1.2, 0.2, 0.2, 0.3)
	_run(rig, 1.0)
	assert_bool(rig.is_cutting()).is_false()
	assert_float(rig.zoom()).is_equal_approx(1.0, EPSILON)
	assert_float(rig.focus_amount()).is_equal_approx(0.0, EPSILON)
	assert_bool(_is_identity(rig.unit_transform())).is_true()


## `settle_now()` is what the battle calls the moment the board becomes aimable, so it has
## to land a cut in flight on the frame it is called rather than on the next one.
func test_settle_now_lands_the_picture_immediately() -> void:
	var rig: BattleCameraRig = _make_rig()
	rig.sway_pixels = 0.0
	rig.cut_to(Vector2(300.0, 360.0), 1.24, 0.2, 0.4, 0.4)
	rig.impact(1.0)
	_run(rig, 0.5)
	assert_bool(_is_identity(rig.unit_transform())).is_false()
	rig.settle_now()
	assert_bool(rig.is_cutting()).is_false()
	assert_bool(_is_identity(rig.unit_transform())).is_true()
#endregion


#region Zoom cuts
## A cut is a rise, a hold and a fall. The middle of the move must be the deepest point,
## the corners of the curve must be at rest, and the vignette must deepen with it so the
## caster reads against a stage that is closing in rather than against a static one.
func test_a_zoom_cut_rises_holds_and_falls() -> void:
	var rig: BattleCameraRig = _make_rig()
	rig.sway_pixels = 0.0
	assert_float(rig.focus_amount()).is_equal_approx(0.0, EPSILON)
	rig.cut_to(Vector2(900.0, 360.0), 1.24, 0.2, 0.2, 0.2)
	_run(rig, 0.1)
	var rising: float = rig.focus_amount()
	assert_float(rising).is_greater(0.0)
	assert_float(rising).is_less(1.0)
	_run(rig, 0.15)
	var held: float = rig.focus_amount()
	assert_float(held).is_equal_approx(1.0, EPSILON)
	assert_float(rig.zoom()).is_equal_approx(1.24, EPSILON)
	_run(rig, 0.45)
	assert_float(rig.focus_amount()).is_less(held)
	assert_bool(rig.is_cutting()).is_false()
	assert_float(rig.focus_amount()).is_equal_approx(0.0, EPSILON)


## Aim is the whole contract of a cut: the point it is asked for has to land on the middle
## of the screen at the deepest part of the move, or the stage is zooming at nothing in
## particular. The travel is multiplied by the zoom for exactly this reason.
func test_a_cut_brings_the_point_it_was_asked_for_to_the_middle() -> void:
	var rig: BattleCameraRig = _make_rig()
	rig.sway_pixels = 0.0
	var focus: Vector2 = Vector2(912.0, 286.0)
	rig.cut_to(focus, 1.24, 0.2, 0.2, 0.2)
	_run(rig, 0.3)
	assert_float(rig.focus_amount()).is_equal_approx(1.0, EPSILON)
	var landed: Vector2 = rig.unit_transform() * focus
	assert_float(landed.x).is_equal_approx(rig.centre().x, 0.5)
	assert_float(landed.y).is_equal_approx(rig.centre().y, 0.5)
	assert_float(rig.cut_focus().x).is_equal_approx(focus.x, EPSILON)


## A cut is a dolly, not a flat scale-up: the foreground must gain more of the zoom than
## the sky, or every plane magnifies together and the depth the planes bought is thrown
## away at the exact moment the player is meant to notice it.
func test_a_plane_zooms_more_the_nearer_it_is() -> void:
	var rig: BattleCameraRig = _make_rig()
	rig.sway_pixels = 0.0
	rig.cut_to(Vector2(900.0, 360.0), 1.4, 0.2, 0.4, 0.2)
	_run(rig, 0.3)
	var far: float = rig.plane_zoom(_layer(0.0))
	var units: float = rig.plane_zoom(_layer(1.0))
	var front: float = rig.plane_zoom(_layer(1.5))
	assert_float(far).is_less(units)
	assert_float(units).is_less(front)
	assert_float(units).is_equal_approx(rig.zoom(), EPSILON)
	assert_float(far).is_greater(1.0)


## A cut asked for while another is still falling takes over cleanly: the rig accepts it
## and the new aim is the new point, which is what an Ultimate following a skill needs.
func test_a_second_cut_takes_over_from_the_first() -> void:
	var rig: BattleCameraRig = _make_rig()
	rig.sway_pixels = 0.0
	rig.cut_to(Vector2(900.0, 360.0), 1.08, 0.2, 0.2, 0.2)
	_run(rig, 0.5)
	rig.cut_to(Vector2(300.0, 360.0), 1.24, 0.2, 0.2, 0.2)
	assert_bool(rig.is_cutting()).is_true()
	assert_float(rig.cut_focus().x).is_equal_approx(300.0, EPSILON)
#endregion


#region Shake and lean
## A landed hit snaps and then stops. Trauma is squared, so the shake has to be bounded by
## its own amplitude and be gone once the trauma has bled out - a shake that never ends
## would leave the board permanently unreadable.
func test_shake_decays_to_rest_and_stays_bounded() -> void:
	var rig: BattleCameraRig = _make_rig()
	rig.sway_pixels = 0.0
	rig.impact(5.0)
	_run(rig, FRAME)
	var peak: float = rig.camera_offset().length()
	assert_float(peak).is_greater(0.0)
	assert_float(peak).is_less(BattleCameraRig.SHAKE_PIXELS * 1.5)
	_run(rig, 3.0)
	assert_bool(_is_identity(rig.unit_transform())).is_true()


## The pointer lean turns the camera toward the pointer, is clamped at the screen edge (a
## pointer that leaves the window must not swing the stage further), and eases back to the
## middle once the pointer is gone.
func test_the_pointer_lean_is_clamped_and_eases_back() -> void:
	var rig: BattleCameraRig = _make_rig()
	rig.sway_pixels = 0.0
	rig.set_pointer(Vector2(0.0, 0.0))
	_run(rig, 2.0)
	var leaned: Vector2 = rig.camera_offset()
	# Looking left moves the world right, the way turning your head moves a room.
	assert_float(leaned.x).is_greater(0.0)
	assert_float(leaned.x).is_less(BattleCameraRig.POINTER_RANGE.x + EPSILON)
	rig.set_pointer(Vector2(-40000.0, -40000.0))
	_run(rig, 4.0)
	assert_float(rig.camera_offset().x).is_less(BattleCameraRig.POINTER_RANGE.x + EPSILON)
	assert_float(rig.camera_offset().x).is_greater(0.0)
	rig.clear_pointer()
	_run(rig, 4.0)
	assert_float(absf(rig.camera_offset().x)).is_less(0.5)


## Reduced motion is answered by the stage zeroing these two fields, so the rig has to rest
## dead still once they are zero - not merely sway more slowly.
func test_a_still_rig_never_drifts() -> void:
	var rig: BattleCameraRig = _make_rig()
	rig.sway_pixels = 0.0
	rig.pointer_range = Vector2.ZERO
	rig.set_pointer(Vector2(0.0, 0.0))
	_run(rig, 3.0)
	assert_float(rig.camera_offset().length()).is_equal_approx(0.0, EPSILON)
	assert_bool(_is_identity(rig.unit_transform())).is_true()


## The lean is an edge zone, not a full-screen mapping: the middle of the screen is where
## the units and the hand are, so a pointer resting there has to leave the picture exactly
## where it was drawn. Only the band at each edge turns the camera, and it eases in.
func test_the_pointer_lean_begins_at_the_screen_edge() -> void:
	var rig: BattleCameraRig = _make_rig()
	rig.sway_pixels = 0.0
	# The band is `POINTER_EDGE_ZONE` of the width wide, so this is the line it starts at.
	var edge_x: float = VIEWPORT.x * BattleCameraRig.POINTER_EDGE_ZONE
	rig.set_pointer(rig.centre())
	_run(rig, 1.0)
	assert_float(rig.camera_offset().length()).is_equal_approx(0.0, EPSILON)
	# Halfway out to the band is still the board's own territory: nothing moves.
	rig.set_pointer(Vector2(rig.centre().x + edge_x, rig.centre().y))
	_run(rig, 1.0)
	assert_float(rig.camera_offset().length()).is_equal_approx(0.0, EPSILON)
	# The line itself is silent too - the lean arrives, it does not snap on as it crosses.
	rig.set_pointer(Vector2(VIEWPORT.x - edge_x, rig.centre().y))
	_run(rig, 1.0)
	assert_float(rig.camera_offset().x).is_equal_approx(0.0, EPSILON)
	# Inside the band the lean grows, and it is still short of the full range.
	rig.set_pointer(Vector2(VIEWPORT.x - edge_x * 0.75, rig.centre().y))
	_run(rig, 2.0)
	var leaning: float = rig.camera_offset().x
	assert_float(leaning).is_less(0.0)
	assert_float(absf(leaning)).is_less(BattleCameraRig.POINTER_RANGE.x - EPSILON)
	# The very edge is the whole lean, and never more than it.
	rig.set_pointer(Vector2(VIEWPORT.x, rig.centre().y))
	_run(rig, 2.0)
	assert_float(absf(rig.camera_offset().x)).is_greater(absf(leaning))
	assert_float(absf(rig.camera_offset().x)).is_less(BattleCameraRig.POINTER_RANGE.x + EPSILON)
	# Back over the board, the picture is released to where it rests.
	rig.set_pointer(rig.centre())
	_run(rig, 3.0)
	assert_float(absf(rig.camera_offset().x)).is_less(0.5)
#endregion