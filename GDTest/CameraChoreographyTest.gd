class_name CameraChoreographyTest
extends GdUnitTestSuite
## Locks the camera grammar (Core/Stage/CameraChoreography.gd): every move is a whole shot
## that ends where it began, and a skill's own effects - never a character id - decide which
## move it earns.
##
## Headless, because the table is data and the resolver is a pure function. A skill that
## quietly starts earning the wrong move - or a preset whose shares outlive the animation it
## frames - fails here rather than on a player's monitor.

#region Constants
const EPSILON: float = 0.00001
## The shallowest frame a cut may close and still read: it has to clear the depth at which the
## chrome steps off (Scenes/BattleScene/CinematicChrome.gd's FADE_END), with margin, or the bar
## is drawn under a top bar the player is still seeing.
const MIN_FRAME_CLOSE: float = 0.65
## The shortest share of an animation the ease home may take. The return is the move a player
## catches most, and a short one is the snap that made a cut read as the board being flung back
## rather than as a camera coming off its mark.
const MIN_HOME_SHARE: float = 0.20
#endregion

#region Helpers
# Whether a preset closes the cinema frame at all, which is exactly what separates the two
# cinematic tiers from the board-level ones.
func _closes_the_frame(preset_text: String) -> bool:
	for cue: CameraCue in CameraChoreography.cues(StringName(preset_text)):
		if cue.letterbox > 0.0:
			return true
	return false


# The deepest magnification a preset reaches, which is how far into the fight it leans.
func _deepest_zoom(preset_text: String) -> float:
	var deepest: float = 0.0
	for cue: CameraCue in CameraChoreography.cues(StringName(preset_text)):
		deepest = maxf(deepest, cue.zoom)
	return deepest
func _skill(skill_id: String) -> SkillData:
	var db: GameDatabase = DataLoader.db()
	var raw: Variant = db.skills.get(skill_id)
	if not (raw is SkillData):
		return null
	var found: SkillData = raw
	return found


# A stand-in skill built in memory rather than read from the shipped data: the override cases
# mutate it, and the loader's database is a process-wide cache a test must not dirty.
func _damage_skill(
	action: EffectBlock.Action, mode: EffectBlock.TargetMode, count: int
) -> SkillData:
	var block: EffectBlock = EffectBlock.new()
	block.action_type = action
	block.target_mode = mode
	block.target_count = count
	var skill: SkillData = SkillData.new()
	skill.base_effects.append(block)
	return skill
#endregion


#region The shape of a shot
## Every preset has to be a whole shot: its beats add up to exactly the animation it is
## stretched over, and the last beat puts the picture back where it was authored. A preset
## that overran the animation would be clipped mid-move; one that under-ran it would leave the
## picture parked until something else happened. `NONE` is the exception by definition: it has
## no beats because it does not move.
func test_every_preset_but_none_is_a_whole_shot_that_ends_at_rest() -> void:
	assert_int(CameraChoreography.cues(CameraChoreography.NONE).size()).is_equal(0)
	for preset_text: String in CameraChoreography.KNOWN_PRESETS:
		if preset_text == String(CameraChoreography.NONE):
			continue
		var preset: StringName = StringName(preset_text)
		var cues: Array[CameraCue] = CameraChoreography.cues(preset)
		assert_int(cues.size()).override_failure_message(
			"%s has no beats" % preset_text
		).is_greater(1)
		var total: float = 0.0
		for cue: CameraCue in cues:
			total += cue.share()
		assert_float(total).override_failure_message(
			"%s spends %f of the animation" % [preset_text, total]
		).is_equal_approx(1.0, EPSILON)
		var last: CameraCue = cues[cues.size() - 1]
		assert_int(last.zone).is_equal(CameraCue.Zone.BOARD)
		assert_float(last.zoom).is_equal_approx(1.0, EPSILON)
		assert_float(last.vignette).is_equal_approx(0.0, EPSILON)
		assert_float(last.letterbox).is_equal_approx(0.0, EPSILON)
		assert_float(last.hold_share).is_equal_approx(0.0, EPSILON)


