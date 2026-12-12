class_name SpinePortraitFallbackTest
extends GdUnitTestSuite
## Locks the beat a unit with no playable clip still gets (Scenes/BattleUnit/SpinePortrait.gd):
## its caller waits the length of the action, so a skill's camera shot is never cancelled on
## the frame it began.
##
## That zero-frame return is what made an ally - and a boss with no rig - read as never
## letterboxing: the scene released the stage on the same frame the cue started, before a
## single frame of the shot could be drawn. The clock cases drive `_process` by hand the way
## GDTest/EnemyTurnOverlapTest.gd drives the release logic without a skeleton.

#region Constants
const EPSILON: float = 0.00001
## A harness clock fast enough that a whole beat fits in a handful of real frames; the beat is
## still the number the stage sizes its camera move to.
const TIME_SCALE: float = 20.0
#endregion


#region Harness
func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	BattleSpeedProfile.reset()
	AccessibilityProfile.reset()


func after_test() -> void:
	Engine.time_scale = 1.0
	BattleSpeedProfile.reset()
	AccessibilityProfile.reset()


# A portrait in the tree, so a beat counts down on the engine's own clock. Its skeleton is
# never assigned: a unit without a rig yet is the supported placeholder path, not an error.
func _mounted_portrait() -> SpinePortrait:
	var portrait: SpinePortrait = SpinePortrait.new()
	portrait.custom_minimum_size = Vector2(110.0, 135.0)
	add_child(portrait)
	auto_free(portrait)
	return portrait
#endregion


#region The length the camera is told to size its move to
## A rig-less unit still answers the stage with a length, and answers a different one per rank:
## the shot is stretched over the beat, so the bars close over an action long enough to read
## rather than over a move with nothing behind it.
func test_a_rigless_portrait_reports_a_length_for_every_rank() -> void:
	var portrait: SpinePortrait = _mounted_portrait()
	assert_float(portrait.skill_animation_duration(1, 0)).is_equal(
		SpinePortrait.FALLBACK_SKILL_SECONDS)
	assert_float(portrait.skill_animation_duration(2, 0)).is_equal(
		SpinePortrait.FALLBACK_SKILL_SECONDS)
	assert_float(portrait.skill_animation_duration(1, 1)).is_equal(
		SpinePortrait.FALLBACK_MERGED_SECONDS)
	assert_float(portrait.skill_animation_duration(1, 2)).is_equal(
		SpinePortrait.FALLBACK_SIGNATURE_SECONDS)
	assert_float(portrait.ultimate_animation_duration()).is_equal(
		SpinePortrait.FALLBACK_ULTIMATE_SECONDS)


## The ladder climbs, or a double merge would be paced like the jab it was merged from, and a
## rank this build does not know tops out instead of falling back to the shortest beat.
func test_a_higher_rank_gets_a_longer_beat() -> void:
	assert_float(SpinePortrait.FALLBACK_SKILL_SECONDS).is_less(
		SpinePortrait.FALLBACK_MERGED_SECONDS)
	assert_float(SpinePortrait.FALLBACK_MERGED_SECONDS).is_less(
		SpinePortrait.FALLBACK_SIGNATURE_SECONDS)
	assert_float(SpinePortrait.FALLBACK_SIGNATURE_SECONDS).is_less(
		SpinePortrait.FALLBACK_ULTIMATE_SECONDS)
	for rank: int in [0, 1, 2]:
		assert_float(SpinePortrait.fallback_skill_seconds(rank)).is_equal(
			BattleStage.fallback_anim_seconds(rank))
	assert_float(SpinePortrait.fallback_skill_seconds(9)).is_equal(
		SpinePortrait.FALLBACK_SIGNATURE_SECONDS)


