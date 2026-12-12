class_name BattleCameraRig
extends RefCounted
## The camera behind the multi-plane battle stage: one resting pose, a short list of poses a
## shot travels through, and the per-depth transform each plane asks for.
##
## The whole idea is one number. A plane at `depth` 0 never moves, 1.0 travels with the
## camera, and above 1.0 slides past it, so distance comes from arithmetic rather than from
## hand-placed art.
##
## A shot is a list of poses rather than a curve, which is what makes it interruptible:
## whatever is in flight is read back as the pose the next move starts from, so an Ultimate
## following a skill - or the third enemy of a chained turn - glides from where the picture
## actually is instead of snapping home first.
##
## `release_to_neutral()` is what a board that is about to be aimable asks for: it lands the
## picture exactly where it was authored, and drains the shake by the same clock, so a click
## is never aimed at something still sliding. Hard teleports are left to `settle_now()`.
## Pure on purpose: no nodes, no tweens, no randomness - time goes in through `advance()`.

#region Constants
## The largest distance the camera can ever be from neutral, in viewport pixels. A plane
## is sized against this so a cut toward a corner unit never runs out of art at the edge.
const MAX_TRAVEL: float = 560.0
## How a plane's magnification follows its depth. A camera zoom is a dolly here: the far
## planes gain almost nothing and the foreground gains the most, which is what turns a
## flat scale-up into depth. Clamped so no plane is ever magnified below a quarter of the
## cut or above one and a half times it.
const DEPTH_ZOOM_SLOPE: float = 0.75
const DEPTH_ZOOM_BIAS: float = 0.25
const DEPTH_ZOOM_MIN: float = 0.25
const DEPTH_ZOOM_MAX: float = 1.5
## The idle breathing: how far the far plane wanders, and how slowly.
const IDLE_SWAY_PIXELS: float = 5.0
const IDLE_SWAY_RATE_X: float = 0.19
const IDLE_SWAY_RATE_Y: float = 0.13
const IDLE_SWAY_VERTICAL_RATIO: float = 0.55
## How far the planes lean toward the enemy row while its phase plays, and how fast they
## close that distance. Small on purpose: this is the stage breathing with the turn, not a
## whip-pan. The rate is per second and applied through an exponential, so a 30 Hz and a
## 144 Hz machine arrive on the same beat.
const TURN_LEAN: Vector2 = Vector2(0.0, 18.0)
const TURN_LEAN_FOLLOW: float = 2.2
## A hit's punch: the shake amplitude at full trauma, its frequency, and how fast trauma
## bleeds away. Trauma is squared before it is applied, so a hard hit snaps and a graze
## only breathes.
const SHAKE_PIXELS: float = 11.0
const SHAKE_FREQUENCY: float = 26.0
const TRAUMA_DECAY: float = 1.9
#endregion

#region Public Variables
## Pixels the idle drift may wander. Zero freezes the background for a player who asked
## for reduced motion.
var sway_pixels: float = IDLE_SWAY_PIXELS
## The lean the enemy phase produces. Zero disables it for a player who asked for calm.
var turn_lean_range: Vector2 = TURN_LEAN
#endregion

#region Private Variables
var _viewport: Vector2 = Vector2(1280.0, 720.0)
var _elapsed: float = 0.0
var _lean_active: bool = false
var _turn_smooth: Vector2 = Vector2.ZERO
var _shake_trauma: float = 0.0
# How fast trauma is bleeding out. A release raises it so the shake is gone by the frame the
# board becomes aimable, rather than leaving a hit box drifting under the pointer.
var _shake_drain: float = TRAUMA_DECAY
# The pose the picture is in right now: the only state a shot interpolates from.
var _pose_offset: Vector2 = Vector2.ZERO
var _pose_zoom: float = 1.0
var _pose_vignette: float = 0.0
var _shot_keys: Array[CameraKeyframe] = []
var _shot_index: int = 0
var _shot_clock: float = 0.0
var _shot_from_offset: Vector2 = Vector2.ZERO
var _shot_from_zoom: float = 1.0
var _shot_from_vignette: float = 0.0
var _shot_aim: Vector2 = Vector2.ZERO
#endregion


