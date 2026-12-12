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
## The largest magnification change one frame may carry. Zoom is the channel a teleport shows
## up in whatever the picture is doing: a snap home ends the shot's own curve, which is a jump
## to 1.0, and the fastest honest move still arrives over a whole beat. Pixels are no good as
## the measure - a legitimate pan across the board covers hundreds per frame.
## The largest magnification change a move may carry on its very first or very last frame.
## A curve that launches at speed shows up here and nowhere else: the endpoints are the same
## whatever shape the move has, which is why assertion on them never caught the lurch.
const MAX_ZOOM_STEP: float = 0.06
## The largest magnification change a move may carry on its very first or very last frame.
## A curve that launches at speed shows up here and nowhere else: the endpoints are identical
## whatever shape the move has, which is why asserting on them never caught the lurch.
const MAX_LAUNCH_STEP: float = 0.02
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


func _placed(
	texture: Texture2D, anchor: StageLayerDef.Anchor, scale_factor: float
) -> StageLayerDef:
	var layer: StageLayerDef = StageLayerDef.new()
	layer.texture = texture
	layer.anchor = anchor
	layer.scale_factor = scale_factor
	return layer


# A stand-in of a known size: the placement maths only ever asks the texture for its size,
# so this needs no image on disk and no import.
func _texture(width: int, height: int) -> Texture2D:
	var texture: PlaceholderTexture2D = PlaceholderTexture2D.new()
	texture.size = Vector2(width, height)
	return texture


# Advances in whole frames, so no case depends on one big step landing on a boundary.
func _run(rig: BattleCameraRig, seconds: float) -> void:
	var frames: int = maxi(1, roundi(seconds / FRAME))
	for _index: int in frames:
		rig.advance(FRAME)


func _is_identity(transform: Transform2D) -> bool:
	return transform.origin.length() <= EPSILON \
		and absf(transform.get_scale().x - 1.0) <= EPSILON \
		and absf(transform.get_scale().y - 1.0) <= EPSILON


# The biggest magnification change any single frame of the next `seconds` carries. A curve that
# reaches the right zoom by jumping to it fails here, however correct its endpoints are.
func _max_zoom_step(rig: BattleCameraRig, seconds: float) -> float:
	var previous: float = rig.zoom()
	var worst: float = 0.0
	var frames: int = maxi(1, roundi(seconds / FRAME))
	for _index: int in frames:
		rig.advance(FRAME)
		var current: float = rig.zoom()
		worst = maxf(worst, absf(current - previous))
		previous = current
	return worst


func _run_at(rig: BattleCameraRig, fps: float, seconds: float) -> void:
	var frames: int = maxi(1, roundi(seconds * fps))
	var step: float = 1.0 / maxf(fps, 1.0)
	for _index: int in frames:
		rig.advance(step)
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
## however far an enemy phase has leaned it, a board nobody is cutting to is drawn exactly
## where it was authored, so every hit box is where the player last saw it.
func test_the_unit_row_is_untouched_while_the_board_rests() -> void:
	var rig: BattleCameraRig = _make_rig()
	rig.lean_toward_enemies(true)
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


