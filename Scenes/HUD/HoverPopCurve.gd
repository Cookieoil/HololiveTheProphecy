class_name HoverPopCurve
extends RefCounted
## The one hover pop the Moxie orb and the clickable top-bar items share: the first phase
## snaps most of the growth in a few frames, the second glides the rest of the way to the
## hover scale, so a hovered widget lands almost full at once and keeps growing.
##
## `sample` is the pure curve, so a test can read it without a scene; `tween_control` drives
## that same shape through a chained Tween on a widget (a top-bar stat or icon button). A
## reduced-motion player keeps the widget still and still reads the hover in its tint.

#region Constants
## Phase 1 covers SNAP_SHARE of the growth in SNAP_DURATION seconds.
const SNAP_DURATION: float = 0.045
const SNAP_SHARE: float = 0.75
## Phase 2 glides the remaining share over SETTLE_DURATION seconds.
const SETTLE_DURATION: float = 0.22
## A pointer leaving eases the whole growth away over EXIT_DURATION seconds.
const EXIT_DURATION: float = 0.14
## The orb's press dip and its ease back are timed here so the orb's hover is one clock.
const PRESS_DURATION: float = 0.06
## The scale a hovered top-bar widget wears; the orb's own scales live in MoxieOrbUI.
const ICON_HOVER_SCALE: float = 1.10
#endregion


#region Public Methods
## Growth fraction, 0..1, `t` seconds into a hover: a fast snap to SNAP_SHARE, then a slow
## glide to 1.0.
## @param t - seconds since the pointer entered the widget
## @return 0.0 at rest, 1.0 once the pop has landed
static func sample(t: float) -> float:
	if t <= 0.0:
		return 0.0
	if t < SNAP_DURATION:
		var snap: float = t / SNAP_DURATION
		return SNAP_SHARE * (1.0 - (1.0 - snap) * (1.0 - snap))
	var glide: float = clampf(
		(t - SNAP_DURATION) / SETTLE_DURATION, 0.0, 1.0
	)
	var left: float = 1.0 - glide
	return SNAP_SHARE + (1.0 - SNAP_SHARE) * (1.0 - left * left)


## Pops a widget up and tints it (`hover_tint` on `tint_property`), or settles it back down and
## clears the tint, replacing `existing`; `instant` jumps to that end state, reduced motion
## keeps the rest scale, and a widget already up the curve never walks back down it.
## @param target - the widget that scales about its own centre
## @param lit - true to pop it up and tint it, false to settle it back
## @param hover_scale - the scale a lit widget wears
## @return the running tween, or null when the target is already where it was asked to be
static func tween_control(target: Control, lit: bool, hover_scale: float, hover_tint: Color,
		tint_property: String, existing: Tween, instant: bool = false) -> Tween:
	if target == null or not is_instance_valid(target):
		return null
	if existing != null and existing.is_valid():
		existing.kill()
	target.pivot_offset = target.size * 0.5
	target.set(tint_property, hover_tint if lit else Color.WHITE)
	var full_scale: Vector2 = Vector2.ONE * hover_scale
	if AccessibilityProfile.reduced_motion:
		target.scale = Vector2.ONE
		return null
	if instant:
		target.scale = full_scale if lit else Vector2.ONE
		return null

	if not lit:
		if target.scale.is_equal_approx(Vector2.ONE):
			return null
		var exit_tween: Tween = target.create_tween()
		exit_tween.tween_property(
			target, "scale", Vector2.ONE,
			AccessibilityProfile.motion_duration(EXIT_DURATION)
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		return exit_tween
	if is_equal_approx(hover_scale, 1.0) or target.scale.x >= full_scale.x:
		return null
	var snap_scale: Vector2 = Vector2.ONE * lerpf(1.0, hover_scale, SNAP_SHARE)
	var tween: Tween = target.create_tween()
	if target.scale.x < snap_scale.x:
		tween.tween_property(
			target, "scale", snap_scale,
			AccessibilityProfile.motion_duration(SNAP_DURATION)
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(
		target, "scale", full_scale,
		AccessibilityProfile.motion_duration(SETTLE_DURATION)
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return tween
#endregion