#region Lifecycle Methods
## Binds the rig to the viewport its numbers are measured in.
func setup(viewport: Vector2) -> void:
	set_viewport(viewport)
#endregion


#region Public Methods
## Moves the rig to a new viewport, keeping the resting pose. Called when the window or the
## letterbox changes, so a shot still lands on the right point.
func set_viewport(viewport: Vector2) -> void:
	_viewport = Vector2(maxf(viewport.x, 1.0), maxf(viewport.y, 1.0))


## The middle of the viewport, which every transform here is measured from.
func centre() -> Vector2:
	return _viewport * 0.5


## Advances the clock by one frame: the shot in flight, the trauma bleed and the turn lean.
func advance(delta: float) -> void:
	var step: float = maxf(delta, 0.0)
	_elapsed += step
	_shake_trauma = maxf(0.0, _shake_trauma - step * _shake_drain)
	if is_zero_approx(_shake_trauma):
		_shake_drain = TRAUMA_DECAY
	_advance_shot(step)
	_advance_lean(step)


## Starts a shot: a short list of poses, played in order from wherever the picture is now.
## A running shot is not stopped first, it is *read*: the current pose becomes the pose the
## new shot leaves from, so a retarget never teleports through neutral to get going.
## @param keys - the poses, in order; an empty list lands the picture at rest
## @param aim - the point the shot is aimed at, reported by `cut_focus()`
func play_shot(keys: Array[CameraKeyframe], aim: Vector2) -> void:
	_shot_keys.clear()
	for key: CameraKeyframe in keys:
		if key != null:
			_shot_keys.append(key)
	_shot_aim = aim
	_shot_index = 0
	_shot_clock = 0.0
	_shake_drain = TRAUMA_DECAY
	_capture_pose()
	if _shot_keys.is_empty():
		_rest_pose()


## A one-beat shot toward `focus`: rise, hold, and ease home. Kept alongside `play_shot()`
## for a caller that has a point and a zoom rather than a whole script.
## @param target_zoom - the magnification at the deepest point of the move, at least 1.0
func cut_to(focus: Vector2, target_zoom: float, rise: float, hold: float, fall: float) -> void:
	var deep_zoom: float = maxf(target_zoom, 1.0)
	var keys: Array[CameraKeyframe] = [
		CameraKeyframe.make(
			_pose_toward(focus, deep_zoom), deep_zoom, 1.0,
			maxf(rise, 0.0), maxf(hold, 0.0), CameraCue.Ease.ARRIVE
		),
		CameraKeyframe.make(
			Vector2.ZERO, 1.0, 0.0, maxf(fall, 0.0), 0.0, CameraCue.Ease.GLIDE
		),
	]
	play_shot(keys, focus)


## Eases the picture home from wherever it is, draining the shake by the same clock so the
## two arrive at rest together. This is what a board that is about to be aimable asks for;
## `settle_now()` is the hard version, for a reset that must not be watched.
## @param duration - seconds the ease home may take; 0 lands it on this frame
func release_to_neutral(duration: float) -> void:
	if duration <= 0.0:
		settle_now()
		return
	var home: Array[CameraKeyframe] = [
		CameraKeyframe.make(
			Vector2.ZERO, 1.0, 0.0, duration, 0.0, CameraCue.Ease.GLIDE
		),
	]
	play_shot(home, _shot_aim)
	# Measured against the release rather than the shipped decay, so a hit landed a moment
	# ago is gone by the frame the player gets the board back.
	_shake_drain = maxf(TRAUMA_DECAY, _shake_trauma / duration)


## Adds a shake. Trauma accumulates and is capped at 1.0, so a flurry of hits reads as one
## long shake rather than as a seizure.
func impact(strength: float) -> void:
	_shake_trauma = minf(1.0, _shake_trauma + clampf(strength, 0.0, 1.0))