## A cut aiming at a corner unit at an Ultimate's zoom would ask for more travel than the stage
## sizes its planes for, and the art would run out at the edge of the frame. The rig holds the
## pose inside that budget: the unit lands near the middle rather than dead on it, which is the
## price of a picture that never slides past its own backdrop.
func test_a_deep_cut_on_a_corner_unit_stays_inside_the_plane_budget() -> void:
	var rig: BattleCameraRig = _make_rig()
	rig.sway_pixels = 0.0
	var corner: Vector2 = Vector2(24.0, 96.0)
	rig.cut_to(corner, 1.36, 0.2, 0.4, 0.2)
	_run(rig, 0.3)
	assert_float(rig.focus_amount()).is_equal_approx(1.0, EPSILON)
	assert_float(rig.camera_offset().length()).is_less_equal(BattleCameraRig.MAX_TRAVEL + EPSILON)
	var landed: Vector2 = rig.unit_transform() * corner
	assert_float(landed.x).is_less(rig.centre().x)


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
## its own amplitude - jitter plus recoil - and be gone once the trauma and the recoil have
## bled out: a shake that never ends leaves the board permanently unreadable.
func test_shake_decays_to_rest_and_stays_bounded() -> void:
	var rig: BattleCameraRig = _make_rig()
	rig.sway_pixels = 0.0
	rig.impact(5.0)
	_run(rig, FRAME)
	var peak: float = rig.camera_offset().length()
	assert_float(peak).is_greater(0.0)
	assert_float(peak).is_less(BattleCameraRig.MAX_IMPACT_PIXELS)
	_run(rig, 3.0)
	assert_bool(_is_identity(rig.unit_transform())).is_true()


## A punch is a punch because it is thrown: the picture has to move the way the blow
## travelled on the first frames, not merely wobble in place. Two rigs are kicked in opposite
## directions from the same seed, so the jitter cancels and only the recoil is left.
func test_a_hit_kicks_along_the_line_the_blow_travelled() -> void:
	var right: BattleCameraRig = _make_rig()
	var left: BattleCameraRig = _make_rig()
	for rig: BattleCameraRig in [right, left]:
		rig.sway_pixels = 0.0
	right.impact(1.0, Vector2(1.0, 0.0))
	left.impact(1.0, Vector2(-1.0, 0.0))
	_run(right, FRAME)
	_run(left, FRAME)
	assert_float(right.camera_offset().x - left.camera_offset().x).is_greater(1.0)
	# And the recoil is over quickly: a swing that outlived the screen shake would leave the
	# picture leaning after the board became static.
	_run(right, 0.5)
	assert_bool(_is_identity(right.unit_transform())).is_true()


## The lean is the stage answering the enemy phase, not the cursor: it slides the planes and
## holds while enemies keep acting, it is bounded by its own range, and it eases home once the
## board is the player's again. The units never move, which is the whole point of keeping it
## out of the picture offset.
func test_the_enemy_phase_leans_the_planes_and_releases_them() -> void:
	var rig: BattleCameraRig = _make_rig()
	rig.sway_pixels = 0.0
	rig.lean_toward_enemies(true)
	_run(rig, 2.0)
	# Looking up at the enemy row slides the world down, and never further than the range.
	var leaned: float = rig.camera_offset().y
	assert_float(leaned).is_greater(0.0)
	assert_float(leaned).is_less(BattleCameraRig.TURN_LEAN.y + EPSILON)
	assert_float(leaned).is_equal_approx(BattleCameraRig.TURN_LEAN.y, 0.5)
	# Only the planes take it: a player aiming at the board never sees a hit box move.
	assert_bool(_is_identity(rig.unit_transform())).is_true()
	rig.lean_toward_enemies(false)
	_run(rig, 4.0)
	assert_float(absf(rig.camera_offset().y)).is_less(0.5)


## Reduced motion is asked for mid-lean too: the stage answers by zeroing the range, so the
## lean has to be gone on that frame rather than gliding home through the next second. A calm
## picture that takes a second to become calm is the tiring thing the player asked to avoid.
func test_asking_for_calm_while_leaned_stops_the_picture_at_once() -> void:
	var rig: BattleCameraRig = _make_rig()
	rig.sway_pixels = 0.0
	rig.lean_toward_enemies(true)
	_run(rig, 2.0)
	assert_float(rig.camera_offset().y).is_greater(BattleCameraRig.TURN_LEAN.y * 0.5)
	rig.turn_lean_range = Vector2.ZERO
	rig.advance(FRAME)
	assert_float(rig.camera_offset().length()).is_equal_approx(0.0, EPSILON)
	assert_bool(_is_identity(rig.unit_transform())).is_true()


