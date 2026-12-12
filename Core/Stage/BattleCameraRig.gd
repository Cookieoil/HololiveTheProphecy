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
## A hit's punch: how far the picture jitters away at full trauma, how fast that jitter
## changes direction, and how quickly trauma bleeds away. Trauma is squared before it is
## applied, so a hard hit snaps and a graze only breathes.
const SHAKE_PIXELS: float = 10.0
const SHAKE_FREQUENCY: float = 30.0
const TRAUMA_DECAY: float = 2.6
## The recoil a hit throws along the line the blow travelled: how far, the rate it swings
## back at, and how fast that swing dies. A kick is what makes a hit read as force; jitter
## alone reads as a dropped frame.
const IMPACT_KICK_PIXELS: float = 8.0
const IMPACT_KICK_RATE: float = 58.0
const IMPACT_KICK_DECAY: float = 15.0
## The most a single hit may move the picture, so a frame is never unreadable. Jitter is a
## figure on both axes, hence the diagonal.
const MAX_IMPACT_PIXELS: float = SHAKE_PIXELS * 1.4143 + IMPACT_KICK_PIXELS
## How far a hit rocks and magnifies the picture. Both tiny: they exist to make a punch
## tactile rather than to be noticed.
const SHAKE_ROTATION: float = 0.012
const SHAKE_ZOOM: float = 0.009
## How front-weighted an ARRIVE beat is. Above 1.0 the move covers most of its distance
## early and then eases for the rest, which is the shape a camera cut has; the smootherstep
## it is composed with still leaves at rest, so the cut never starts with a lurch. Kept barely
## above 1: a beat of a second or more should dolly at an even speed, where a heavier front load
## would sprint off the mark and then crawl into the pose - the lurch this curve exists to avoid.
const ARRIVE_LEAD: float = 1.08
## The bump a retarget's carried momentum rides is `CARRY_REACH * t * (1 - t)^3`: it peaks at
## CARRY_PEAK a quarter of the way into the new beat, so the picture leaves at about four fifths
## of the speed it already had and is eased into the new pose rather than snapped onto it.
const CARRY_REACH: float = 0.8
const CARRY_PEAK: float = 0.10547
## The most a retarget may overshoot the pose it was aimed at, as a share of the distance that
## move had to cover. The carried speed is capped against it, so a flurried input cannot turn a
## hand-off into a bounce.
const CARRY_OVERSHOOT: float = 0.12
## The shortest hold that keeps drifting. A hold is a beat the player reads, and a long one that
## froze would read as the camera having stopped rather than as the picture settling.
const HOLD_DRIFT_SECONDS: float = 0.28
## How far into the next pose a long hold drifts: an anticipation pan, not a move of its own.
const HOLD_DRIFT_SHARE: float = 0.12
#endregion

#region Public Variables
## Pixels the idle drift may wander. Zero freezes the background for a player who asked
## for reduced motion.
var sway_pixels: float = IDLE_SWAY_PIXELS
## The lean the enemy phase produces. Zero disables it for a player who asked for calm.
var turn_lean_range: Vector2 = TURN_LEAN
## How fast a shot plays against real time. Raised with the player's Battle Speed so the move
## still ends inside the animation it frames instead of outliving it and being cut off; the
## idle sway and the trauma bleed keep the clock they were tuned on either way.
var shot_speed: float = 1.0
#endregion