## Drops every camera move a unit can feel at once - the shot and the shake - and releases
## the turn lean. A teleport, so it is for a reset or a cutscene, never for gameplay: a
## board handed back to the player takes `release_to_neutral()` instead.
func settle_now() -> void:
	_clear_shot()
	_rest_pose()
	_shake_trauma = 0.0
	_shake_drain = TRAUMA_DECAY
	_lean_active = false


## Puts the resting state (and the clock) back, for a fresh run on the same rig.
func reset() -> void:
	settle_now()
	_elapsed = 0.0
	_turn_smooth = Vector2.ZERO


## Leans the planes toward the enemy row while its phase plays, and releases them when the
## player's own phase begins. The board itself never moves: only the planes take this.
## @param active - whether an enemy is the side acting right now
func lean_toward_enemies(active: bool) -> void:
	_lean_active = active


## Whether a shot is still playing.
func is_cutting() -> bool:
	return not _shot_keys.is_empty()


## Seconds until the picture comes to rest, 0 when it already has. What a caller waits for
## before it hands the board back.
func shot_time_left() -> float:
	if _shot_keys.is_empty():
		return 0.0
	var left: float = 0.0
	for index: int in range(_shot_index, _shot_keys.size()):
		var key: CameraKeyframe = _shot_keys[index]
		var spent: float = _shot_clock if index == _shot_index else 0.0
		left += maxf(key.duration() - spent, 0.0)
	return left


## How far the corners are darkened, 0 at rest and 1 at the deepest beat. The stage dims by
## this, so the vignette and the zoom arrive together.
func focus_amount() -> float:
	return _pose_vignette


## The camera's magnification, 1.0 at rest.
func zoom() -> float:
	return _pose_zoom


## How far the background planes have moved from neutral, drift included.
func camera_offset() -> Vector2:
	return _drift_offset() + _picture_offset()


## How far one plane has moved: the whole camera move, weighted by how near it is.
func plane_offset(layer: StageLayerDef) -> Vector2:
	if layer == null:
		return Vector2.ZERO
	return camera_offset() * layer.depth


## How much one plane is magnified on top of its authored scale.
func plane_zoom(layer: StageLayerDef) -> float:
	if layer == null:
		return zoom()
	var bias: float = clampf(
		layer.depth * DEPTH_ZOOM_SLOPE + DEPTH_ZOOM_BIAS, DEPTH_ZOOM_MIN, DEPTH_ZOOM_MAX
	)
	return 1.0 + (zoom() - 1.0) * bias


## The transform the unit row's Control layer wears. Exactly the identity while the board
## is at rest, which is what keeps every hit box where the player last saw it.
func unit_transform() -> Transform2D:
	var scale: float = zoom()
	var origin: Vector2 = centre() * (1.0 - scale) + _picture_offset()
	return Transform2D(0.0, Vector2(scale, scale), 0.0, origin)


## The point the shot in flight is aimed at, so a caller can check the picture is centred
## on the unit it asked for.
func cut_focus() -> Vector2:
	return _shot_aim
#endregion


#region Private Methods
# One pass per beat, so a frame long enough to span two beats still lands on an exact pose
# instead of skipping one.
func _advance_shot(step: float) -> void:
	if _shot_keys.is_empty():
		_rest_pose()
		return
	var remaining: float = step
	for _pass: int in _shot_keys.size() + 1:
		if _shot_keys.is_empty() or remaining <= 0.0:
			break
		var key: CameraKeyframe = _shot_keys[_shot_index]
		var total: float = key.duration()
		if total <= 0.0:
			_land_on(key)
			_step_key()
			continue
		var left: float = total - _shot_clock
		if remaining < left:
			_shot_clock += remaining
			_blend_into(key, _shot_clock)
			remaining = 0.0
		else:
			remaining -= left
			_land_on(key)
			_step_key()
	if _shot_keys.is_empty():
		_rest_pose()