## Reduced motion is answered by the stage zeroing these two fields, so the rig has to rest
## dead still once they are zero - not merely sway more slowly.
func test_a_still_rig_never_drifts() -> void:
	var rig: BattleCameraRig = _make_rig()
	rig.sway_pixels = 0.0
	rig.turn_lean_range = Vector2.ZERO
	rig.lean_toward_enemies(true)
	_run(rig, 3.0)
	assert_float(rig.camera_offset().length()).is_equal_approx(0.0, EPSILON)
	assert_bool(_is_identity(rig.unit_transform())).is_true()
#endregion


#region Plane placement
## Anchoring is what keeps a bottom-anchored row of buildings on the ground line however tall
## its source art is, so each edge has to pin exactly where Core/Stage/StageLayerDef.gd says.
func test_a_plane_pins_the_edge_its_anchor_names() -> void:
	var layer: StageLayerDef = _placed(_texture(100, 50), StageLayerDef.Anchor.TOP, 2.0)
	assert_float(layer.plane_size().x).is_equal_approx(200.0, EPSILON)
	assert_float(layer.plane_size().y).is_equal_approx(100.0, EPSILON)
	assert_float(layer.anchored_position(VIEWPORT).y).is_equal_approx(50.0, EPSILON)
	assert_float(layer.anchored_position(VIEWPORT).x).is_equal_approx(VIEWPORT.x * 0.5, EPSILON)
	layer.anchor = StageLayerDef.Anchor.CENTER
	assert_float(layer.anchored_position(VIEWPORT).y).is_equal_approx(
		VIEWPORT.y * 0.5, EPSILON)
	layer.anchor = StageLayerDef.Anchor.BOTTOM
	assert_float(layer.anchored_position(VIEWPORT).y).is_equal_approx(
		VIEWPORT.y - 50.0, EPSILON)


## The offset lands after the anchor, which is how the sample theme puts the town's ground
## band on the line the unit row stands on instead of on the bottom edge of the screen.
func test_a_plane_offsets_from_where_its_anchor_put_it() -> void:
	var layer: StageLayerDef = _placed(_texture(100, 50), StageLayerDef.Anchor.BOTTOM, 1.0)
	layer.offset = Vector2(-12.0, -168.0)
	var placed: Vector2 = layer.anchored_position(VIEWPORT)
	assert_float(placed.x).is_equal_approx(VIEWPORT.x * 0.5 - 12.0, EPSILON)
	assert_float(placed.y).is_equal_approx(VIEWPORT.y - 25.0 - 168.0, EPSILON)


## A plane must never run out of art at the edge of a cut, so the copy count follows the
## travel its own depth takes: the sky needs the fewest, the unit row's line more, the
## foreground the most, and a designer who pins a count is obeyed rather than overruled.
func test_the_copy_count_follows_the_travel_each_depth_takes() -> void:
	var layer: StageLayerDef = _placed(_texture(200, 100), StageLayerDef.Anchor.BOTTOM, 1.0)
	layer.depth = 0.0
	var sky: int = layer.needed_copies(VIEWPORT, BattleCameraRig.MAX_TRAVEL)
	layer.depth = 1.0
	var row: int = layer.needed_copies(VIEWPORT, BattleCameraRig.MAX_TRAVEL)
	layer.depth = 1.5
	var front: int = layer.needed_copies(VIEWPORT, BattleCameraRig.MAX_TRAVEL)
	assert_int(sky).is_equal(7)
	assert_int(row).is_equal(12)
	assert_int(front).is_greater(row)
	layer.copies = 3
	assert_int(layer.needed_copies(VIEWPORT, BattleCameraRig.MAX_TRAVEL)).is_equal(3)


## A plane with no art has no size to tile, so it asks for the floor of one copy instead of
## dividing by zero; the stage skips it either way.
func test_a_plane_without_art_asks_for_one_copy() -> void:
	var layer: StageLayerDef = StageLayerDef.new()
	assert_float(layer.plane_size().length()).is_equal_approx(0.0, EPSILON)
	assert_int(layer.needed_copies(VIEWPORT, BattleCameraRig.MAX_TRAVEL)).is_equal(1)