## The return is the move a player catches most often, and a short one is the snap this table
## exists to avoid: every shot has to give its ease home a real share of the animation it frames.
func test_every_move_gives_the_return_home_a_watched_runway() -> void:
	for preset_text: String in CameraChoreography.KNOWN_PRESETS:
		if preset_text == String(CameraChoreography.NONE):
			continue
		var cues: Array[CameraCue] = CameraChoreography.cues(StringName(preset_text))
		var last: CameraCue = cues[cues.size() - 1]
		assert_float(last.travel_share).override_failure_message(
			"%s returns home in %f of the animation" % [preset_text, last.travel_share]
		).is_greater_equal(MIN_HOME_SHARE)


## The beat that shows what a hit landed on has to be held long enough for the eye to land on
## it too. Below the rig's own drift threshold the picture has already started leaving, which
## is the shot reading as a pan past the target rather than as a cut onto it. The lengths are
## the rig-less fallback beats the shipped units are measured against.
func test_a_cinematic_cut_holds_the_target_long_enough_to_read_it() -> void:
	var presets: Array[StringName] = [
		CameraChoreography.STRIKE_SINGLE, CameraChoreography.ULT_STRIKE,
	]
	var lengths: Array[float] = [
		BattleStage.SIGNATURE_FALLBACK_ANIM_SECONDS,
		BattleStage.ULTIMATE_FALLBACK_ANIM_SECONDS,
	]
	for index: int in presets.size():
		var cues: Array[CameraCue] = CameraChoreography.cues(presets[index])
		var held: float = cues[1].hold_share * lengths[index]
		assert_float(held).override_failure_message(
			"%s holds its target for %fs of %fs" % [presets[index], held, lengths[index]]
		).is_greater_equal(BattleCameraRig.HOLD_DRIFT_SECONDS)


## A strike is two beats: the caster, then what it landed on. One beat would leave the player
## watching a camera that never showed them the hit - and the gentle tier has to show it too,
## or a merged card is a lean toward nothing.
func test_a_strike_frames_the_caster_and_then_what_it_landed_on() -> void:
	for preset: StringName in [
		CameraChoreography.STRIKE_SINGLE, CameraChoreography.FOLLOW_STRIKE_SINGLE,
	]:
		var single: Array[CameraCue] = CameraChoreography.cues(preset)
		assert_int(single[0].zone).is_equal(CameraCue.Zone.CASTER)
		assert_int(single[1].zone).is_equal(CameraCue.Zone.TARGET)
		assert_float(single[1].zoom).is_greater(single[0].zoom)

	var wide: Array[CameraCue] = CameraChoreography.cues(CameraChoreography.STRIKE_AOE)
	assert_int(wide[1].zone).is_equal(CameraCue.Zone.FOE_ROW)
	var follow_wide: Array[CameraCue] = CameraChoreography.cues(
		CameraChoreography.FOLLOW_STRIKE_AOE)
	assert_int(follow_wide[1].zone).is_equal(CameraCue.Zone.FOE_ROW)


## A banner is not a reason to whip the camera across the board: a party shield or a self
## buff frames the caster's own side and never shows the enemy row at all, at any tier.
func test_a_support_move_never_crosses_to_the_enemy_row() -> void:
	for preset: StringName in [
		CameraChoreography.FOLLOW_SUPPORT_ALLY, CameraChoreography.FOLLOW_SUPPORT_SELF,
		CameraChoreography.SUPPORT_ALLY, CameraChoreography.SUPPORT_SELF,
		CameraChoreography.ULT_SUPPORT,
	]:
		for cue: CameraCue in CameraChoreography.cues(preset):
			var allowed: bool = cue.zone in [
				CameraCue.Zone.CASTER, CameraCue.Zone.SELF_ROW, CameraCue.Zone.BOARD,
			]
			assert_bool(allowed).override_failure_message(
				"%s frames zone %d" % [preset, cue.zone]
			).is_true()