#region Private Variables
var _viewport: Vector2 = Vector2(1280.0, 720.0)
var _elapsed: float = 0.0
var _lean_active: bool = false
var _turn_smooth: Vector2 = Vector2.ZERO
var _shake_trauma: float = 0.0
# The swing a hit threw the picture into and how fast it bleeds, recoil and all.
var _kick: Vector2 = Vector2.ZERO
var _kick_clock: float = 0.0
var _kick_decay: float = IMPACT_KICK_DECAY
# Bumped on every hit so no two blows jitter the picture the same way.
var _hit_seed: float = 0.0
var _shake_drain: float = TRAUMA_DECAY
# The pose the picture is in right now: the only state a shot interpolates from.
var _pose_offset: Vector2 = Vector2.ZERO
var _pose_zoom: float = 1.0
var _pose_vignette: float = 0.0
var _pose_letterbox: float = 0.0
var _shot_keys: Array[CameraKeyframe] = []
var _shot_index: int = 0
var _shot_clock: float = 0.0
var _shot_from_offset: Vector2 = Vector2.ZERO
var _shot_from_zoom: float = 1.0
var _shot_from_vignette: float = 0.0
var _shot_from_letterbox: float = 0.0
var _shot_aim: Vector2 = Vector2.ZERO
var _velocity_offset: Vector2 = Vector2.ZERO
var _velocity_zoom: float = 0.0
var _velocity_vignette: float = 0.0
var _velocity_letterbox: float = 0.0
var _carry_offset: Vector2 = Vector2.ZERO
var _carry_zoom: float = 0.0
var _carry_vignette: float = 0.0
var _carry_letterbox: float = 0.0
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
	_bleed_kick(step)
	if is_zero_approx(_shake_trauma):
		_shake_drain = TRAUMA_DECAY
		_kick_decay = IMPACT_KICK_DECAY
	_advance_shot(step * maxf(shot_speed, 1.0))
	_advance_lean(step)


## Starts a shot: a short list of poses, played in order from wherever the picture is now.
## A running shot is not stopped first, it is *read*: the current pose becomes the pose the
## new shot leaves from, and the speed it was travelling at is carried in with it (CARRY_REACH),
## so a retarget never teleports through neutral or brakes to a stop to get going.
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
	_clamp_carry()
	_capture_pose()
	if _shot_keys.is_empty():
		_rest_pose()


## A one-beat shot toward `focus`: rise, hold, and ease home. Kept alongside `play_shot()`
## for a caller that has a point and a zoom rather than a whole script.
## @param target_zoom - the magnification at the deepest point of the move, at least 1.0
## @param letterbox - how far the cinema bars close over the deepest beat
func cut_to(
	focus: Vector2, target_zoom: float, rise: float, hold: float, fall: float,
	letterbox: float = 1.0
) -> void:
	var deep_zoom: float = maxf(target_zoom, 1.0)
	var keys: Array[CameraKeyframe] = [
		CameraKeyframe.make(
			_pose_toward(focus, deep_zoom), deep_zoom, 1.0,
			maxf(rise, 0.0), maxf(hold, 0.0), CameraCue.Ease.ARRIVE, letterbox
		),
		CameraKeyframe.make(
			Vector2.ZERO, 1.0, 0.0, maxf(fall, 0.0), 0.0, CameraCue.Ease.GLIDE
		),
	]
	play_shot(keys, focus)


## Eases the picture home from wherever it is, drains the shake and opens the cinema bars
## by the same clock so all of it arrives at rest together. This is what a board that is
## about to be aimable asks for; `settle_now()` is the hard version, for a reset that must
## not be watched.
## @param duration - seconds the ease home may take; 0 lands it on this frame
func release_to_neutral(duration: float) -> void:
	if duration <= 0.0:
		settle_now()
		return
	# A pose already home has no move to undo, but it may still be shaking: drain either way.
	if is_cutting() or not _is_at_rest():
		var home: Array[CameraKeyframe] = [
			CameraKeyframe.make(
				Vector2.ZERO, 1.0, 0.0, duration, 0.0, CameraCue.Ease.GLIDE
			),
		]
		play_shot(home, _shot_aim)
	# Measured against the release rather than the shipped decay, so a hit landed a moment
	_shake_drain = maxf(TRAUMA_DECAY, _shake_trauma / duration)
	_kick_decay = maxf(IMPACT_KICK_DECAY, 6.0 / duration)


