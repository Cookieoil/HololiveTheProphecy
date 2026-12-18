<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/EnemyTurnOverlapTest.gd` — `class_name EnemyTurnOverlapTest` extends `GdUnitTestSuite`

`231` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the enemy-turn overlap ("fast mode" pacing): - consecutive enemies hand control to the next one at the impact beat of their skill animation, so wind-downs…
- L11 `class RecordingUI extends GameUI` (members are not indexed)

Public API:
- L95-104 `test_consecutive_enemy_skills_overlap_at_the_impact_beat() -> void`
- L107-109 `test_overlap_lead_keeps_an_actual_overlap_window() -> void`
- L112-125 `test_enemy_ultimate_still_plays_in_full_after_the_skill() -> void`
- L128-141 `test_player_skill_still_waits_for_the_full_animation() -> void`
- L144-146 `test_lead_wait_is_a_slice_of_the_animation_duration() -> void`
- L149-151 `test_full_lead_means_wait_for_the_whole_animation() -> void`
- L154-156 `test_lead_wait_never_goes_negative() -> void`
- L169-187 `test_lead_beat_fires_once_once_the_animation_slice_elapsed() -> void`
- L190-201 `test_lead_beat_is_flushed_when_the_action_ends_early() -> void`
- L204-215 `test_lead_beat_is_flushed_while_the_portrait_is_dying() -> void`
- L218-230 `test_clearing_the_queue_releases_overlap_waiters() -> void`

Private:
- L41-42 `_make_skill`
- L45-54 `_make_enemy`
- L57-65 `_make_ally`
- L68-80 `_make_manager`
- L83-84 `_recorder`
- L87-92 `_play_enemy_turn`
- L159-166 `_make_bare_portrait`

Uses: Card, EnemyIntent, GameManager, GameState, GameUI, SkillData, SpinePortrait, Unit, UnitData
Used by: —
Loads: —

