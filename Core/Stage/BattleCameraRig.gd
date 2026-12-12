class_name BattleCameraRig
extends RefCounted
## The camera behind the multi-plane battle stage: one neutral resting state, one
## cinematic zoom cut, and the per-depth transforms each plane asks for.
##
## The whole idea is one number. A plane at `depth` 0 never moves, 1.0 travels with the
## camera, and above 1.0 slides past it. Every camera move is multiplied by that depth, so
## the sense of distance comes from arithmetic rather than from hand-placed sprites.
##
## What the board is NOT given. The unit row is drawn on a Control layer a player aims at,
## so idle drift is deliberately planes-only: the background breathes while the units hold
## still, which keeps every hit box where the player last saw it. A cut, or a hit, moves the
## units too, because that reads as a camera move rather than as the world sliding behind a
## still picture. `unit_transform()` returning exactly the identity while the board is
## aimable is the property Scenes/BattleScene/BattleStage.gd relies on.
##
## Pure on purpose: no nodes, no tweens, no randomness - time goes in through `advance()`
## and numbers come out, so GDTest/StageCameraRigTest.gd pins all of it down headlessly.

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
## How far the planes lean toward the enemy row while its phase plays, and how quickly they
## arrive. Small on purpose: this is the stage breathing with the turn, not a whip-pan.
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
var _cut_running: bool = false
var _cut_elapsed: float = 0.0
var _cut_amount: float = 0.0
var _cut_travel: Vector2 = Vector2.ZERO
var _cut_zoom: float = 1.0
var _cut_rise: float = 0.0
var _cut_hold: float = 0.0
var _cut_fall: float = 0.0
#endregion


#region Lifecycle Methods
## Binds the rig to the viewport its numbers are measured in.
func setup(viewport: Vector2) -> void:
	set_viewport(viewport)
#endregion


#region Public Methods
## Moves the rig to a new viewport, keeping the resting state. Called when the window or
## the letterbox changes, so a cut still lands on the right point.
func set_viewport(viewport: Vector2) -> void:
	_viewport = Vector2(maxf(viewport.x, 1.0), maxf(viewport.y, 1.0))


## The middle of the viewport, which every transform here is measured from.
func centre() -> Vector2:
	return _viewport * 0.5


## Advances the clock by one frame: the cut curve, the trauma bleed and the turn lean.
func advance(delta: float) -> void:
	var step: float = maxf(delta, 0.0)
	_elapsed += step
	_shake_trauma = maxf(0.0, _shake_trauma - step * TRAUMA_DECAY)
	_advance_cut(step)
	_advance_lean(step)


## Starts a zoom cut that brings `focus` to the middle of the screen, holds it, and eases
## back. The three durations are already profile-scaled by the caller: this rig owns the
## shape of the move, not how long a particular player wants it to take.
## @param target_zoom - the magnification at the deepest point of the move, at least 1.0
func cut_to(focus: Vector2, target_zoom: float, rise: float, hold: float, fall: float) -> void:
	_cut_travel = centre() - focus
	_cut_zoom = maxf(target_zoom, 1.0)
	_cut_rise = maxf(rise, 0.0)
	_cut_hold = maxf(hold, 0.0)
	_cut_fall = maxf(fall, 0.0)
	_cut_elapsed = 0.0
	_cut_amount = 0.0
	_cut_running = true


## Adds a shake. Trauma accumulates and is capped at 1.0, so a flurry of hits reads as one
## long shake rather than as a seizure.
func impact(strength: float) -> void:
	_shake_trauma = minf(1.0, _shake_trauma + clampf(strength, 0.0, 1.0))


## Drops every camera move a unit can feel at once - the cut and the shake - and releases
## the turn lean, which then eases home. Called the moment the board becomes aimable again:
## a player must never be aiming at a unit that is still sliding.
func settle_now() -> void:
	_cut_running = false
	_cut_elapsed = 0.0
	_cut_amount = 0.0
	_shake_trauma = 0.0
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


## Whether a cut is still rising, holding or falling back.
func is_cutting() -> bool:
	return _cut_running


## How far through its curve the cut is, 0 at rest and 1 at the deepest point. The stage
## dims the corners by this, so the vignette and the zoom arrive together.
func focus_amount() -> float:
	return _cut_amount


## The camera's magnification, 1.0 at rest.
func zoom() -> float:
	return lerpf(1.0, _cut_zoom, _cut_amount)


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


## The point a running cut is aimed at, so a caller can check the cut is centred on the
## unit it asked for.
func cut_focus() -> Vector2:
	return centre() - _cut_travel
#endregion
#region Private Methods
func _advance_cut(step: float) -> void:
	if not _cut_running:
		_cut_amount = 0.0
		return
	_cut_elapsed += step
	if _cut_elapsed >= _cut_rise + _cut_hold + _cut_fall:
		_cut_running = false
		_cut_amount = 0.0
		return
	_cut_amount = _cut_strength(_cut_elapsed)


# Rise, hold, fall. The rise and the fall are eased so neither edge of the move has a
# corner in it; the hold is flat, which is the beat the player actually reads.
func _cut_strength(elapsed: float) -> float:
	if _cut_rise > 0.0 and elapsed < _cut_rise:
		return _ease(elapsed / _cut_rise)
	var into_hold: float = elapsed - _cut_rise
	if into_hold < _cut_hold:
		return 1.0
	if _cut_fall <= 0.0:
		return 0.0
	return 1.0 - _ease(clampf((into_hold - _cut_hold) / _cut_fall, 0.0, 1.0))


# Smoothstep, so a cut leaves and arrives at rest.
func _ease(t: float) -> float:
	var clamped: float = clampf(t, 0.0, 1.0)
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
	_turn_smooth = _turn_smooth.lerp(target, clampf(step * TURN_LEAN_FOLLOW, 0.0, 1.0))


# The breathing background and the turn lean. Planes only: see the class note.
func _drift_offset() -> Vector2:
	var sway: Vector2 = Vector2.ZERO
	if sway_pixels > 0.0:
		sway = Vector2(
			sin(_elapsed * IDLE_SWAY_RATE_X) * sway_pixels,
			cos(_elapsed * IDLE_SWAY_RATE_Y) * sway_pixels * IDLE_SWAY_VERTICAL_RATIO
		)
	return sway + _turn_smooth


# The camera move the units share: the punch of a hit, and the cut. Both are framed around
# the viewport centre, and the cut's travel is multiplied by the zoom so the point that was
# asked for lands exactly on the middle of the screen at the deepest part of the move.
func _picture_offset() -> Vector2:
	var shake: Vector2 = Vector2.ZERO
	var trauma: float = _shake_trauma
	if trauma > 0.0:
		var amount: float = trauma * trauma
		var phase: float = _elapsed * SHAKE_FREQUENCY
		shake = Vector2(sin(phase), sin(phase * 1.7 + 1.3)) * (amount * SHAKE_PIXELS)
	if _cut_amount <= 0.0:
		return shake
	return shake + _cut_travel * _cut_amount * zoom()
#endregion