## Adds a hit's punch, thrown along the line the blow travelled. Trauma accumulates and is
## capped at 1.0, so a flurry of hits reads as one long shake rather than as a seizure.
## @param direction - the line the blow travelled, from the striker to what it hit; a zero
## vector kicks horizontally, because a vertical-only kick reads as a dropped frame
func impact(strength: float, direction: Vector2 = Vector2.ZERO) -> void:
	var amount: float = clampf(strength, 0.0, 1.0)
	_shake_trauma = minf(1.0, _shake_trauma + amount)
	_hit_seed += 1.0
	_kick = _kick_line(direction) * (amount * IMPACT_KICK_PIXELS)
	_kick_clock = 0.0
	_kick_decay = IMPACT_KICK_DECAY


## Drops every camera move a unit can feel at once - the shot and the shake - and releases
## the turn lean. A teleport, so it is for a reset or a cutscene, never for gameplay: a
## board handed back to the player takes `release_to_neutral()` instead.
func settle_now() -> void:
	_clear_shot()
	_rest_pose()
	_shake_trauma = 0.0
	_shake_drain = TRAUMA_DECAY
	_kick = Vector2.ZERO
	_kick_decay = IMPACT_KICK_DECAY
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


## Whether anything a player can see is still moving: a shot, a shake or a recoil. This is
## what a caller waits for before it hands the board back.
func is_moving() -> bool:
	return is_cutting() or _shake_trauma > 0.0 or not _kick.is_zero_approx()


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
	return left / maxf(shot_speed, 1.0)


## How far the corners are darkened, 0 at rest and 1 at the deepest beat. The stage dims by
## this, so the vignette and the zoom arrive together.
func focus_amount() -> float:
	return _pose_vignette


## How far the cinema bars are closed over the picture, 0 at rest and 1 at the deepest beat.
## The stage draws them, so the frame arrives with the cut and is gone when the board is.
func letterbox_amount() -> float:
	return _pose_letterbox


## How far a hit has rocked the picture, in radians. Zero at rest, so a board a player aims
## at is never tilted.
func shake_rotation() -> float:
	var amount: float = _shake_trauma * _shake_trauma
	if amount <= 0.0:
		return 0.0
	return _noise_signed(_shake_phase() * 0.61 + 7.3) * amount * SHAKE_ROTATION


## The camera's magnification, 1.0 at rest.
func zoom() -> float:
	return _pose_zoom + _shake_zoom()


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
	return Transform2D(shake_rotation(), Vector2(scale, scale), 0.0, origin)


## The point the shot in flight is aimed at, so a caller can check the picture is centred
## on the unit it asked for.
func cut_focus() -> Vector2:
	return _shot_aim
#endregion


#region Private Methods
func _advance_shot(step: float) -> void:
	var before_offset: Vector2 = _pose_offset
	var before_zoom: float = _pose_zoom
	var before_vignette: float = _pose_vignette
	var before_letterbox: float = _pose_letterbox
	_step_shot(step)
	_track_velocity(step, before_offset, before_zoom, before_vignette, before_letterbox)
	# The planes are sized against MAX_TRAVEL, so a pose past it would slide art off the frame.
	_pose_offset = _pose_offset.limit_length(MAX_TRAVEL)


# One pass per beat, so a frame long enough to span two beats still lands on an exact pose.
func _step_shot(step: float) -> void:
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
			_drift_through_hold(key, key.duration())
			_step_key()
	if _shot_keys.is_empty():
		_rest_pose()


func _blend_into(key: CameraKeyframe, elapsed: float) -> void:
	var t: float = 1.0 if key.travel <= 0.0 else clampf(elapsed / key.travel, 0.0, 1.0)
	var eased: float = _shape(key.ease, t)
	_pose_offset = _shot_from_offset.lerp(key.offset, eased)
	_pose_zoom = lerpf(_shot_from_zoom, key.zoom, eased)
	_pose_vignette = lerpf(_shot_from_vignette, key.vignette, eased)
	_pose_letterbox = lerpf(_shot_from_letterbox, key.letterbox, eased)
	_carry_into(key, t)
	_drift_through_hold(key, elapsed)


func _land_on(key: CameraKeyframe) -> void:
	_pose_offset = key.offset
	_pose_zoom = key.zoom
	_pose_vignette = key.vignette
	_pose_letterbox = key.letterbox


