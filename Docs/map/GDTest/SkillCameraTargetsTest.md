<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/SkillCameraTargetsTest.gd` — `class_name SkillCameraTargetsTest` extends `GdUnitTestSuite`

`118` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks what a camera cue is handed after a skill resolves (Skills/SkillContext.gd, Skills/EffectBlock.gd): the units the skill reached, not whatever the last blo…

Sections: Helpers · What the camera is handed

Public API:
- L64-76 `test_a_self_shield_after_a_hit_leaves_the_camera_on_what_it_hit() -> void` — The shape of a real card: the hit lands on an enemy, then the caster gains Shield. The cache says "caster" by then - which a `cached` block after it depends on…
- L81-91 `test_a_skill_with_no_pick_of_its_own_still_hands_the_camera_its_target() -> void` — A skill that only runs a `cached` block names nothing of its own, so the camera falls back to the cache the earlier block left rather than to an empty list.
- L96-116 `test_an_area_skill_hands_the_camera_the_side_it_reached() -> void` — A skill that reaches a whole side hands the camera that side, so an area cut frames the row the numbers actually landed on.

Private:
- L13-19 `_make_unit`
- L22-29 `_pick_block`
- L32-38 `_caster_block`
- L41-47 `_cached_block`
- L50-56 `_make_context`

Uses: EffectBlock, GameState, SkillContext, Unit, UnitData
Used by: —
Loads: —

