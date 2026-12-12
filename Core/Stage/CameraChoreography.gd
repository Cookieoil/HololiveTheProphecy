class_name CameraChoreography
extends RefCounted
## The camera's script: which move each kind of skill earns, and how many beats that move
## has. One table here is what keeps every cut in the game deliberate, so no author places
## a camera by hand and a new character inherits the grammar by existing.
##
## A preset is inferred from the skill itself - what its effects do and who they land on -
## so the shipped data needs no new field. A skill that deserves its own move names one in
## `camera_preset` (Data/json/skills.json), and the same preset can be shared by any number
## of skills: a signature shot is reused on purpose, not duplicated per character.
##
## Every preset's shares add up to the whole animation, because the last beat of every shot
## is the ease home. A move therefore always ends before the action it frames does, and every
## beat also says how far the cinema bars close: a plain skill frames the shot, an Ultimate
## closes it, and no unit is left with a move too shallow to read over the HUD.
##
## Pure data and pure functions - no nodes, no scene, no clock - so
## GDTest/CameraChoreographyTest.gd pins the grammar headlessly.

#region Constants
## A single-target attack: wind up on the caster, then follow the strike to its target.
const STRIKE_SINGLE: StringName = &"strike_single"
## An attack that lands on a whole row: wind up, then widen onto that row.
const STRIKE_AOE: StringName = &"strike_aoe"
## A heal, shield or buff that lands on the caster's own side.
const SUPPORT_ALLY: StringName = &"support_ally"
## A self-buff, a card draw or a hand edit: only the caster is framed, the board holds still.
const SUPPORT_SELF: StringName = &"support_self"
## The signature beat: a deeper, dimmed cut on the caster, then the strike.
const ULT_STRIKE: StringName = &"ult_strike"
const ULT_STRIKE_AOE: StringName = &"ult_strike_aoe"
## A support Ultimate: it holds the caster, then opens onto the whole row.
const ULT_SUPPORT: StringName = &"ult_support"
## Every preset this build knows, which is also what data validation checks against.
const KNOWN_PRESETS: PackedStringArray = [
	"strike_single", "strike_aoe", "support_ally", "support_self",
	"ult_strike", "ult_strike_aoe", "ult_support",
]
#endregion

#region Public Methods
## Whether `preset` is one of the moves above.
static func is_known(preset: StringName) -> bool:
	return KNOWN_PRESETS.has(String(preset))


## The beats of one preset, in play order. The last beat is always the ease home, so a shot
## never needs a separate release to finish and can never leave the picture zoomed in.
## Travel is given the larger share of every beat on purpose: a move that has to accelerate
## and settle needs the room, and a short one is the lurch this table exists to avoid.
static func cues(preset: StringName) -> Array[CameraCue]:
	var beats: Array[CameraCue]
	match preset:
		STRIKE_SINGLE:
			beats = [
				_beat(CameraCue.Zone.CASTER, 1.10, 0.35, 0.26, 0.10, 0.45,
					CameraCue.Ease.ARRIVE),
				_beat(CameraCue.Zone.TARGET, 1.13, 0.45, 0.26, 0.16, 0.65),
				_home(0.22),
			]
		STRIKE_AOE:
			beats = [
				_beat(CameraCue.Zone.CASTER, 1.08, 0.28, 0.24, 0.08, 0.45,
					CameraCue.Ease.ARRIVE),
				_beat(CameraCue.Zone.FOE_ROW, 1.05, 0.38, 0.28, 0.18, 0.70),
				_home(0.22),
			]
		SUPPORT_ALLY:
			beats = [
				_beat(CameraCue.Zone.CASTER, 1.07, 0.22, 0.20, 0.16, 0.42,
					CameraCue.Ease.ARRIVE),
				_beat(CameraCue.Zone.SELF_ROW, 1.08, 0.20, 0.18, 0.22, 0.58),
				_home(0.24),
			]
		SUPPORT_SELF:
			beats = [
				_beat(CameraCue.Zone.CASTER, 1.06, 0.18, 0.24, 0.28, 0.55,
					CameraCue.Ease.ARRIVE),
				_home(0.48),
			]
		ULT_STRIKE:
			beats = [
				_beat(CameraCue.Zone.CASTER, 1.18, 0.70, 0.32, 0.12, 0.78,
					CameraCue.Ease.ARRIVE),
				_beat(CameraCue.Zone.TARGET, 1.22, 1.00, 0.32, 0.06, 1.0),
				_home(0.18),
			]
		ULT_STRIKE_AOE:
			beats = [
				_beat(CameraCue.Zone.CASTER, 1.16, 0.65, 0.32, 0.10, 0.78,
					CameraCue.Ease.ARRIVE),
				_beat(CameraCue.Zone.FOE_ROW, 1.14, 1.00, 0.34, 0.06, 1.0),
				_home(0.18),
			]
		ULT_SUPPORT:
			beats = [
				_beat(CameraCue.Zone.CASTER, 1.16, 0.60, 0.30, 0.14, 0.72,
					CameraCue.Ease.ARRIVE),
				_beat(CameraCue.Zone.SELF_ROW, 1.08, 0.45, 0.26, 0.10, 0.92),
				_home(0.20),
			]
		_:
			beats = [
				_beat(CameraCue.Zone.CASTER, 1.08, 0.30, 0.24, 0.14, 0.48,
					CameraCue.Ease.ARRIVE),
				_home(0.62),
			]
	return beats


