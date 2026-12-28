<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/Cards/CardMergeMotion.gd` — `class_name CardMergeMotion` extends `RefCounted`

`136` lines · [back to the map](../../../CODEBASE_MAP.md)

> The two-card merge's choreography and its light, as pure functions of time - no nodes, no tweens. `CardAnimator` owns the tween plumbing and the material; this…

Sections: Constants · Public Methods · Private Methods

Constants:
- L16 `CONVERGE_TIME: float = 0.30` — Seconds the two plates take to fold into one, before the forged card opens back out.
- L18 `REVEAL_TIME: float = 0.22` — Seconds the forged card takes to turn out of the seam and settle flat.
- L20 `FOLD_BEGIN: float = 0.45` — Share of the converge the plates spend travelling flat before the fold starts on them.
- L22 `SEAM_YAW: float = 90.0` — Degrees the plates fold to: edge on, which is also the winding the forged card leaves on.
- L24 `FOLD_PITCH: float = 12.0` — Degrees the plates lean through as they fold, so the fold is never a flat axis turn.
- L26 `SPIN_PITCH: float = 10.0` — Degrees the forged card leans through as it turns out, so the reveal is not a flat axis turn.
- L28 `STAMP_SQUASH: float = 0.86` — The forged card stamps out of the seam compressed, carries past its resting size and settles at 1.
- L29 `STAMP_OVERSHOOT: float = 1.16`
- L31 `STAMP_GROW_END: float = 0.30` — Shares of the reveal the stamp's growth and its settle are over.
- L32 `STAMP_SETTLE_END: float = 0.78`
- L35 `BAND_REFERENCE_HAND: int = 5` — Card widths the merge band reaches. The band belongs to a row, so on a single card the raw uniforms cut a hard blade; pinned to a full hand's width it is the wa…
- L37 `BAND_EXIT_FADE_FROM: float = 0.62` — Share of the reveal the band's exit fade starts on, so it hands the card back dark.

Public API:
- L44-45 `static converge_travel(u: float) -> float` — One frame of the converge's travel: slow, fast, slow, exact 0 at the release point and 1 at the seam.
- L49-50 `static converge_fold(u: float) -> float` — How far the plates have folded at converge progress `u`: 0 while they travel flat, 1 at edge on.
- L54-55 `static converge_yaw(u: float) -> float` — Yaw of both plates at converge progress `u`: 0 to `SEAM_YAW`, edge on at the end.
- L59-60 `static converge_pitch(u: float) -> float` — Pitch of both plates at converge progress `u`: leans through the fold and is square on edge on.
- L65-66 `static reveal_yaw(u: float) -> float` — Yaw of the forged card at reveal progress `u`: leaves the seam on the far winding and turns out through the printed side to flat. Never past `-SEAM_YAW`..0, so…
- L70-71 `static reveal_pitch(u: float) -> float` — Pitch of the forged card at reveal progress `u`: leans through the turn, flat at both ends.
- L76-79 `static stamp_scale(u: float) -> float` — Scale of the forged card at reveal progress `u`: compressed out of the seam, an overshoot on the way out, exactly 1 at rest.
- L85-112 `static band(u: float) -> CardDrawMotion.Band` — One frame of the merge's light at reveal progress `u`: the deal's band, re-measured across the single card the merge leaves, brightening off the seam and fading…
- L116-121 `static ease_in_out_cubic(x: float) -> float` — Easing: slow, fast, slow, exact 0 and 1 at the ends.
- L126-127 `static ease_out_quad(x: float) -> float` — Easing: quick off the mark, easing into the end - the forged card leaves the seam at speed and brakes onto flat instead of stopping on a wall.

Private:
- L132-134 `_lift`

Uses: CardDrawMotion
Used by: GDTest/CardMergeAnimationTest.gd, Scenes/Cards/CardAnimator.gd
Loads: —

