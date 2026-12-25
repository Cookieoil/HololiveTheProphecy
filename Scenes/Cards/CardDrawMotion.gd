class_name CardDrawMotion
extends RefCounted
## The card deal's motion and its light, as pure functions of time - no nodes, no tweens.
##
## `CardAnimator` owns the tween plumbing and the material; this owns what the numbers are, so
## the pose and the band can be sampled at any time (a frozen frame, a test, a replay) without
## an engine running the animation. Every trait is a pure function of the card's slot, so a
## replay deals the same hand and a scrub frame is the frame the live tween shows.
##
## The deal is one cubic Hermite swing per channel: the card leaves the deck showing its back,
## crosses face-up with speed still in hand, carries a hair past it while it seats, and eases
## dead flat with zero slope, so nothing stops on a wall. The light is one band in hand space
## that snaps into the row, races the middle and brakes into the exit, breathing from a tight
## bright streak at the whip to a broad dim afterglow as it slows.

#region Constants
## Base seconds a card spends flying from the deck to its slot. A lone draw is the turn's
## whole reward, so it takes the longer reveal flight; the cards of a batch ripple past each
## other behind it, and every card adds its own deterministic variance on top.
const FLIGHT_TIME: float = 0.50
const REVEAL_FLIGHT_TIME: float = 0.56
## SYNC: HandBar.DEAL_STAGGER and AudioManager.RIFFLE_STAGGER_SEC - the riffle ticks on this.
const BEAT: float = 0.075
## Seconds the band keeps rolling after the last card has seated. The band runs on its own
## tween, so the hand is already playable while the light finishes crossing.
const LIGHT_TAIL: float = 0.34

## The card holds its back until it is most of the way home, crosses face-up at this share
## of the flight and carries past it.
const FLIP_END: float = 0.44
const FOLLOW_PEAK: float = 0.70
const START_YAW: float = 174.0
const START_PITCH: float = -14.0
const START_BANK: float = 15.0
const START_SCALE: float = 0.82
const FADE_IN: float = 0.08
## Degrees of yaw, pitch and bank the swing carries past face-up before easing back; each
## card scales its own share of the follow-through.
const FOLLOW_YAW: float = 20.0
const FOLLOW_PITCH: float = 3.5
const FOLLOW_BANK: float = 2.2
## Angular speed still in hand where the flip crosses face-up, per flight unit. A card that
## arrived dead still at face-up could not carry anything past it.
const CROSS_YAW: float = 150.0
const CROSS_PITCH: float = 18.0
const CROSS_BANK: float = 1.7

## Height of the gentle mid-flight arch, in pixels; each card scales its own.
const LIFT_BASE: float = 14.0
## Pixels a card drifts sideways while it carries past face-up, so the follow-through is
## visible in the hand as well as in the tilt.
const LATERAL_SLIP: float = 1.6
## Landing overshoot on the travel only, decaying into the slot instead of stopping on a tail.
const OVERSHOOT: float = 0.011
const OVERSHOOT_FROM: float = 0.52
## The swell as the face comes round: an accent around the turn, gone well before the seat.
const POP_GAIN: float = 0.030
const HERO_POP_GAIN: float = 0.020
const POP_PEAK: float = 0.46
const POP_END: float = 0.88
## How steeply the drama falls off along a deal: the first card is the one the eye follows.
const DRAMA_FALLOFF: float = 0.3
const HERO_LIFT: float = 20.0

