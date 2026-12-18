<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/SpinePortraitFallbackTest.gd` — `class_name SpinePortraitFallbackTest` extends `GdUnitTestSuite`

`221` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the beat a unit with no playable clip still gets (Scenes/BattleUnit/SpinePortrait.gd): its caller waits the length of the action, so a skill's camera shot…

Sections: Constants · Harness · The length the camera is told to size its move to · The beat counts down to the length the shot was sized to · The caller is held for the beat · The placeholder art holds its rest pose

Constants:
- L13 `EPSILON: float = 0.00001`
- L16 `TIME_SCALE: float = 20.0` — A harness clock fast enough that a whole beat fits in a handful of real frames; the beat is still the number the stage sizes its camera move to.

Public API:
- L21-24 `before_test() -> void`
- L27-30 `after_test() -> void`
- L47-58 `test_a_rigless_portrait_reports_a_length_for_every_rank() -> void` — A rig-less unit still answers the stage with a length, and answers a different one per rank: the shot is stretched over the beat, so the bars close over an acti…
- L63-74 `test_a_higher_rank_gets_a_longer_beat() -> void` — The ladder climbs, or a double merge would be paced like the jab it was merged from, and a rank this build does not know tops out instead of falling back to the…
- L79-82 `test_every_beat_is_long_enough_to_watch() -> void` — The beat is the fight's pacing, and a beat too short to watch is what the camera's own dolly turns into a snap: a merge has to be worth a beat, and the top tier…
- L88-96 `test_the_fallback_lengths_match_the_ones_the_stage_sizes_a_shot_to() -> void` — The stage keeps its own copy of those numbers for a caller with no portrait at all, so the two tables are pinned here: a shot sized to one of them and an action…
- L103-115 `test_a_beat_counts_down_to_the_number_the_stage_sizes_the_shot_to() -> void` — The number a caller waits for is the number the stage stretches its shot over: halfway in the action is still running, and it ends on its own beat rather than o…
- L120-131 `test_an_ultimate_beat_outlives_a_skill_beat() -> void` — An Ultimate earns the longer beat, so the signature shot is not handed back before the frame it closes has opened again.
- L136-143 `test_reduced_motion_still_counts_the_beat_down() -> void` — The accessibility profile may skip motion but never the pacing: the beat still counts down, or the board would be handed back over a shot that never opened.
- L152-172 `test_a_rigless_cast_holds_its_caller_past_the_frame_it_began() -> void` — The regression itself: a cast used to return before the beat existed, so the scene released the stage on the frame the shot started. A caller held for the beat…
- L177-185 `test_an_overlapping_caller_is_released_at_its_lead_not_at_the_end() -> void` — A chained enemy turn may start while the beat winds down, so the overlap lead is a slice of the beat exactly as it is of a real animation - and the beat still f…
- L190-199 `test_cancelling_the_beat_releases_its_waiter() -> void` — A unit that dies mid-beat, or a skeleton reloaded under it, must release the caller rather than strand it - the promise a real action already makes.
- L206-219 `test_the_placeholder_art_holds_its_rest_pose_during_the_beat() -> void` — The beat is pacing, not an animation: a rig-less unit shows the same still picture for the whole wait, so nothing may scale or lift that art while the camera is…

Private:
- L34-39 `_mounted_portrait`

Uses: AccessibilityProfile, BattleSpeedProfile, BattleStage, GameManager, SpinePortrait
Used by: —
Loads: —