## An Ultimate is the signature beat, so it has to arrive closer and darker than the cut the
## same skill would otherwise earn. Otherwise the gauge you saved all run buys a cut nobody can
## tell from the one before it.
func test_an_ultimate_arrives_closer_and_darker_than_the_cut_below_it() -> void:
	var plain: Array[CameraCue] = CameraChoreography.cues(CameraChoreography.STRIKE_SINGLE)
	var ultimate: Array[CameraCue] = CameraChoreography.cues(CameraChoreography.ULT_STRIKE)
	assert_float(ultimate[0].zoom).is_greater(plain[0].zoom)
	assert_float(ultimate[1].zoom).is_greater(plain[1].zoom)
	assert_float(ultimate[1].vignette).is_greater(plain[1].vignette)


## The cinema frame has to be earned by the move, not left on: only the two cinematic tiers
## close it, only an Ultimate closes it all the way, and the home beat always opens it again.
func test_an_ultimate_closes_the_frame_further_than_a_signature_cut() -> void:
	for preset_text: String in CameraChoreography.KNOWN_PRESETS:
		var cinematic: bool = not preset_text.begins_with("follow_") \
			and preset_text != String(CameraChoreography.NONE)
		if cinematic:
			assert_bool(_closes_the_frame(preset_text)).override_failure_message(
				"%s never closes the frame" % preset_text
			).is_true()
		else:
			assert_bool(_closes_the_frame(preset_text)).override_failure_message(
				"%s takes the screen for a card that did not earn it" % preset_text
			).is_false()
	var plain: Array[CameraCue] = CameraChoreography.cues(CameraChoreography.STRIKE_SINGLE)
	var ultimate: Array[CameraCue] = CameraChoreography.cues(CameraChoreography.ULT_STRIKE)
	assert_float(ultimate[1].letterbox).is_greater(plain[1].letterbox)
	assert_float(ultimate[1].letterbox).is_equal_approx(1.0, EPSILON)


## A frame too shallow to clear the top bar and the card hand is a frame nobody sees: the bars
## are drawn under the HUD (Scenes/BattleScene/BattleStage.gd), so a cut has to close past the
## chrome at its deepest beat - and the board-level tiers have to leave the frame open.
func test_every_move_closes_a_frame_that_clears_the_hud_or_none_at_all() -> void:
	for preset_text: String in CameraChoreography.KNOWN_PRESETS:
		var deepest: float = 0.0
		for cue: CameraCue in CameraChoreography.cues(StringName(preset_text)):
			deepest = maxf(deepest, cue.letterbox)
		var honest: bool = deepest <= 0.0 or deepest >= MIN_FRAME_CLOSE
		assert_bool(honest).override_failure_message(
			"%s closes %f of the frame: neither open nor clear of the HUD" % [
				preset_text, deepest
			]
		).is_true()
#endregion


#region Which move a skill earns
## The shipped skills, read from the data the game actually loads: the camera has to answer
## what each skill does, not what its name suggests. Asked at the signature rank, which is the
## tier where the move is decided by the effects alone.
func test_the_shipped_skills_earn_the_move_their_effects_describe() -> void:
	var cut: int = CameraChoreography.SIGNATURE_RANK
	assert_str(str(CameraChoreography.resolve_preset(
		_skill("striker_1"), false, false, cut))).is_equal("strike_single")
	assert_str(str(CameraChoreography.resolve_preset(
		_skill("striker_2"), false, false, cut))).is_equal("strike_aoe")
	assert_str(str(CameraChoreography.resolve_preset(
		_skill("boss_enemy_2"), false, false, cut))).is_equal("strike_aoe")
	assert_str(str(CameraChoreography.resolve_preset(
		_skill("healer_2"), false, false, cut))).is_equal("support_ally")
	assert_str(str(CameraChoreography.resolve_preset(
		_skill("buff_2"), false, false, cut))).is_equal("support_self")
	assert_str(str(CameraChoreography.resolve_preset(_skill("striker_ult"), true, false))).is_equal(
		"ult_strike")
	assert_str(str(CameraChoreography.resolve_preset(_skill("healer_ult"), true, false))).is_equal(
		"ult_support")
	assert_str(str(CameraChoreography.resolve_preset(_skill("buff_ult"), true, false))).is_equal(
		"ult_support")


