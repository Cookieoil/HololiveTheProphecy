<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/CameraChoreographyTest.gd` — `class_name CameraChoreographyTest` extends `GdUnitTestSuite`

`209` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the camera grammar (Core/Stage/CameraChoreography.gd): every move is a whole shot that ends where it began, and a skill's own effects - never a character…

Sections: Constants · Helpers · The shape of a shot · Which move a skill earns

Constants:
- L12 `EPSILON: float = 0.00001`

Public API:
- L45-63 `test_every_preset_is_a_whole_shot_that_ends_at_rest() -> void` — Every preset has to be a whole shot: its beats add up to exactly the animation it is stretched over, and the last beat puts the picture back where it was author…
- L68-75 `test_a_strike_frames_the_caster_and_then_what_it_landed_on() -> void` — A strike is two beats: the caster, then what it landed on. One beat would leave the player watching a camera that never showed them the hit.
- L80-91 `test_a_support_move_never_crosses_to_the_enemy_row() -> void` — A banner is not a reason to whip the camera across the board: a party shield or a self buff frames the caster's own side and never shows the enemy row at all.
- L97-102 `test_an_ultimate_arrives_closer_and_darker_than_a_plain_skill() -> void` — An Ultimate is the signature beat, so it has to arrive closer and darker than the ordinary move the same skill would otherwise earn. Otherwise the gauge you sav…
- L107-118 `test_an_ultimate_closes_the_frame_further_than_a_plain_skill() -> void` — The cinema frame has to be earned by the move, not left on: every shot closes it somewhere, only an Ultimate closes it all the way, and the home beat always ope…
- L125-141 `test_the_shipped_skills_earn_the_move_their_effects_describe() -> void` — The shipped skills, read from the data the game actually loads: the camera has to answer what each skill does, not what its name suggests.
- L146-153 `test_a_merged_skill_is_framed_by_its_merged_effects() -> void` — Merging changes which effects are in play, so it changes the move: a merge that turns a jab into a sweep has to be framed as a sweep.
- L158-168 `test_a_named_preset_wins_and_an_unknown_one_falls_back() -> void` — A skill that names a move gets that move - the reuse path a signature shot takes - and an unknown name falls back to the inferred one rather than leaving the st…
- L173-177 `test_a_caller_without_a_skill_still_gets_a_known_move() -> void` — A caller with no skill at all - the fallback path - still gets a move this build knows, so the stage never asks for a preset that is not in the table.
- L182-198 `test_every_shipped_skill_resolves_to_a_known_move() -> void` — Every shipped skill, in both merge states and as an Ultimate, resolves to a move the table knows. This is the case a skill added to skills.json cannot skip.
- L203-207 `test_every_known_preset_has_beats() -> void` — The stage asks for cues by name, so "known" has to mean "has beats", or a typo would give an empty shot and a camera that never moved.

Private:
- L16-22 `_skill`
- L27-36 `_damage_skill`

Uses: CameraChoreography, CameraCue, DataLoader, EffectBlock, GameDatabase, SkillData
Used by: —
Loads: —

