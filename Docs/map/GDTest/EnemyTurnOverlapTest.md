<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/EnemyTurnOverlapTest.gd` — `class_name EnemyTurnOverlapTest` extends `GdUnitTestSuite`

`229` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the enemy-turn overlap ("fast mode" pacing): - consecutive enemies hand control to the next one at the impact beat of their skill animation, so wind-downs…
- L11 `class RecordingUI extends GameUI` (members are not indexed)

Public API:
- L85-94 `test_consecutive_enemy_skills_overlap_at_the_impact_beat() -> void`
- L97-100 `test_overlap_lead_keeps_an_actual_overlap_window() -> void`
- L103-116 `test_enemy_ultimate_still_plays_in_full_after_the_skill() -> void`
- L119-132 `test_player_skill_still_waits_for_the_full_animation() -> void`
- L135-139 `test_lead_wait_is_a_slice_of_the_animation_duration() -> void`
- L142-145 `test_full_lead_means_wait_for_the_whole_animation() -> void`
- L148-150 `test_lead_wait_never_goes_negative() -> void`
- L165-183 `test_lead_beat_fires_once_once_the_animation_slice_elapsed() -> void`
- L186-197 `test_lead_beat_is_flushed_when_the_action_ends_early() -> void`
- L200-213 `test_lead_beat_is_flushed_while_the_portrait_is_dying() -> void`
- L216-228 `test_clearing_the_queue_releases_overlap_waiters() -> void`

Private:
- L31-32 `_make_skill`
- L35-44 `_make_enemy`
- L47-55 `_make_ally`
- L58-70 `_make_manager`
- L73-74 `_recorder`
- L77-82 `_play_enemy_turn`
- L155-162 `_make_bare_portrait`

Uses: Card, EnemyIntent, GameManager, GameState, GameUI, SkillData, SpinePortrait, Unit, UnitData
Used by: —
Loads: —