## The stage keeps its own copy of those numbers for a caller with no portrait at all, so the
## two tables are pinned here: a shot sized to one of them and an action lasting the other
## would cut the move off mid-beat.
func test_the_fallback_lengths_match_the_ones_the_stage_sizes_a_shot_to() -> void:
	assert_float(SpinePortrait.FALLBACK_SKILL_SECONDS).is_equal(
		BattleStage.FALLBACK_ANIM_SECONDS)
	assert_float(SpinePortrait.FALLBACK_MERGED_SECONDS).is_equal(
		BattleStage.MERGED_FALLBACK_ANIM_SECONDS)
	assert_float(SpinePortrait.FALLBACK_SIGNATURE_SECONDS).is_equal(
		BattleStage.SIGNATURE_FALLBACK_ANIM_SECONDS)
	assert_float(SpinePortrait.FALLBACK_ULTIMATE_SECONDS).is_equal(
		BattleStage.ULTIMATE_FALLBACK_ANIM_SECONDS)
#endregion


#region The beat counts down to the length the shot was sized to
## The number a caller waits for is the number the stage stretches its shot over: halfway in
## the action is still running, and it ends on its own beat rather than on a timer.
func test_a_beat_counts_down_to_the_number_the_stage_sizes_the_shot_to() -> void:
	var portrait: SpinePortrait = SpinePortrait.new()
	var finished: Array[StringName] = []
	portrait.action_finished.connect(func(anim: StringName) -> void: finished.append(anim))
	assert_bool(portrait._request_fallback_action(
		&"skill1", SpinePortrait.FALLBACK_SKILL_SECONDS, -1.0)).is_true()

	portrait._process(SpinePortrait.FALLBACK_SKILL_SECONDS * 0.5)
	assert_int(finished.size()).is_equal(0)
	portrait._process(SpinePortrait.FALLBACK_SKILL_SECONDS * 0.5)
	assert_int(finished.size()).is_equal(1)
	assert_str(String(finished[0])).is_equal("skill1")
	portrait.free()


## An Ultimate earns the longer beat, so the signature shot is not handed back before the frame
## it closes has opened again.
func test_an_ultimate_beat_outlives_a_skill_beat() -> void:
	var portrait: SpinePortrait = SpinePortrait.new()
	var finished: Array[StringName] = []
	portrait.action_finished.connect(func(anim: StringName) -> void: finished.append(anim))
	assert_bool(portrait._request_fallback_action(
		&"unique", SpinePortrait.FALLBACK_ULTIMATE_SECONDS, -1.0)).is_true()

	portrait._process(SpinePortrait.FALLBACK_SKILL_SECONDS)
	assert_int(finished.size()).is_equal(0)
	portrait._process(SpinePortrait.FALLBACK_ULTIMATE_SECONDS)
	assert_int(finished.size()).is_equal(1)
	portrait.free()


## Reduced motion is a promise about the picture, not about the pacing: the beat still counts
## down, or the board would be handed back over a shot that never opened.
func test_reduced_motion_still_counts_the_beat_down() -> void:
	AccessibilityProfile.reduced_motion = true
	var portrait: SpinePortrait = SpinePortrait.new()
	assert_bool(portrait._request_fallback_action(
		&"skill1", SpinePortrait.FALLBACK_SKILL_SECONDS, -1.0)).is_true()
	portrait._process(SpinePortrait.FALLBACK_SKILL_SECONDS)
	assert_bool(portrait._fallback_running).is_false()
	portrait.free()
#endregion


#region The caller is held for the beat
## The regression itself: a cast used to return before the beat existed, so the scene released
## the stage on the frame the shot started. A caller held for the beat has let frames pass.
func test_a_rigless_cast_holds_its_caller_past_the_frame_it_began() -> void:
	var portrait: SpinePortrait = _mounted_portrait()
	var started: Array[StringName] = []
	var finished: Array[StringName] = []
	portrait.action_started.connect(func(anim: StringName) -> void: started.append(anim))
	portrait.action_finished.connect(func(anim: StringName) -> void: finished.append(anim))
	var frames: Array[int] = [0]
	var count: Callable = func() -> void: frames[0] += 1
	get_tree().process_frame.connect(count)
	await portrait.play_skill_and_wait(1, 0, 1.0)
	get_tree().process_frame.disconnect(count)

	assert_int(frames[0]).is_greater(0)
	assert_int(started.size()).is_equal(1)
	assert_str(String(started[0])).is_equal("skill1")
	assert_int(finished.size()).is_equal(1)