## The rank is the whole tier ladder: a plain card plays on the board, a merged one is followed,
## and a double merge takes the screen. This is the case that stops a camera from cutting on
## every jab the player throws.
func test_the_rank_picks_the_tier_and_a_plain_card_never_moves() -> void:
	var strike: SkillData = _damage_skill(
		EffectBlock.Action.DEAL_DAMAGE, EffectBlock.TargetMode.PICK_N_ENEMY, 1)
	var support: SkillData = _damage_skill(
		EffectBlock.Action.GAIN_SHIELD, EffectBlock.TargetMode.PICK_N_ALLY, 1)
	# A plain card is the one a player throws three of a turn: it must not take the screen.
	assert_str(str(CameraChoreography.resolve_preset(strike, false, false, 0))).is_equal("none")
	assert_str(str(CameraChoreography.resolve_preset(support, false, false, 0))).is_equal("none")
	assert_int(CameraChoreography.cues(CameraChoreography.NONE).size()).is_equal(0)
	# A merge is worth a lean and keeps the frame open; a double merge closes it.
	assert_str(str(CameraChoreography.resolve_preset(
		strike, false, false, CameraChoreography.FOLLOW_RANK))).is_equal("follow_strike_single")
	assert_str(str(CameraChoreography.resolve_preset(
		strike, false, false, CameraChoreography.SIGNATURE_RANK))).is_equal("strike_single")
	assert_str(str(CameraChoreography.resolve_preset(
		support, false, false, CameraChoreography.FOLLOW_RANK))).is_equal("follow_support_ally")
	assert_str(str(CameraChoreography.resolve_preset(
		support, false, false, CameraChoreography.SIGNATURE_RANK))).is_equal("support_ally")
	# An Ultimate outranks every tier, whatever rank it was asked at.
	for rank: int in [0, CameraChoreography.FOLLOW_RANK, CameraChoreography.SIGNATURE_RANK]:
		assert_str(str(CameraChoreography.resolve_preset(strike, true, false, rank))).is_equal(
			"ult_strike")


## The ladder has to climb: each tier arrives closer to the action than the one below it, which
## is what a player reads as "that one was worth more".
func test_each_tier_arrives_closer_than_the_one_below_it() -> void:
	assert_float(_deepest_zoom("follow_strike_single")).is_greater(1.0)
	assert_float(_deepest_zoom("strike_single")).is_greater(_deepest_zoom("follow_strike_single"))
	assert_float(_deepest_zoom("ult_strike")).is_greater(_deepest_zoom("strike_single"))


## Merging changes which effects are in play, so it changes the move: a merge that turns a jab
## into a sweep has to be framed as a sweep - at whichever tier the rank put it on.
func test_a_merged_skill_is_framed_by_its_merged_effects() -> void:
	var skill: SkillData = _damage_skill(
		EffectBlock.Action.DEAL_DAMAGE, EffectBlock.TargetMode.PICK_N_ENEMY, 1)
	var sweep: SkillData = _damage_skill(
		EffectBlock.Action.DEAL_DAMAGE, EffectBlock.TargetMode.ALL_ENEMIES, 0)
	skill.merged_effects.append(sweep.base_effects[0])
	var follow: int = CameraChoreography.FOLLOW_RANK
	var cut: int = CameraChoreography.SIGNATURE_RANK
	assert_str(str(CameraChoreography.resolve_preset(skill, false, false, follow))).is_equal(
		"follow_strike_single")
	assert_str(str(CameraChoreography.resolve_preset(skill, false, true, follow))).is_equal(
		"follow_strike_aoe")
	assert_str(str(CameraChoreography.resolve_preset(skill, false, false, cut))).is_equal(
		"strike_single")
	assert_str(str(CameraChoreography.resolve_preset(skill, false, true, cut))).is_equal(
		"strike_aoe")