## The band's travel. It belongs to the hand, not to a card, so neighbours share one roll.
const BAND_FROM: float = -0.34
const BAND_TO: float = 1.44
## Share of the batch already played when the band starts entering the row.
const BAND_BEGIN: float = 0.10
## Asymmetric ratio curve `t^SNAP / (t^SNAP + (1-t)^COAST)`: SNAP < COAST puts the fastest
## third of the travel just after the first card and then brakes for the rest.
const BAND_SNAP: float = 1.55
const BAND_COAST: float = 2.65
## Band speed, in travel share per batch share, that counts as a full whip.
const BAND_RATE_REFERENCE: float = 2.0
## Half-width of the finite difference that measures the band's speed.
const BAND_RATE_STEP: float = 0.01
const BAND_WIDTH_WHIP: float = 0.055
const BAND_WIDTH_SLOW: float = 0.185
const BAND_STRENGTH_WHIP: float = 1.15
const BAND_STRENGTH_SLOW: float = 0.30
const BAND_TAIL_WHIP: float = 1.05
const BAND_TAIL_SLOW: float = 2.70
const BAND_WOBBLE: float = 0.02
## Diagonal lean of the band, in card widths across the card height.
const BAND_SLANT_CARDS: float = 0.39
const BAND_TURNS: float = 1.10

## The pose-coupled key light. It never travels on its own schedule: the highlight moves
## because the card turns, so a resting card is dry and the catch lands on the whip.
const KEY_LIGHT: Vector3 = Vector3(-0.75, -0.34, -0.42)
const SPEC_STRENGTH: float = 0.30
const SPEC_SHININESS: float = 4.0
const SPEC_DOME: float = 0.50
const SPEC_FLAT_CUTOFF: float = 0.14
const FRESNEL: float = 0.16
const GRAIN: float = 0.10
## Hand-space band value that means "off the row": no light on any card.
const SWEEP_OFF: float = -3.0
#endregion


## One sampled frame of the deal: where the card is and how it is turned.
class Pose extends RefCounted:
	var offset: Vector2 = Vector2.ZERO
	var bank: float = 0.0
	var scale: float = 1.0
	var alpha: float = 1.0
	var yaw: float = 0.0
	var pitch: float = 0.0


## One sampled frame of the band, in the shader's own terms.
class Band extends RefCounted:
	var centre: float = SWEEP_OFF
	var width: float = BAND_WIDTH_SLOW
	var strength: float = BAND_STRENGTH_SLOW
	var tail_scale: float = BAND_TAIL_SLOW
	var wobble: float = BAND_WOBBLE
	var slant: float = 0.0
	var phase: float = 0.0
	var span: Vector2 = Vector2(0.0, 1.0)


#region Public Methods
## How much of the hero reveal a card gets, by its place in the deal: the first card is the
## one the player reads, the rest cascade in behind it.
static func drama_for(stagger_index: int) -> float:
	return clampf(1.0 - DRAMA_FALLOFF * float(stagger_index), 0.0, 1.0)


## The flight time of a card at this place in the deal, before the accessibility and
## battle-speed scales shorten it.
static func flight_time_for(stagger_index: int) -> float:
	return lerpf(FLIGHT_TIME, REVEAL_FLIGHT_TIME, drama_for(stagger_index))


## The flight time this card actually gets: its nominal length plus its own variance.
static func flight(stagger_index: int) -> float:
	return flight_time_for(stagger_index) * (0.93 + 0.14 * _rand(stagger_index, 1.0))


## Seconds the whole deal runs: every card's start and flight, plus the light tail the band
## needs to leave the row.
static func batch_duration(batch_total: int) -> float:
	var last: int = maxi(batch_total - 1, 0)
	return BEAT * float(last) + flight_time_for(last) + LIGHT_TAIL


## The span of the row a card wears, 0..1 across the cards of the deal. Neighbours abut, so a
## band evaluated in this space runs unbroken from one card to the next.
static func hand_span(index: int, batch_total: int, card_width: float) -> Vector2:
	var width: float = card_width * float(maxi(batch_total, 1))
	var left: float = card_width * float(index)
	return Vector2(left / width, (left + card_width) / width)