#endregion


#region Theme
## A theme is the authored order, split into two views the stage mounts on two canvases, so
## the split must keep that order and never let a front plane slip into the back list.
func test_a_theme_separates_the_planes_by_where_they_draw() -> void:
	var theme: StageTheme = StageTheme.new()
	var far: StageLayerDef = _layer(0.14)
	var town: StageLayerDef = _layer(0.42)
	var prop: StageLayerDef = _layer(1.2)
	prop.in_front = true
	var layers: Array[StageLayerDef] = []
	for layer: StageLayerDef in [far, prop, town, null]:
		layers.append(layer)
	theme.layers = layers
	assert_int(theme.back_layers().size()).is_equal(2)
	assert_int(theme.front_layers().size()).is_equal(1)
	assert_float(theme.back_layers()[0].depth).is_equal_approx(0.14, EPSILON)
	assert_float(theme.back_layers()[1].depth).is_equal_approx(0.42, EPSILON)
	assert_float(theme.front_layers()[0].depth).is_equal_approx(1.2, EPSILON)
#endregion


#region Continuity
## The property the old rig could not promise and the suite never asked for: a cut is a camera
## move, not a teleport. Endpoint assertions passed either way - a curve that jumped to the
## right zoom and then held it looked perfect to every test the rig had.
func test_a_cut_never_jumps_from_one_frame_to_the_next() -> void:
	var rig: BattleCameraRig = _make_rig()
	rig.sway_pixels = 0.0
	rig.cut_to(Vector2(1080.0, 250.0), 1.24, 0.2, 0.2, 0.3)
	assert_float(_max_zoom_step(rig, 1.2)).is_less(MAX_ZOOM_STEP)


## The other half of the lurch: a move has to leave the pose it started from gently, and drop
## into the pose it arrives at gently. The old curve hit its top speed on the first frame and
## every endpoint assertion below still passed, because the endpoints were never the problem.
func test_a_cut_never_starts_or_ends_at_full_speed() -> void:
	var rig: BattleCameraRig = _make_rig()
	rig.sway_pixels = 0.0
	rig.cut_to(Vector2(1080.0, 250.0), 1.30, 0.4, 0.0, 0.2)
	rig.advance(FRAME)
	assert_float(absf(rig.zoom() - 1.0)).is_less(MAX_LAUNCH_STEP)
	_run(rig, 0.4 - FRAME * 1.5)
	var arriving: float = rig.zoom()
	rig.advance(FRAME)
	assert_float(absf(rig.zoom() - arriving)).is_less(MAX_LAUNCH_STEP)


## The other half of the retarget problem: the new move used to start from a standstill on the
## frame it was asked for, so a chain of cuts read as a series of stops. The speed the picture
## already had is carried into the new move, and in the direction it was already travelling -
## which is what makes a hand-off a glide instead of a corner.
func test_a_retarget_carries_the_speed_the_picture_already_had() -> void:
	var rig: BattleCameraRig = _make_rig()
	rig.sway_pixels = 0.0
	rig.cut_to(Vector2(1080.0, 250.0), 1.24, 1.2, 0.4, 0.2)
	_run(rig, 0.3)
	var pose_before: Vector2 = rig.camera_offset()
	rig.advance(FRAME)
	var travelling: Vector2 = rig.camera_offset() - pose_before
	assert_float(travelling.length()).is_greater(1.0)

	rig.cut_to(Vector2(300.0, 420.0), 1.27, 0.6, 0.3, 0.2)
	var landed: Vector2 = rig.camera_offset()
	rig.advance(FRAME)
	var step_after: Vector2 = rig.camera_offset() - landed
	assert_float(step_after.length()).is_greater(1.0)
	assert_float(step_after.normalized().dot(travelling.normalized())).is_greater(0.9)