func _step_key() -> void:
	_shot_index += 1
	_shot_clock = 0.0
	_drop_carry()
	if _shot_index >= _shot_keys.size():
		_clear_shot()
		return
	_capture_pose()


func _capture_pose() -> void:
	_shot_from_offset = _pose_offset
	_shot_from_zoom = _pose_zoom
	_shot_from_vignette = _pose_vignette
	_shot_from_letterbox = _pose_letterbox


func _rest_pose() -> void:
	_pose_offset = Vector2.ZERO
	_pose_zoom = 1.0
	_pose_vignette = 0.0
	_pose_letterbox = 0.0


func _clear_shot() -> void:
	_shot_keys.clear()
	_shot_index = 0
	_shot_clock = 0.0
	_drop_carry()


func _drop_carry() -> void:
	_carry_offset = Vector2.ZERO
	_carry_zoom = 0.0
	_carry_vignette = 0.0
	_carry_letterbox = 0.0


func _carry_into(key: CameraKeyframe, t: float) -> void:
	if _shot_index != 0 or key.travel <= 0.0:
		return
	var bump: float = CARRY_REACH * t * pow(1.0 - t, 3.0)
	if bump <= 0.0:
		return
	_pose_offset += _carry_offset * bump
	_pose_zoom = maxf(0.01, _pose_zoom + _carry_zoom * bump)
	_pose_vignette = clampf(_pose_vignette + _carry_vignette * bump, 0.0, 1.0)
	_pose_letterbox = clampf(_pose_letterbox + _carry_letterbox * bump, 0.0, 1.0)


func _drift_through_hold(key: CameraKeyframe, elapsed: float) -> void:
	if key.hold < HOLD_DRIFT_SECONDS or _shot_index + 1 >= _shot_keys.size():
		return
	var into: float = elapsed - key.travel
	if into <= 0.0:
		return
	var progress: float = clampf(into / key.hold, 0.0, 1.0)
	var weight: float = progress * progress * HOLD_DRIFT_SHARE
	var next: CameraKeyframe = _shot_keys[_shot_index + 1]
	_pose_offset += (next.offset - key.offset) * weight
	_pose_zoom += (next.zoom - key.zoom) * weight


func _track_velocity(
	step: float,
	before_offset: Vector2,
	before_zoom: float,
	before_vignette: float,
	before_letterbox: float
) -> void:
	if step <= 0.0:
		_velocity_offset = Vector2.ZERO
		_velocity_zoom = 0.0
		_velocity_vignette = 0.0
		_velocity_letterbox = 0.0
		return
	_velocity_offset = (_pose_offset - before_offset) / step
	_velocity_zoom = (_pose_zoom - before_zoom) / step
	_velocity_vignette = (_pose_vignette - before_vignette) / step
	_velocity_letterbox = (_pose_letterbox - before_letterbox) / step


func _clamp_carry() -> void:
	_drop_carry()
	if _shot_keys.is_empty():
		return
	var first: CameraKeyframe = _shot_keys[0]
	var travel: float = first.travel
	_carry_offset = _bounded_carry_vector(
		_velocity_offset, first.offset - _pose_offset, travel
	)
	_carry_zoom = _bounded_carry(_velocity_zoom, first.zoom - _pose_zoom, travel)
	_carry_vignette = _bounded_carry(
		_velocity_vignette, first.vignette - _pose_vignette, travel
	)
	_carry_letterbox = _bounded_carry(
		_velocity_letterbox, first.letterbox - _pose_letterbox, travel
	)


static func _bounded_carry(velocity: float, gap: float, travel: float) -> float:
	if travel <= 0.0 or is_zero_approx(gap):
		return 0.0
	var ceiling: float = CARRY_OVERSHOOT * absf(gap) / (CARRY_PEAK * CARRY_REACH)
	return clampf(velocity, -ceiling, ceiling)


