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
## The shallowest frame a move may close and still read: below this the frosted bars sit
## entirely under the top bar and the card hand, which is a frame nobody sees.
const MIN_FRAME_CLOSE: float = 0.4
#endregion

#region Helpers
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
## picture parked until something else happened.
func test_every_preset_is_a_whole_shot_that_ends_at_rest() -> void:
	for preset_text: String in CameraChoreography.KNOWN_PRESETS:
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


## A strike is two beats: the caster, then what it landed on. One beat would leave the player
## watching a camera that never showed them the hit.
func test_a_strike_frames_the_caster_and_then_what_it_landed_on() -> void:
	var single: Array[CameraCue] = CameraChoreography.cues(CameraChoreography.STRIKE_SINGLE)
	assert_int(single[0].zone).is_equal(CameraCue.Zone.CASTER)
	assert_int(single[1].zone).is_equal(CameraCue.Zone.TARGET)
	assert_float(single[1].zoom).is_greater(single[0].zoom)

	var wide: Array[CameraCue] = CameraChoreography.cues(CameraChoreography.STRIKE_AOE)
	assert_int(wide[1].zone).is_equal(CameraCue.Zone.FOE_ROW)


## A banner is not a reason to whip the camera across the board: a party shield or a self
## buff frames the caster's own side and never shows the enemy row at all.
func test_a_support_move_never_crosses_to_the_enemy_row() -> void:
	for preset: StringName in [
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


## An Ultimate is the signature beat, so it has to arrive closer and darker than the ordinary
## move the same skill would otherwise earn. Otherwise the gauge you saved all run buys a cut
## nobody can tell from the one before it.
func test_an_ultimate_arrives_closer_and_darker_than_a_plain_skill() -> void:
	var plain: Array[CameraCue] = CameraChoreography.cues(CameraChoreography.STRIKE_SINGLE)
	var ultimate: Array[CameraCue] = CameraChoreography.cues(CameraChoreography.ULT_STRIKE)
	assert_float(ultimate[0].zoom).is_greater(plain[0].zoom)
	assert_float(ultimate[1].zoom).is_greater(plain[1].zoom)
	assert_float(ultimate[1].vignette).is_greater(plain[1].vignette)


## The cinema frame has to be earned by the move, not left on: every shot closes it somewhere,
## only an Ultimate closes it all the way, and the home beat always opens it again.
func test_an_ultimate_closes_the_frame_further_than_a_plain_skill() -> void:
	for preset_text: String in CameraChoreography.KNOWN_PRESETS:
		var cues: Array[CameraCue] = CameraChoreography.cues(StringName(preset_text))
		var deepest: float = 0.0
		for cue: CameraCue in cues:
			deepest = maxf(deepest, cue.letterbox)
		assert_float(deepest).override_failure_message(
			"%s never closes the frame" % preset_text).is_greater(0.0)
	var plain: Array[CameraCue] = CameraChoreography.cues(CameraChoreography.STRIKE_SINGLE)
	var ultimate: Array[CameraCue] = CameraChoreography.cues(CameraChoreography.ULT_STRIKE)
	assert_float(ultimate[1].letterbox).is_greater(plain[1].letterbox)
	assert_float(ultimate[1].letterbox).is_equal_approx(1.0, EPSILON)


## A frame too shallow to clear the top bar and the card hand is a frame nobody sees: the bars
## are drawn under the HUD (Scenes/BattleScene/BattleStage.gd), so every move - a support heal
## and an enemy's own buff included - has to close past the chrome at its deepest beat.
func test_every_move_closes_a_frame_that_clears_the_hud() -> void:
	for preset_text: String in CameraChoreography.KNOWN_PRESETS:
		var deepest: float = 0.0
		for cue: CameraCue in CameraChoreography.cues(StringName(preset_text)):
			deepest = maxf(deepest, cue.letterbox)
		assert_float(deepest).override_failure_message(
			"%s closes only %f of the frame" % [preset_text, deepest]
		).is_greater_equal(MIN_FRAME_CLOSE)
#endregion


#region Which move a skill earns
## The shipped skills, read from the data the game actually loads: the camera has to answer
## what each skill does, not what its name suggests.
func test_the_shipped_skills_earn_the_move_their_effects_describe() -> void:
	assert_str(str(CameraChoreography.resolve_preset(_skill("striker_1"), false, false))).is_equal(
		"strike_single")
	assert_str(str(CameraChoreography.resolve_preset(_skill("striker_2"), false, false))).is_equal(
		"strike_aoe")
	assert_str(str(CameraChoreography.resolve_preset(_skill("boss_enemy_2"), false, false))).is_equal(
		"strike_aoe")
	assert_str(str(CameraChoreography.resolve_preset(_skill("healer_2"), false, false))).is_equal(
		"support_ally")
	assert_str(str(CameraChoreography.resolve_preset(_skill("buff_2"), false, false))).is_equal(
		"support_self")
	assert_str(str(CameraChoreography.resolve_preset(_skill("striker_ult"), true, false))).is_equal(
		"ult_strike")
	assert_str(str(CameraChoreography.resolve_preset(_skill("healer_ult"), true, false))).is_equal(
		"ult_support")
	assert_str(str(CameraChoreography.resolve_preset(_skill("buff_ult"), true, false))).is_equal(
		"ult_support")


## Merging changes which effects are in play, so it changes the move: a merge that turns a jab
## into a sweep has to be framed as a sweep.
func test_a_merged_skill_is_framed_by_its_merged_effects() -> void:
	var skill: SkillData = _damage_skill(
		EffectBlock.Action.DEAL_DAMAGE, EffectBlock.TargetMode.PICK_N_ENEMY, 1)
	var sweep: SkillData = _damage_skill(
		EffectBlock.Action.DEAL_DAMAGE, EffectBlock.TargetMode.ALL_ENEMIES, 0)
	skill.merged_effects.append(sweep.base_effects[0])
	assert_str(str(CameraChoreography.resolve_preset(skill, false, false))).is_equal("strike_single")
	assert_str(str(CameraChoreography.resolve_preset(skill, false, true))).is_equal("strike_aoe")


## A skill that names a move gets that move - the reuse path a signature shot takes - and an
## unknown name falls back to the inferred one rather than leaving the stage without a shot.
func test_a_named_preset_wins_and_an_unknown_one_falls_back() -> void:
	var skill: SkillData = _damage_skill(
		EffectBlock.Action.DEAL_DAMAGE, EffectBlock.TargetMode.PICK_N_ENEMY, 1)
	skill.camera_preset = "ult_strike"
	assert_str(str(CameraChoreography.resolve_preset(skill, false, false))).is_equal("ult_strike")
	skill.camera_preset = "not_a_move"
	assert_str(str(CameraChoreography.resolve_preset(skill, false, false))).is_equal(
		"strike_single")
	skill.camera_preset = ""
	assert_str(str(CameraChoreography.resolve_preset(skill, false, false))).is_equal(
		"strike_single")


## A caller with no skill at all - the fallback path - still gets a move this build knows, so
## the stage never asks for a preset that is not in the table.
func test_a_caller_without_a_skill_still_gets_a_known_move() -> void:
	assert_bool(CameraChoreography.is_known(
		CameraChoreography.resolve_preset(null, false, false))).is_true()
	assert_bool(CameraChoreography.is_known(
		CameraChoreography.resolve_preset(null, true, false))).is_true()


## Every shipped skill, in both merge states and as an Ultimate, resolves to a move the table
## knows. This is the case a skill added to skills.json cannot skip.
func test_every_shipped_skill_resolves_to_a_known_move() -> void:
	var db: GameDatabase = DataLoader.db()
	assert_int(db.skills.size()).is_greater(0)
	for skill_id: String in db.skills:
		var raw: Variant = db.skills[skill_id]
		if not (raw is SkillData):
			continue
		var skill: SkillData = raw
		for preset: StringName in [
			CameraChoreography.resolve_preset(skill, false, false),
			CameraChoreography.resolve_preset(skill, false, true),
			CameraChoreography.resolve_preset(skill, true, false),
			CameraChoreography.resolve_preset(skill, true, true),
		]:
			assert_bool(CameraChoreography.is_known(preset)).override_failure_message(
				"%s resolved to %s" % [skill_id, preset]
			).is_true()


## The stage asks for cues by name, so "known" has to mean "has beats", or a typo would give an
## empty shot and a camera that never moved.
func test_every_known_preset_has_beats() -> void:
	for preset_text: String in CameraChoreography.KNOWN_PRESETS:
		assert_int(CameraChoreography.cues(StringName(preset_text)).size()).is_greater(0)
	assert_int(CameraChoreography.cues(&"not_a_move").size()).is_greater(0)
	assert_bool(CameraChoreography.is_known(&"not_a_move")).is_false()
#endregion