## One frame of the deal at flight progress `u`, for the card at `stagger_index`.
static func pose(stagger_index: int, u: float, start_offset: Vector2) -> Pose:
	var clamped: float = clampf(u, 0.0, 1.0)
	var frame := Pose.new()
	var glide: float = _glide(clamped, _overshoot(stagger_index))
	frame.yaw = _yaw_at(stagger_index, clamped)
	frame.pitch = _pitch_at(stagger_index, clamped)
	frame.bank = deg_to_rad(_bank_at(stagger_index, clamped))
	var lobe: float = clampf(
		-frame.yaw / maxf(FOLLOW_YAW * _follow_gain(stagger_index), 0.001), 0.0, 1.0
	)
	frame.offset = start_offset * (1.0 - glide)
	frame.offset += Vector2(
		_slip(stagger_index) * lobe, -_lift(stagger_index) * _arc(clamped)
	)
	frame.scale = lerpf(_start_scale(stagger_index), 1.0, glide)
	frame.scale += _pop_gain(stagger_index) * _pop(clamped)
	frame.alpha = clampf(clamped / FADE_IN, 0.0, 1.0)
	return frame


## Whether a deal of `batch_total` cards wears the band at all. The band is a sweep across a
## row: with one card there is no row to sweep, and the same uniforms squeezed onto it read
## as a hard diagonal blade, so a lone draw keeps only the flip's pose-coupled key light.
static func wears_band(batch_total: int) -> bool:
	return batch_total > 1


## One frame of the band at batch progress `progress`, for the card at `index` of
## `batch_total`. Everything here is what the shader reads, so the light is a pure function
## of the deal's clock rather than of a per-card timer. A deal that wears no band (see
## `wears_band`) samples the resting frame at every progress.
static func band(progress: float, index: int, batch_total: int, card_width: float) -> Band:
	var frame := Band.new()
	frame.span = hand_span(index, batch_total, card_width)
	if not wears_band(batch_total):
		frame.strength = 0.0
		return frame
	var clamped: float = clampf(progress, 0.0, 1.0)
	var local: float = clampf((clamped - BAND_BEGIN) / maxf(1.0 - BAND_BEGIN, 0.001), 0.0, 1.0)
	var travel: float = travel_at(local)
	var heat: float = clampf(rate_at(local) / BAND_RATE_REFERENCE, 0.0, 1.0)
	frame.centre = lerpf(BAND_FROM, BAND_TO, travel)
	frame.width = lerpf(BAND_WIDTH_SLOW, BAND_WIDTH_WHIP, heat)
	frame.strength = lerpf(BAND_STRENGTH_SLOW, BAND_STRENGTH_WHIP, heat)
	frame.tail_scale = lerpf(BAND_TAIL_SLOW, BAND_TAIL_WHIP, heat)
	frame.slant = BAND_SLANT_CARDS * (frame.span.y - frame.span.x)
	frame.phase = travel * TAU * BAND_TURNS
	return frame


## Travel share of the band at local progress `t`; exact 0 on the way in and 1 on the way
## out, so the band always enters and leaves fully off the row.
static func travel_at(t: float) -> float:
	var s: float = clampf(t, 0.0, 1.0)
	var head: float = pow(s, BAND_SNAP)
	var tail: float = pow(1.0 - s, BAND_COAST)
	return head / maxf(head + tail, 0.000001)


## How fast the band is moving, in travel share per unit progress: what its width and its
## brightness breathe with.
static func rate_at(t: float) -> float:
	return (travel_at(t + BAND_RATE_STEP) - travel_at(t - BAND_RATE_STEP)) / (2.0 * BAND_RATE_STEP)
#endregion


#region Private Methods
# SWING: start pose, face-up crossing with speed still in hand, peak, then 0 with zero slope.
static func _yaw_at(index: int, u: float) -> float:
	return _swing(
		u, START_YAW, _flip_end(index), _follow_peak(index),
		-CROSS_YAW, -FOLLOW_YAW * _follow_gain(index)
	)


static func _pitch_at(index: int, u: float) -> float:
	return _swing(
		u, START_PITCH, _flip_end(index), _follow_peak(index),
		CROSS_PITCH, FOLLOW_PITCH * _follow_gain(index)
	)


static func _bank_at(index: int, u: float) -> float:
	return _swing(
		u, _start_bank(index), _flip_end(index), _follow_peak(index),
		-CROSS_BANK, -FOLLOW_BANK * _follow_gain(index)
	)


