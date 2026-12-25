<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/Cards/CardDrawMotion.gd` — `class_name CardDrawMotion` extends `RefCounted`

`338` lines · [back to the map](../../../CODEBASE_MAP.md)

> The card deal's motion and its light, as pure functions of time - no nodes, no tweens. `CardAnimator` owns the tween plumbing and the material; this owns what t…

Sections: Constants · Public Methods · Private Methods
- L104 `class Pose extends RefCounted` (members are not indexed)
- L114 `class Band extends RefCounted` (members are not indexed)

Constants:
- L20 `FLIGHT_TIME: float = 0.50` — Base seconds a card spends flying from the deck to its slot. A lone draw is the turn's whole reward, so it takes the longer reveal flight; the cards of a batch…
- L21 `REVEAL_FLIGHT_TIME: float = 0.56`
- L23 `BEAT: float = 0.075` — SYNC: HandBar.DEAL_STAGGER and AudioManager.RIFFLE_STAGGER_SEC - the riffle ticks on this.
- L26 `LIGHT_TAIL: float = 0.34` — Seconds the band keeps rolling after the last card has seated. The band runs on its own tween, so the hand is already playable while the light finishes crossing…
- L30 `FLIP_END: float = 0.44` — The card holds its back until it is most of the way home, crosses face-up at this share of the flight and carries past it.
- L31 `FOLLOW_PEAK: float = 0.70`
- L32 `START_YAW: float = 174.0`
- L33 `START_PITCH: float = -14.0`
- L34 `START_BANK: float = 15.0`
- L35 `START_SCALE: float = 0.82`
- L36 `FADE_IN: float = 0.08`
- L39 `FOLLOW_YAW: float = 20.0` — Degrees of yaw, pitch and bank the swing carries past face-up before easing back; each card scales its own share of the follow-through.
- L40 `FOLLOW_PITCH: float = 3.5`
- L41 `FOLLOW_BANK: float = 2.2`
- L44 `CROSS_YAW: float = 150.0` — Angular speed still in hand where the flip crosses face-up, per flight unit. A card that arrived dead still at face-up could not carry anything past it.
- L45 `CROSS_PITCH: float = 18.0`
- L46 `CROSS_BANK: float = 1.7`
- L49 `LIFT_BASE: float = 14.0` — Height of the gentle mid-flight arch, in pixels; each card scales its own.
- L52 `LATERAL_SLIP: float = 1.6` — Pixels a card drifts sideways while it carries past face-up, so the follow-through is visible in the hand as well as in the tilt.
- L54 `OVERSHOOT: float = 0.011` — Landing overshoot on the travel only, decaying into the slot instead of stopping on a tail.
- L55 `OVERSHOOT_FROM: float = 0.52`
- L57 `POP_GAIN: float = 0.030` — The swell as the face comes round: an accent around the turn, gone well before the seat.
- L58 `HERO_POP_GAIN: float = 0.020`
- L59 `POP_PEAK: float = 0.46`
- L60 `POP_END: float = 0.88`
- L62 `DRAMA_FALLOFF: float = 0.3` — How steeply the drama falls off along a deal: the first card is the one the eye follows.
- L63 `HERO_LIFT: float = 20.0`
- L66 `BAND_FROM: float = -0.34` — The band's travel. It belongs to the hand, not to a card, so neighbours share one roll.
- L67 `BAND_TO: float = 1.44`
- L69 `BAND_BEGIN: float = 0.10` — Share of the batch already played when the band starts entering the row.
- L72 `BAND_SNAP: float = 1.55` — Asymmetric ratio curve `t^SNAP / (t^SNAP + (1-t)^COAST)`: SNAP < COAST puts the fastest third of the travel just after the first card and then brakes for the re…
- L73 `BAND_COAST: float = 2.65`
- L75 `BAND_RATE_REFERENCE: float = 2.0` — Band speed, in travel share per batch share, that counts as a full whip.
- L77 `BAND_RATE_STEP: float = 0.01` — Half-width of the finite difference that measures the band's speed.
- L78 `BAND_WIDTH_WHIP: float = 0.055`
- L79 `BAND_WIDTH_SLOW: float = 0.185`
- L80 `BAND_STRENGTH_WHIP: float = 1.15`
- L81 `BAND_STRENGTH_SLOW: float = 0.30`
- L82 `BAND_TAIL_WHIP: float = 1.05`
- L83 `BAND_TAIL_SLOW: float = 2.70`
- L84 `BAND_WOBBLE: float = 0.02`
- L86 `BAND_SLANT_CARDS: float = 0.39` — Diagonal lean of the band, in card widths across the card height.
- L87 `BAND_TURNS: float = 1.10`
- L91 `KEY_LIGHT: Vector3 = Vector3(-0.75, -0.34, -0.42)` — The pose-coupled key light. It never travels on its own schedule: the highlight moves because the card turns, so a resting card is dry and the catch lands on th…
- L92 `SPEC_STRENGTH: float = 0.30`
- L93 `SPEC_SHININESS: float = 4.0`
- L94 `SPEC_DOME: float = 0.50`
- L95 `SPEC_FLAT_CUTOFF: float = 0.14`
- L96 `FRESNEL: float = 0.16`
- L97 `GRAIN: float = 0.10`
- L99 `SWEEP_OFF: float = -3.0` — Hand-space band value that means "off the row": no light on any card.

Public API:
- L128-129 `static drama_for(stagger_index: int) -> float` — How much of the hero reveal a card gets, by its place in the deal: the first card is the one the player reads, the rest cascade in behind it.
- L134-135 `static flight_time_for(stagger_index: int) -> float` — The flight time of a card at this place in the deal, before the accessibility and battle-speed scales shorten it.
- L139-140 `static flight(stagger_index: int) -> float` — The flight time this card actually gets: its nominal length plus its own variance.
- L145-147 `static batch_duration(batch_total: int) -> float` — Seconds the whole deal runs: every card's start and flight, plus the light tail the band needs to leave the row.
- L152-155 `static hand_span(index: int, batch_total: int, card_width: float) -> Vector2` — The span of the row a card wears, 0..1 across the cards of the deal. Neighbours abut, so a band evaluated in this space runs unbroken from one card to the next.
- L159-176 `static pose(stagger_index: int, u: float, start_offset: Vector2) -> Pose` — One frame of the deal at flight progress `u`, for the card at `stagger_index`.
- L182-183 `static wears_band(batch_total: int) -> bool` — Whether a deal of `batch_total` cards wears the band at all. The band is a sweep across a row: with one card there is no row to sweep, and the same uniforms squ…
- L190-206 `static band(progress: float, index: int, batch_total: int, card_width: float) -> Band` — One frame of the band at batch progress `progress`, for the card at `index` of `batch_total`. Everything here is what the shader reads, so the light is a pure f…
- L211-215 `static travel_at(t: float) -> float` — Travel share of the band at local progress `t`; exact 0 on the way in and 1 on the way out, so the band always enters and leaves fully off the row.
- L220-221 `static rate_at(t: float) -> float` — How fast the band is moving, in travel share per unit progress: what its width and its brightness breathe with.

Private:
- L227-231 `_yaw_at`
- L234-238 `_pitch_at`
- L241-245 `_bank_at`
- L248-253 `_hermite`
- L257-267 `_swing`
- L271-275 `_glide`
- L278-279 `_arc`
- L283-288 `_pop`
- L291-292 `_overshoot`
- L295-296 `_flip_end`
- L299-300 `_start_bank`
- L303-304 `_start_scale`
- L308-309 `_lift`
- L312-313 `_slip`
- L316-318 `_pop_gain`
- L321-322 `_follow_gain`
- L325-326 `_follow_peak`
- L330-332 `_rand`
- L335-336 `_signed`

Uses: —
Used by: GDTest/CardDrawAnimationTest.gd, Scenes/Cards/CardAnimator.gd, Scenes/Cards/CardMergeMotion.gd, Scenes/Cards/CardUI.gd
Loads: —

