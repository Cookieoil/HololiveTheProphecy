class_name CardMergeMotion
extends RefCounted
## The two-card merge's choreography and its light, as pure functions of time - no nodes, no tweens.
##
## `CardAnimator` owns the tween plumbing and the material; this owns what the numbers are, so a
## merge pose can be sampled at any time (a frozen frame, a test, a replay) without an engine
## running the animation.
##
## The pair closes to one edge and the card it forges leaves that edge on the far winding and turns
## out of it printed side first: the fold ends at +90 and the result takes the seam at -90, the same
## plane edge on, so nothing pops - and the 90 degrees that follow run through the face rather than
## through the back, so no frame of the merge ever shows one.

#region Constants
## Seconds the two plates take to fold into one, before the forged card opens back out.
const CONVERGE_TIME: float = 0.30
## Seconds the forged card takes to turn out of the seam and settle flat.
const REVEAL_TIME: float = 0.22
## Share of the converge the plates spend travelling flat before the fold starts on them.
const FOLD_BEGIN: float = 0.45
## Degrees the plates fold to: edge on, which is also the winding the forged card leaves on.
const SEAM_YAW: float = 90.0
## Degrees the plates lean through as they fold, so the fold is never a flat axis turn.
const FOLD_PITCH: float = 12.0
## Degrees the forged card leans through as it turns out, so the reveal is not a flat axis turn.
const SPIN_PITCH: float = 10.0
## The forged card stamps out of the seam compressed, carries past its resting size and settles at 1.
const STAMP_SQUASH: float = 0.86
const STAMP_OVERSHOOT: float = 1.16
## Shares of the reveal the stamp's growth and its settle are over.
const STAMP_GROW_END: float = 0.30
const STAMP_SETTLE_END: float = 0.78
## Card widths the merge band reaches. The band belongs to a row, so on a single card the raw
## uniforms cut a hard blade; pinned to a full hand's width it is the wash a dealt hand wears.
const BAND_REFERENCE_HAND: int = 5
## Share of the reveal the band's exit fade starts on, so it hands the card back dark.
const BAND_EXIT_FADE_FROM: float = 0.62
#endregion


#region Public Methods
## One frame of the converge's travel: slow, fast, slow, exact 0 at the release point and 1 at the
## seam.
static func converge_travel(u: float) -> float:
	return ease_in_out_cubic(clampf(u, 0.0, 1.0))


## How far the plates have folded at converge progress `u`: 0 while they travel flat, 1 at edge on.
static func converge_fold(u: float) -> float:
	return smoothstep(FOLD_BEGIN, 1.0, clampf(u, 0.0, 1.0))


## Yaw of both plates at converge progress `u`: 0 to `SEAM_YAW`, edge on at the end.
static func converge_yaw(u: float) -> float:
	return SEAM_YAW * converge_fold(u)


## Pitch of both plates at converge progress `u`: leans through the fold and is square on edge on.
static func converge_pitch(u: float) -> float:
	return FOLD_PITCH * sin(PI * converge_fold(u))


## Yaw of the forged card at reveal progress `u`: leaves the seam on the far winding and turns out
## through the printed side to flat. Never past `-SEAM_YAW`..0, so no frame of it shows a back.
static func reveal_yaw(u: float) -> float:
	return -SEAM_YAW * (1.0 - _lift(clampf(u, 0.0, 1.0)))


## Pitch of the forged card at reveal progress `u`: leans through the turn, flat at both ends.
static func reveal_pitch(u: float) -> float:
	return SPIN_PITCH * sin(PI * clampf(u, 0.0, 1.0))


## Scale of the forged card at reveal progress `u`: compressed out of the seam, an overshoot on the
## way out, exactly 1 at rest.
static func stamp_scale(u: float) -> float:
	var clamped: float = clampf(u, 0.0, 1.0)
	var grown: float = lerpf(STAMP_SQUASH, STAMP_OVERSHOOT, smoothstep(0.0, STAMP_GROW_END, clamped))
	return lerpf(grown, 1.0, smoothstep(STAMP_GROW_END, STAMP_SETTLE_END, clamped))


## One frame of the merge's light at reveal progress `u`: the deal's band, re-measured across the
## single card the merge leaves, brightening off the seam and fading fully off the card. At
## `u = 1` the band is off the card and unlit, so a resting card is left dry.
static func band(u: float) -> CardDrawMotion.Band:
	var frame: CardDrawMotion.Band = CardDrawMotion.Band.new()
	frame.span = Vector2(0.0, 1.0)
	var clamped: float = clampf(u, 0.0, 1.0)
	var local: float = clampf(
		(clamped - CardDrawMotion.BAND_BEGIN) / maxf(1.0 - CardDrawMotion.BAND_BEGIN, 0.0001),
		0.0,
		1.0
	)
	var travel: float = CardDrawMotion.travel_at(local)
	var heat: float = clampf(
		CardDrawMotion.rate_at(local) / CardDrawMotion.BAND_RATE_REFERENCE, 0.0, 1.0
	)
	var fade: float = 1.0 - smoothstep(BAND_EXIT_FADE_FROM, 1.0, clamped)
	frame.centre = lerpf(CardDrawMotion.BAND_FROM, CardDrawMotion.BAND_TO, travel) if fade > 0.0 else CardDrawMotion.SWEEP_OFF
	frame.width = lerpf(
		CardDrawMotion.BAND_WIDTH_SLOW, CardDrawMotion.BAND_WIDTH_WHIP, heat
	) * float(BAND_REFERENCE_HAND)
	frame.strength = lerpf(
		CardDrawMotion.BAND_STRENGTH_SLOW, CardDrawMotion.BAND_STRENGTH_WHIP, heat
	) * fade
	frame.tail_scale = lerpf(
		CardDrawMotion.BAND_TAIL_SLOW, CardDrawMotion.BAND_TAIL_WHIP, heat
	)
	frame.wobble = CardDrawMotion.BAND_WOBBLE
	frame.slant = CardDrawMotion.BAND_SLANT_CARDS
	frame.phase = travel * TAU * CardDrawMotion.BAND_TURNS
	return frame


## Easing: slow, fast, slow, exact 0 and 1 at the ends.
static func ease_in_out_cubic(x: float) -> float:
	var clamped: float = clampf(x, 0.0, 1.0)
	if clamped < 0.5:
		return 4.0 * clamped * clamped * clamped
	var inverse: float = 1.0 - clamped
	return 1.0 - 4.0 * inverse * inverse * inverse


## Easing: quick off the mark, easing into the end - the forged card leaves the seam at speed and
## brakes onto flat instead of stopping on a wall.
static func ease_out_quad(x: float) -> float:
	return _lift(clampf(x, 0.0, 1.0))
#endregion


#region Private Methods
static func _lift(u: float) -> float:
	var remaining: float = 1.0 - u
	return 1.0 - remaining * remaining
#endregion
