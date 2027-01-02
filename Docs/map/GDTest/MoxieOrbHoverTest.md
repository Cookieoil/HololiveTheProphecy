<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/MoxieOrbHoverTest.gd` — `class_name MoxieOrbHoverTest` extends `GdUnitTestSuite`

`168` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the Moxie orb's hover response: a real pointer springs the medallion's visuals up and tilts them toward the cursor, while the orb's own rect and scale nev…

Sections: Constants · Private Variables

Constants:
- L9 `ROOT_SIZE: Vector2 = Vector2(1280.0, 720.0)`
- L10 `ORB_AT: Vector2 = Vector2(200.0, 200.0)`
- L11 `STEP: float = 1.0 / 60.0`
- L12 `SETTLE_STEPS: int = 60`
- L13 `OFF_ORB: Vector2 = Vector2(900.0, 600.0)`

State:
- L17 `_root: Control`
- L18 `_driver: UiInteractionDriver`

Public API:
- L22-28 `before_test() -> void`
- L31-32 `after_test() -> void`
- L68-87 `test_hovering_an_orb_springs_the_medallion_without_resizing_the_orb() -> void`
- L90-105 `test_the_medallion_springs_back_to_rest_when_the_pointer_leaves() -> void`
- L108-133 `test_clicking_a_ready_ally_orb_dips_it_and_still_casts() -> void`
- L136-149 `test_a_reduced_motion_orb_keeps_the_medallion_still_on_hover() -> void`
- L152-167 `test_switching_reduced_motion_on_mid_hover_snaps_the_medallion_back() -> void`

Private:
- L35-42 `_unit`
- L45-50 `_mounted_orb`
- L53-55 `_frames`
- L58-60 `_step`
- L63-65 `_side_point`

Uses: AccessibilityProfile, MoxieOrbUI, SkillData, UiInteractionDriver, Unit, UnitData
Used by: —
Loads: —