static func _hermite(p0: float, m0: float, p1: float, m1: float, v: float) -> float:
	var s: float = clampf(v, 0.0, 1.0)
	var s2: float = s * s
	var s3: float = s2 * s
	return (2.0 * s3 - 3.0 * s2 + 1.0) * p0 + (s3 - 2.0 * s2 + s) * m0 \
		+ (-2.0 * s3 + 3.0 * s2) * p1 + (s3 - s2) * m1


# LANDING: 0 at `cross` with `cross_rate` still in hand, `peak` at `peak_at`, 0 again at u = 1.
static func _swing(
	u: float, start: float, cross: float, peak_at: float, cross_rate: float, peak: float
) -> float:
	if u <= cross:
		var v: float = clampf(u / maxf(cross, 0.0001), 0.0, 1.0)
		return _hermite(start, 0.0, 0.0, cross_rate * cross, v)
	if u <= peak_at:
		var mid: float = (u - cross) / maxf(peak_at - cross, 0.0001)
		return _hermite(0.0, cross_rate * (peak_at - cross), peak, 0.0, mid)
	var tail: float = (u - peak_at) / maxf(1.0 - peak_at, 0.0001)
	return _hermite(peak, 0.0, 0.0, 0.0, tail)


# GLIDE: ease-out travel plus an overshoot bump that decays to exactly 0 at u = 1.
static func _glide(u: float, overshoot: float) -> float:
	var span: float = maxf(1.0 - OVERSHOOT_FROM, 0.0001)
	var v: float = clampf((u - OVERSHOOT_FROM) / span, 0.0, 1.0)
	var inverse: float = 1.0 - u
	return 1.0 - inverse * inverse * inverse + overshoot * sin(PI * v) * (1.0 - v)


static func _arc(u: float) -> float:
	return pow(sin(PI * clampf(u, 0.0, 1.0)), 1.35)


# POP: 0 at both ends, so u = 1 hands over the resting pose and the slot never moves.
static func _pop(u: float) -> float:
	if u <= 0.0 or u >= POP_END:
		return 0.0
	if u <= POP_PEAK:
		return smoothstep(0.0, 1.0, u / POP_PEAK)
	return 1.0 - smoothstep(0.0, 1.0, (u - POP_PEAK) / (POP_END - POP_PEAK))


static func _overshoot(index: int) -> float:
	return OVERSHOOT * (0.55 + 0.90 * _rand(index, 5.0))


static func _flip_end(index: int) -> float:
	return FLIP_END + 0.06 * _rand(index, 4.0)


static func _start_bank(index: int) -> float:
	return START_BANK * (0.78 + 0.44 * _rand(index, 6.0))


static func _start_scale(index: int) -> float:
	return START_SCALE + 0.05 * _rand(index, 12.0)


# HERO: the first card of a deal crests higher; every card scales its own crest.
static func _lift(index: int) -> float:
	return LIFT_BASE * (0.35 + 1.30 * _rand(index, 10.0)) + HERO_LIFT * drama_for(index)


static func _slip(index: int) -> float:
	return _signed(index, 13.0) * LATERAL_SLIP


static func _pop_gain(index: int) -> float:
	var drama: float = drama_for(index)
	return (POP_GAIN + HERO_POP_GAIN * drama) * (0.40 + 1.20 * _rand(index, 11.0))


static func _follow_gain(index: int) -> float:
	return 0.75 + 0.50 * _rand(index, 14.0)


static func _follow_peak(index: int) -> float:
	return FOLLOW_PEAK + 0.05 * (_rand(index, 17.0) - 0.5)


# SEED: pure function of slot and salt, so a replay deals the same hand frame for frame.
static func _rand(index: int, salt: float) -> float:
	var raw: float = sin(float(index) * 12.9898 + salt * 78.233) * 43758.5453
	return raw - floor(raw)


static func _signed(index: int, salt: float) -> float:
	return _rand(index, salt) * 2.0 - 1.0
#endregion