## A skill that names a move gets that move - the reuse path a signature shot takes, and the
## way a designer shuts the camera off for one skill - and an unknown name falls back to the
## inferred one rather than leaving the stage without a shot.
func test_a_named_preset_wins_and_an_unknown_one_falls_back() -> void:
	var cut: int = CameraChoreography.SIGNATURE_RANK
	var skill: SkillData = _damage_skill(
		EffectBlock.Action.DEAL_DAMAGE, EffectBlock.TargetMode.PICK_N_ENEMY, 1)
	skill.camera_preset = "ult_strike"
	assert_str(str(CameraChoreography.resolve_preset(skill, false, false, cut))).is_equal(
		"ult_strike")
	skill.camera_preset = "none"
	assert_str(str(CameraChoreography.resolve_preset(skill, false, false, cut))).is_equal("none")
	skill.camera_preset = "not_a_move"
	assert_str(str(CameraChoreography.resolve_preset(skill, false, false, cut))).is_equal(
		"strike_single")
	skill.camera_preset = ""
	assert_str(str(CameraChoreography.resolve_preset(skill, false, false, cut))).is_equal(
		"strike_single")


## A caller with no skill at all - the fallback path - still gets a decision this build knows,
## so the stage never asks for a preset that is not in the table.
func test_a_caller_without_a_skill_still_gets_a_known_move() -> void:
	for rank: int in [0, CameraChoreography.FOLLOW_RANK, CameraChoreography.SIGNATURE_RANK]:
		assert_bool(CameraChoreography.is_known(
			CameraChoreography.resolve_preset(null, false, false, rank))).is_true()
		assert_bool(CameraChoreography.is_known(
			CameraChoreography.resolve_preset(null, true, false, rank))).is_true()


## Every shipped skill, at every rank and as an Ultimate, resolves to a move the table knows.
## This is the case a skill added to skills.json cannot skip.
func test_every_shipped_skill_resolves_to_a_known_move() -> void:
	var db: GameDatabase = DataLoader.db()
	assert_int(db.skills.size()).is_greater(0)
	for skill_id: String in db.skills:
		var raw: Variant = db.skills[skill_id]
		if not (raw is SkillData):
			continue
		var skill: SkillData = raw
		for preset: StringName in [
			CameraChoreography.resolve_preset(skill, false, false, 0),
			CameraChoreography.resolve_preset(skill, false, true, 0),
			CameraChoreography.resolve_preset(
				skill, false, false, CameraChoreography.FOLLOW_RANK),
			CameraChoreography.resolve_preset(
				skill, false, true, CameraChoreography.FOLLOW_RANK),
			CameraChoreography.resolve_preset(
				skill, false, false, CameraChoreography.SIGNATURE_RANK),
			CameraChoreography.resolve_preset(
				skill, false, true, CameraChoreography.SIGNATURE_RANK),
			CameraChoreography.resolve_preset(skill, true, false),
			CameraChoreography.resolve_preset(skill, true, true),
		]:
			assert_bool(CameraChoreography.is_known(preset)).override_failure_message(
				"%s resolved to %s" % [skill_id, preset]
			).is_true()


## The stage asks for cues by name, so "known" has to mean "has beats" - except `none`, which
## is known precisely because it has none. A typo still lands on the gentle fallback rather than
## on an empty shot and a camera that never moved.
func test_every_known_preset_but_none_has_beats() -> void:
	for preset_text: String in CameraChoreography.KNOWN_PRESETS:
		var beats: int = CameraChoreography.cues(StringName(preset_text)).size()
		if preset_text == String(CameraChoreography.NONE):
			assert_int(beats).is_equal(0)
			continue
		assert_int(beats).override_failure_message(
			"%s has no beats" % preset_text
		).is_greater(0)
	assert_int(CameraChoreography.cues(&"not_a_move").size()).is_greater(0)
	assert_bool(CameraChoreography.is_known(&"not_a_move")).is_false()
	assert_bool(CameraChoreography.is_known(CameraChoreography.NONE)).is_true()
#endregion