func _blend_into(key: CameraKeyframe, elapsed: float) -> void:
	var t: float = 1.0 if key.travel <= 0.0 else clampf(elapsed / key.travel, 0.0, 1.0)
	var eased: float = _shape(key.ease, t)
	_pose_offset = _shot_from_offset.lerp(key.offset, eased)
	_pose_zoom = lerpf(_shot_from_zoom, key.zoom, eased)
	_pose_vignette = lerpf(_shot_from_vignette, key.vignette, eased)


func _land_on(key: CameraKeyframe) -> void:
	_pose_offset = key.offset
	_pose_zoom = key.zoom
	_pose_vignette = key.vignette


func _step_key() -> void:
	_shot_index += 1
	_shot_clock = 0.0
	if _shot_index >= _shot_keys.size():
		_clear_shot()
		return
	_capture_pose()


func _capture_pose() -> void:
	_shot_from_offset = _pose_offset
	_shot_from_zoom = _pose_zoom
	_shot_from_vignette = _pose_vignette


func _rest_pose() -> void:
	_pose_offset = Vector2.ZERO
	_pose_zoom = 1.0
	_pose_vignette = 0.0


func _clear_shot() -> void:
	_shot_keys.clear()
	_shot_index = 0
	_shot_clock = 0.0


# Where the picture sits when `focus` is brought to the middle of the screen at `scale`.
func _pose_toward(focus: Vector2, scale: float) -> Vector2:
	return (centre() - focus) * scale


# ARRIVE launches at full speed and settles, which reads as a camera cutting in; GLIDE is
# soft at both ends, which is a pan across the board and the ease home.
func _shape(ease_mode: CameraCue.Ease, t: float) -> float:
	var clamped: float = clampf(t, 0.0, 1.0)
	if ease_mode == CameraCue.Ease.ARRIVE:
		var inverted: float = 1.0 - clamped
		return 1.0 - inverted * inverted * inverted
	return clamped * clamped * (3.0 - 2.0 * clamped)


# Read every frame rather than latched when the call arrives, so a player who turns reduced
# motion on mid-lean stops at once instead of gliding home after asking for calm. A zero
# range is the stage saying the lean is off, and a lean that is off has nothing to ease out
# of: snapping is what keeps a calm picture calm.
func _advance_lean(step: float) -> void:
	var target: Vector2 = turn_lean_range if _lean_active else Vector2.ZERO
	if turn_lean_range == Vector2.ZERO:
		_turn_smooth = target
		return
	# Exponential rather than linear in `step`: a 30 Hz and a 144 Hz machine settle on the
	# same beat, and the lean is far too slow to be the one thing frame rate changes.
	var blend: float = clampf(1.0 - exp(-TURN_LEAN_FOLLOW * step), 0.0, 1.0)
	_turn_smooth = _turn_smooth.lerp(target, blend)


# The breathing background and the turn lean. Planes only: see the class note.
func _drift_offset() -> Vector2:
	var sway: Vector2 = Vector2.ZERO
	if sway_pixels > 0.0:
		sway = Vector2(
			sin(_elapsed * IDLE_SWAY_RATE_X) * sway_pixels,
			cos(_elapsed * IDLE_SWAY_RATE_Y) * sway_pixels * IDLE_SWAY_VERTICAL_RATIO
		)
	return sway + _turn_smooth


# The camera move the units share: the punch of a hit, and the pose the shot is in. The pose
# is stored already scaled - `_pose_toward()` multiplies the travel by the zoom once - so a
# move never re-multiplies it and whips at the end of every beat.
func _picture_offset() -> Vector2:
	var shake: Vector2 = Vector2.ZERO
	if _shake_trauma > 0.0:
		var amount: float = _shake_trauma * _shake_trauma
		var phase: float = _elapsed * SHAKE_FREQUENCY
		shake = Vector2(sin(phase), sin(phase * 1.7 + 1.3)) * (amount * SHAKE_PIXELS)
	return shake + _pose_offset
#endregion