## Which move a skill earns. An explicit `camera_preset` wins; otherwise the skill's own
## effects decide, so a skill the data has never named still gets a deliberate shot.
## @param skill - the skill being cast, null when the caller only has a unit
## @param is_ultimate - whether this is the unit's signature beat
## @param is_merged - which of the skill's effects are in play
static func resolve_preset(skill: SkillData, is_ultimate: bool, is_merged: bool) -> StringName:
	if skill != null and not skill.camera_preset.is_empty():
		var named: StringName = StringName(skill.camera_preset)
		if is_known(named):
			return named
	var offensive: bool = _is_offensive(skill, is_merged)
	var wide: bool = _is_wide(skill, is_merged)
	if is_ultimate:
		if not offensive:
			return ULT_SUPPORT
		return ULT_STRIKE_AOE if wide else ULT_STRIKE
	if offensive:
		return STRIKE_AOE if wide else STRIKE_SINGLE
	return SUPPORT_ALLY if _reaches_allies(skill, is_merged) else SUPPORT_SELF
#endregion

#region Private Methods
static func _beat(
	zone: CameraCue.Zone,
	zoom: float,
	vignette: float,
	travel: float,
	hold: float,
	letterbox: float,
	ease_mode: CameraCue.Ease = CameraCue.Ease.GLIDE
) -> CameraCue:
	return CameraCue.make(zone, zoom, vignette, travel, hold, ease_mode, letterbox)


# The last beat of every shot: the picture back where it was authored, the frame open.
static func _home(share: float) -> CameraCue:
	return CameraCue.make(CameraCue.Zone.BOARD, 1.0, 0.0, share, 0.0, CameraCue.Ease.GLIDE)


static func _effects(skill: SkillData, is_merged: bool) -> Array[SkillEffect]:
	if skill == null:
		var none: Array[SkillEffect] = []
		return none
	return skill.get_active_effects(is_merged)


# A skill that takes something off the board earns a cut across it. Shields, heals, card
# edits and self-buffs do not, which is why the healer's own shield never whips the camera.
static func _is_offensive(skill: SkillData, is_merged: bool) -> bool:
	for effect: SkillEffect in _effects(skill, is_merged):
		var block: EffectBlock = effect as EffectBlock
		if block == null:
			continue
		match block.action_type:
			EffectBlock.Action.DEAL_DAMAGE, EffectBlock.Action.DEAL_TRUE_DAMAGE, \
			EffectBlock.Action.REDUCE_SHIELD:
				return true
	return false


# A row-wide skill earns the wide frame; a single target keeps the close one.
static func _is_wide(skill: SkillData, is_merged: bool) -> bool:
	for effect: SkillEffect in _effects(skill, is_merged):
		var block: EffectBlock = effect as EffectBlock
		if block == null:
			continue
		if block.target_mode == EffectBlock.TargetMode.ALL_ENEMIES:
			return true
		if block.target_mode == EffectBlock.TargetMode.PICK_N_ENEMY and block.target_count > 1:
			return true
	return false


# Whether the skill reaches anyone but its caster, which is what separates a party support
# move from a self-buff that only needs its own caster in frame.
static func _reaches_allies(skill: SkillData, is_merged: bool) -> bool:
	for effect: SkillEffect in _effects(skill, is_merged):
		var block: EffectBlock = effect as EffectBlock
		if block == null:
			continue
		match block.target_mode:
			EffectBlock.TargetMode.ALL_ALLIES, EffectBlock.TargetMode.PICK_N_ALLY:
				return true
	return false
#endregion

