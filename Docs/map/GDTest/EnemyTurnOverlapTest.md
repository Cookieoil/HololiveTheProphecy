<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/EnemyTurnOverlapTest.gd` — `class_name EnemyTurnOverlapTest` extends `GdUnitTestSuite`

`239` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the enemy-turn overlap ("fast mode" pacing): - consecutive enemies hand control to the next one at the impact beat of their skill animation, so wind-downs…
- L11 `class RecordingUI extends GameUI` (members are not indexed)

Public API:
- L95-104 `test_consecutive_enemy_skills_overlap_at_the_impact_beat() -> void`
- L107-110 `test_overlap_lead_keeps_an_actual_overlap_window() -> void`
- L113-126 `test_enemy_ultimate_still_plays_in_full_after_the_skill() -> void`
- L129-142 `test_player_skill_still_waits_for_the_full_animation() -> void`
- L145-149 `test_lead_wait_is_a_slice_of_the_animation_duration() -> void`
- L152-155 `test_full_lead_means_wait_for_the_whole_animation() -> void`
- L158-160 `test_lead_wait_never_goes_negative() -> void`
- L175-193 `test_lead_beat_fires_once_once_the_animation_slice_elapsed() -> void`
- L196-207 `test_lead_beat_is_flushed_when_the_action_ends_early() -> void`
- L210-223 `test_lead_beat_is_flushed_while_the_portrait_is_dying() -> void`
- L226-238 `test_clearing_the_queue_releases_overlap_waiters() -> void`

Private:
- L41-42 `_make_skill`
- L45-54 `_make_enemy`
- L57-65 `_make_ally`
- L68-80 `_make_manager`
- L83-84 `_recorder`
- L87-92 `_play_enemy_turn`
- L165-172 `_make_bare_portrait`

Uses: Card, EnemyIntent, GameManager, GameState, GameUI, SkillData, SpinePortrait, Unit, UnitData
Used by: —
Loads: —

