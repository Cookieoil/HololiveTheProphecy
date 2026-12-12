<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/ImpactPolicyTest.gd` — `class_name ImpactPolicyTest` extends `GdUnitTestSuite`

`118` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks what a landed hit is worth to the camera (Core/Stage/ImpactPolicy.gd): the blows worth a shake, the blows that are not, and that the threshold follows the…

Sections: Constants · Helpers · Nothing to punctuate · A significant hit is graded, not floored

Constants:
- L11 `EPSILON: float = 0.00001`

Public API:
- L36-43 `test_a_hit_that_took_no_hit_points_is_not_felt() -> void` — A shield that held the whole blow took no hit points, so there is nothing to punctuate: the bar does not move, the flinch does not fire, and the picture must no…
- L48-51 `test_a_status_tick_does_not_shake_the_picture() -> void` — A status tick burns the unit it is attached to and travels nowhere, so there is no blow to throw a recoil along. The damage is real; the impact is not.
- L56-60 `test_a_graze_below_the_threshold_leaves_the_camera_still() -> void` — The overuse a playtest found: a scratch that costs a few points of a deep health bar still reads in the bar, and the camera stays out of it.
- L67-71 `test_a_blow_at_the_threshold_is_felt_at_once() -> void` — The threshold itself is the smallest shake there is, so clearing it is felt on the frame the blow lands instead of fading up out of nothing.
- L76-87 `test_the_punch_grows_with_the_share_taken_and_tops_out() -> void` — Above the threshold the punch grows with the share the blow took, and it tops out at the full share rather than running on to a number the rig would have to cla…
- L92-100 `test_the_threshold_follows_the_target_not_a_flat_damage_number() -> void` — The whole point of measuring the target's share: the same blow is a graze on a unit with more hit points and a real hit on one with fewer, so the camera and the…
- L105-116 `test_a_killing_blow_is_always_felt() -> void` — A finishing blow is the moment the fight turns, so it is heard however little of the bar it took - and a status tick that ends a unit is still a finisher.

Private:
- L15-22 `_unit`
- L27-29 `_hit`

Uses: ImpactPolicy, Unit, UnitData
Used by: —
Loads: —