## A hold is a beat the player reads, so a long one may not freeze dead: the camera keeps
## drifting gently toward where the shot goes next, and the final beat - which has nowhere to
## go - is the one that comes to rest.
func test_a_long_hold_keeps_drifting_instead_of_freezing() -> void:
	var rig: BattleCameraRig = _make_rig()
	rig.sway_pixels = 0.0
	rig.cut_to(Vector2(1080.0, 250.0), 1.24, 0.2, 0.6, 0.2)
	_run(rig, 0.22)
	var early: float = rig.camera_offset().x
	_run(rig, 0.3)
	var later: float = rig.camera_offset().x
	assert_float(absf(later - early)).is_greater(1.0)
	# Toward where the shot goes next, which is home: the drift is an anticipation, not a move.
	assert_float(absf(later)).is_less(absf(early))
	_run(rig, 0.6)
	assert_bool(rig.is_cutting()).is_false()
	assert_bool(_is_identity(rig.unit_transform())).is_true()


## The cinema frame is part of the shot, not a separate overlay: it closes as the camera
## arrives and is open again by the time the picture is home, or a board a player aims at
## wears a black frame nobody asked for.
func test_the_letterbox_closes_with_a_cut_and_opens_on_the_way_home() -> void:
	var rig: BattleCameraRig = _make_rig()
	rig.sway_pixels = 0.0
	assert_float(rig.letterbox_amount()).is_equal_approx(0.0, EPSILON)
	rig.cut_to(Vector2(900.0, 360.0), 1.24, 0.2, 0.2, 0.2)
	_run(rig, 0.25)
	assert_float(rig.letterbox_amount()).is_equal_approx(1.0, EPSILON)
	_run(rig, 0.5)
	assert_float(rig.letterbox_amount()).is_equal_approx(0.0, EPSILON)
	assert_bool(_is_identity(rig.unit_transform())).is_true()


## A release is the move a player catches most often, so it opens the frame on the same
## easing it brings the picture home on - never a fade running on its own clock.
func test_a_release_opens_the_letterbox_with_the_picture() -> void:
	var rig: BattleCameraRig = _make_rig()
	rig.sway_pixels = 0.0
	rig.cut_to(Vector2(1080.0, 250.0), 1.24, 0.2, 0.4, 0.2)
	_run(rig, 0.3)
	assert_float(rig.letterbox_amount()).is_greater(0.5)
	rig.release_to_neutral(0.25)
	assert_float(rig.letterbox_amount()).is_greater(0.5)
	_run(rig, 0.35)
	assert_float(rig.letterbox_amount()).is_equal_approx(0.0, EPSILON)
	assert_bool(_is_identity(rig.unit_transform())).is_true()


## Retargeting is where the picture used to teleport: starting a cut reset its own amount to
## zero, so a second cut began by snapping home and then rising again. Reading the pose back
## instead means the new move leaves from exactly where the old one already was.
func test_retargeting_a_cut_mid_flight_keeps_the_picture_where_it_is() -> void:
	var rig: BattleCameraRig = _make_rig()
	rig.sway_pixels = 0.0
	rig.cut_to(Vector2(1080.0, 250.0), 1.08, 0.2, 0.3, 0.2)
	_run(rig, 0.35)
	assert_bool(rig.is_cutting()).is_true()
	var held: Transform2D = rig.unit_transform()
	var zoom_before: float = rig.zoom()

	rig.cut_to(Vector2(300.0, 420.0), 1.24, 0.18, 0.14, 0.28)
	# The call itself may not move the picture: that frame is the bug this pins shut.
	assert_float((rig.unit_transform().origin - held.origin).length()).is_less(EPSILON)
	assert_float(rig.zoom()).is_equal_approx(zoom_before, EPSILON)
	assert_float(rig.cut_focus().x).is_equal_approx(300.0, EPSILON)
	assert_float(_max_zoom_step(rig, 0.8)).is_less(MAX_ZOOM_STEP)