static func _bounded_carry_vector(velocity: Vector2, gap: Vector2, travel: float) -> Vector2:
	if travel <= 0.0 or gap.is_zero_approx():
		return Vector2.ZERO
	return velocity.limit_length(CARRY_OVERSHOOT * gap.length() / (CARRY_PEAK * CARRY_REACH))


# Where the picture sits when `focus` is brought to the middle of the screen at `scale`.
func _pose_toward(focus: Vector2, scale: float) -> Vector2:
	return (centre() - focus) * scale


func _is_at_rest() -> bool:
	return _pose_offset.is_zero_approx() and is_equal_approx(_pose_zoom, 1.0) \
		and is_zero_approx(_pose_vignette) and is_zero_approx(_pose_letterbox)


# Both curves leave and arrive at rest; ARRIVE is front-weighted on top of that, so it
# settles early and eases for the rest - the shape a camera cut has.
func _shape(ease_mode: CameraCue.Ease, t: float) -> float:
	var clamped: float = clampf(t, 0.0, 1.0)
	if ease_mode == CameraCue.Ease.ARRIVE:
		clamped = 1.0 - pow(1.0 - clamped, ARRIVE_LEAD)
	return _smootherstep(clamped)


func _smootherstep(t: float) -> float:
	return t * t * t * (t * (6.0 * t - 15.0) + 10.0)


# Read every frame rather than latched when the call arrives, so turning reduced motion on
# mid-lean stops at once. A zero range means the lean is off, and that snaps rather than
# eases: a calm picture that takes a second to become calm is the tiring thing itself.
func _advance_lean(step: float) -> void:
	var target: Vector2 = turn_lean_range if _lean_active else Vector2.ZERO
	if turn_lean_range == Vector2.ZERO:
		_turn_smooth = target
		return
	# Exponential in `step`, so a 30 Hz and a 144 Hz machine settle on the same beat.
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


# The camera move the units share: the punch, and the pose the shot is in - already scaled.
func _picture_offset() -> Vector2:
	return _shake_offset() + _pose_offset


# The punch: a recoil thrown along the line the blow travelled, plus jitter drawn from value
# noise. Two incommensurate sines trace the same figure-eight on every hit.
func _shake_offset() -> Vector2:
	var amount: float = _shake_trauma * _shake_trauma
	var offset: Vector2 = Vector2(
		_noise_signed(_shake_phase()), _noise_signed(_shake_phase() * 1.37 + 41.7)
	) * (amount * SHAKE_PIXELS)
	if not _kick.is_zero_approx():
		offset += _kick * (exp(-_kick_clock * _kick_decay) * sin(_kick_clock * IMPACT_KICK_RATE))
	return offset


func _shake_zoom() -> float:
	var amount: float = _shake_trauma * _shake_trauma
	if amount <= 0.0:
		return 0.0
	return _noise_signed(_shake_phase() * 0.41 + 3.1) * amount * SHAKE_ZOOM


func _shake_phase() -> float:
	return _elapsed * SHAKE_FREQUENCY + _hit_seed * 17.0


func _bleed_kick(step: float) -> void:
	if _kick.is_zero_approx():
		return
	_kick_clock += step
	if exp(-_kick_clock * _kick_decay) * IMPACT_KICK_PIXELS < 0.05:
		_kick = Vector2.ZERO


func _kick_line(direction: Vector2) -> Vector2:
	if not direction.is_zero_approx():
		return direction.normalized()
	return Vector2(1.0 if fposmod(_hit_seed, 2.0) < 1.0 else -1.0, 0.0)


# Value noise in [-1, 1]: a hash at each whole step, smoothed into a curve. Deterministic
# from the clock and the hit count, so two hits never jitter the same way.
func _noise_signed(x: float) -> float:
	var cell: float = floorf(x)
	var blend: float = x - cell
	var smooth: float = blend * blend * (3.0 - 2.0 * blend)
	return lerpf(_hash_signed(cell), _hash_signed(cell + 1.0), smooth)


static func _hash_signed(cell: float) -> float:
	return fposmod(sin(cell * 12.9898) * 43758.5453, 2.0) - 1.0
#endregion