## A chained enemy turn may start while the beat winds down, so the overlap lead is a slice of
## the beat exactly as it is of a real animation - and the beat still finishes on its own.
func test_an_overlapping_caller_is_released_at_its_lead_not_at_the_end() -> void:
	var portrait: SpinePortrait = _mounted_portrait()
	var reached: Array[StringName] = []
	portrait.action_lead_reached.connect(func(anim: StringName) -> void: reached.append(anim))

	await portrait.play_skill_and_wait(1, 0, GameManager.ENEMY_SKILL_OVERLAP_LEAD)

	assert_int(reached.size()).is_equal(1)
	assert_bool(portrait._fallback_running).is_true()


## A unit that dies mid-beat, or a skeleton reloaded under it, must release the caller rather
## than strand it - the promise a real action already makes.
func test_cancelling_the_beat_releases_its_waiter() -> void:
	var portrait: SpinePortrait = _mounted_portrait()
	var finished: Array[StringName] = []
	portrait.action_finished.connect(func(anim: StringName) -> void: finished.append(anim))

	portrait.call_deferred("_clear_action_queue")
	await portrait.play_skill_and_wait(1, 0, 1.0)

	assert_int(finished.size()).is_equal(1)
	assert_bool(portrait._fallback_running).is_false()
#endregion


#region The placeholder art carries the beat
## The placeholder art is the only thing a rig-less unit can move, so the beat throws it: a
## wind-up squash into a strike, then back to rest.
func test_the_placeholder_art_is_thrown_during_the_beat() -> void:
	var portrait: SpinePortrait = _mounted_portrait()
	var art: TextureRect = portrait._fallback
	assert_object(art).is_not_null()
	assert_bool(portrait._request_fallback_action(
		&"skill1", SpinePortrait.FALLBACK_SKILL_SECONDS, -1.0)).is_true()

	portrait._process(SpinePortrait.FALLBACK_SKILL_SECONDS * 0.45)
	assert_float(art.scale.x).is_greater(1.0)
	assert_float(art.scale.y).is_less(1.0)

	portrait._process(SpinePortrait.FALLBACK_SKILL_SECONDS)
	assert_float(art.scale.x).is_equal_approx(1.0, EPSILON)
	assert_float(art.position.y).is_equal_approx(0.0, EPSILON)


## The rank has to be visible on the placeholder too, or the only animation a rig-less unit has
## says a double merge or an Ultimate looks exactly like the jab it was merged from.
func test_a_longer_beat_throws_the_placeholder_further() -> void:
	var plain: SpinePortrait = _mounted_portrait()
	var ultimate: SpinePortrait = _mounted_portrait()
	assert_object(plain._fallback).is_not_null()
	assert_object(ultimate._fallback).is_not_null()
	plain._request_fallback_action(&"skill1", SpinePortrait.FALLBACK_SKILL_SECONDS, -1.0)
	ultimate._request_fallback_action(&"unique", SpinePortrait.FALLBACK_ULTIMATE_SECONDS, -1.0)
	# The same relative point of each beat, which is the frame the strike lands on.
	plain._process(SpinePortrait.FALLBACK_SKILL_SECONDS * 0.45)
	ultimate._process(SpinePortrait.FALLBACK_ULTIMATE_SECONDS * 0.45)
	assert_float(ultimate._fallback.scale.x).is_greater(plain._fallback.scale.x)
	assert_float(ultimate._fallback.position.y).is_less(plain._fallback.position.y)
#endregion