## An enemy phase chains its cuts with an overlap, so the second and third cuts start while the
## one before is still easing home. None may be dropped - that is a cut the player never sees -
## and none may be replayed from neutral, which is a snap in the middle of the board.
func test_a_chained_turn_glides_from_foe_to_foe_without_a_snap() -> void:
	var rig: BattleCameraRig = _make_rig()
	rig.sway_pixels = 0.0
	rig.cut_to(Vector2(300.0, 360.0), 1.08, 0.18, 0.14, 0.28)
	_run(rig, 0.2)
	rig.cut_to(Vector2(1000.0, 360.0), 1.08, 0.18, 0.14, 0.28)
	assert_float(rig.cut_focus().x).is_equal_approx(1000.0, EPSILON)
	assert_float(_max_zoom_step(rig, 0.2)).is_less(MAX_ZOOM_STEP)

	rig.cut_to(Vector2(340.0, 400.0), 1.08, 0.18, 0.14, 0.28)
	assert_float(rig.cut_focus().x).is_equal_approx(340.0, EPSILON)
	assert_float(_max_zoom_step(rig, 0.4)).is_less(MAX_ZOOM_STEP)
	_run(rig, 1.2)
	assert_bool(rig.is_cutting()).is_false()


## The release is the move a player is most likely to catch, because it is the one that happens
## the moment their turn starts. It has to be an ease, and it has to land: the board is aimable
## on the frame it is over, so a picture still drifting would slide a hit box under the pointer.
func test_release_to_neutral_eases_home_and_lands_exactly() -> void:
	var rig: BattleCameraRig = _make_rig()
	rig.sway_pixels = 0.0
	rig.cut_to(Vector2(1080.0, 250.0), 1.24, 0.2, 0.3, 0.2)
	_run(rig, 0.35)
	assert_bool(_is_identity(rig.unit_transform())).is_false()

	rig.release_to_neutral(0.2)
	# The call itself must not land it: landing it here is exactly the snap this exists to stop.
	assert_bool(_is_identity(rig.unit_transform())).is_false()
	assert_float(_max_zoom_step(rig, 0.3)).is_less(MAX_ZOOM_STEP)
	assert_bool(rig.is_cutting()).is_false()
	assert_bool(_is_identity(rig.unit_transform())).is_true()


## A hit landed a moment before the player's turn would otherwise leave the board shaking under
## the pointer. The release drains the shake on its own clock, so the picture and the shake
## arrive at rest together instead of one outliving the other.
func test_the_shake_is_gone_by_the_frame_the_release_lands() -> void:
	var rig: BattleCameraRig = _make_rig()
	rig.sway_pixels = 0.0
	rig.cut_to(Vector2(1080.0, 250.0), 1.24, 0.2, 0.3, 0.2)
	rig.impact(1.0)
	_run(rig, 0.3)
	assert_float(rig.camera_offset().length()).is_greater(0.5)
	rig.release_to_neutral(0.18)
	_run(rig, 0.3)
	assert_bool(rig.is_cutting()).is_false()
	assert_bool(_is_identity(rig.unit_transform())).is_true()


## The lean is the one move that runs for whole seconds, so it is the one a frame rate would
## visibly change. Closing the distance exponentially means a 30 Hz and a 120 Hz machine are
## showing the same picture halfway through it.
func test_the_lean_settles_at_the_same_rate_however_the_clock_is_split() -> void:
	var coarse: BattleCameraRig = _make_rig()
	var fine: BattleCameraRig = _make_rig()
	for rig: BattleCameraRig in [coarse, fine]:
		rig.sway_pixels = 0.0
		rig.lean_toward_enemies(true)
	_run_at(coarse, 30.0, 0.5)
	_run_at(fine, 120.0, 0.5)
	assert_float(coarse.camera_offset().y).is_equal_approx(fine.camera_offset().y, 0.1)
	assert_float(coarse.camera_offset().y).is_greater(BattleCameraRig.TURN_LEAN.y * 0.5)
#endregion
