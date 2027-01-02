<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/MoxieOrbHoverTest.gd` — `class_name MoxieOrbHoverTest` extends `GdUnitTestSuite`

`186` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the Moxie orb's hover pop: a real pointer scales the medallion's visuals up in a fast snap plus a slower glide to the hover scale, while the orb's own rec…

Sections: Constants · Private Variables

Constants:
- L8 `ROOT_SIZE: Vector2 = Vector2(1280.0, 720.0)`
- L9 `ORB_AT: Vector2 = Vector2(200.0, 200.0)`
- L10 `STEP: float = 1.0 / 60.0`
- L11 `SETTLE_STEPS: int = 60`
- L12 `OFF_ORB: Vector2 = Vector2(900.0, 600.0)`

State:
- L16 `_root: Control`
- L17 `_driver: UiInteractionDriver`

Public API:
- L21-27 `before_test() -> void`
- L30-31 `after_test() -> void`
- L77-108 `test_hovering_an_orb_pops_the_medallion_almost_full_then_glides_to_the_hover_scale() -> void`
- L111-129 `test_the_medallion_glides_back_to_rest_when_the_pointer_leaves() -> void`
- L132-156 `test_clicking_a_ready_ally_orb_presses_it_and_still_casts() -> void`
- L159-170 `test_a_reduced_motion_orb_keeps_the_medallion_still_on_hover() -> void`
- L173-185 `test_switching_reduced_motion_on_mid_hover_snaps_the_medallion_back() -> void`

Private:
- L34-41 `_unit`
- L44-49 `_mounted_orb`
- L52-54 `_frames`
- L57-59 `_step`
- L62-64 `_side_point`
- L67-70 `_hover`
- L73-74 `_steps_to_hover_time`

Uses: AccessibilityProfile, MoxieOrbUI, SkillData, UiInteractionDriver, Unit, UnitData
Used by: —
Loads: —

