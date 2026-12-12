class_name CameraChoreography
extends RefCounted
## The camera's script: which move each kind of skill earns, and how many beats that move
## has. One table here is what keeps every cut in the game deliberate, so no author places
## a camera by hand and a new character inherits the grammar by existing.
##
## Four tiers, and only the top one takes the screen: a plain incantation plays on the board
## with no move at all, a merged one earns a gentle follow, a double-merged one earns the
## signature cut, and an Ultimate closes the frame. A cut on every jab is how a camera stops
## meaning anything.
##
## A preset is inferred from the skill itself - its effects, who they land on, and the rank it
## was played at - so the shipped data needs no new field; a skill that deserves its own move
## names one in `camera_preset`. Every preset's shares add up to the whole animation and end
## on the ease home, so a move always finishes before the action it frames.
##
## Pure data and pure functions - no nodes, no scene, no clock - so
## GDTest/CameraChoreographyTest.gd pins the grammar headlessly.

#region Constants
## The rank at which an incantation stops playing on the board and earns a camera follow, and
## the rank at which it earns the signature cut. The ranks are the game's own: 0 plain, 1
## merged, 2 double merged (Core/Card.gd), so a data author reads them the way a player does.
const FOLLOW_RANK: int = 1
const SIGNATURE_RANK: int = 2
## No move at all: the camera holds the board still and the action plays on the unit itself.
## A plain incantation earns this, because the card a player throws two or three times a turn
## is the one a cut would wear out.
const NONE: StringName = &"none"
## A gentle follow on a merged incantation: the picture leans toward the action and comes back,
## with the frame open and the HUD in place. Enough to feel the upgrade, never enough to take
## the screen for a card the player still has two more of.
const FOLLOW_STRIKE_SINGLE: StringName = &"follow_strike_single"
const FOLLOW_STRIKE_AOE: StringName = &"follow_strike_aoe"
const FOLLOW_SUPPORT_ALLY: StringName = &"follow_support_ally"
const FOLLOW_SUPPORT_SELF: StringName = &"follow_support_self"
## The signature cut a double-merged incantation earns: the frame closes and the chrome steps
## off, because a double merge is the one card in a turn the player built toward.
const STRIKE_SINGLE: StringName = &"strike_single"
const STRIKE_AOE: StringName = &"strike_aoe"
const SUPPORT_ALLY: StringName = &"support_ally"
const SUPPORT_SELF: StringName = &"support_self"
## The full frame: a deeper, dimmed cut on the caster, a long hold, then the strike.
const ULT_STRIKE: StringName = &"ult_strike"
const ULT_STRIKE_AOE: StringName = &"ult_strike_aoe"
## A support Ultimate: it holds the caster, then opens onto the whole row.
const ULT_SUPPORT: StringName = &"ult_support"
## Every preset this build knows, which is also what data validation checks against. Written
## in tier order, so the list reads as the ladder a card climbs.
const KNOWN_PRESETS: PackedStringArray = [
	"none",
	"follow_strike_single", "follow_strike_aoe", "follow_support_ally", "follow_support_self",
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
## Travel is given the larger share of every move on purpose: a beat that has to accelerate
## and settle needs the room, and a short one is the lurch this table exists to avoid. The
## hold that follows it is sized to be read, because a pose the eye catches on the way out is
## a beat that never said what it showed.
## `NONE` is the one preset with no beats, which is what "do not move" means here.
static func cues(preset: StringName) -> Array[CameraCue]:
	match preset:
		NONE:
			return []
		FOLLOW_STRIKE_SINGLE, FOLLOW_STRIKE_AOE, FOLLOW_SUPPORT_ALLY, FOLLOW_SUPPORT_SELF:
			return _follow_beats(preset)
		STRIKE_SINGLE, STRIKE_AOE, SUPPORT_ALLY, SUPPORT_SELF:
			return _cut_beats(preset)
		ULT_STRIKE, ULT_STRIKE_AOE, ULT_SUPPORT:
			return _ult_beats(preset)
	# A name this build does not know still moves, and moves gently: the tier a caller could
	# not describe is the one that must never take the screen by surprise.
	return _follow_beats(FOLLOW_STRIKE_SINGLE)


## Which move a skill earns. An explicit `camera_preset` wins; otherwise the skill's own
## effects decide its shape and the rank it was played at decides whether it moves at all.
## @param skill - the skill being cast, null when the caller only has a unit
## @param is_ultimate - whether this is the unit's signature beat
## @param is_merged - which of the skill's effects are in play
## @param rank - 0 plain, 1 merged, 2 double merged
static func resolve_preset(
	skill: SkillData, is_ultimate: bool, is_merged: bool, rank: int = 0
) -> StringName:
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
	if rank >= SIGNATURE_RANK:
		if offensive:
			return STRIKE_AOE if wide else STRIKE_SINGLE
		return SUPPORT_ALLY if _reaches_allies(skill, is_merged) else SUPPORT_SELF
	if rank >= FOLLOW_RANK:
		if offensive:
			return FOLLOW_STRIKE_AOE if wide else FOLLOW_STRIKE_SINGLE
		return FOLLOW_SUPPORT_ALLY if _reaches_allies(skill, is_merged) else FOLLOW_SUPPORT_SELF
	return NONE
#endregion

#region Private Methods
# The gentlest tier: the picture leans toward the action and comes back with the frame open,
# which is what a merged card earns without the HUD blinking out of the way.
static func _follow_beats(preset: StringName) -> Array[CameraCue]:
	var beats: Array[CameraCue]
	match preset:
		FOLLOW_STRIKE_AOE:
			beats = [
				_beat(CameraCue.Zone.CASTER, 1.10, 0.14, 0.14, 0.12, 0.0,
					CameraCue.Ease.ARRIVE),
				_beat(CameraCue.Zone.FOE_ROW, 1.14, 0.18, 0.20, 0.20, 0.0),
				_home(0.34),
			]
		FOLLOW_SUPPORT_ALLY:
			beats = [
				_beat(CameraCue.Zone.CASTER, 1.10, 0.12, 0.12, 0.12, 0.0,
					CameraCue.Ease.ARRIVE),
				_beat(CameraCue.Zone.SELF_ROW, 1.14, 0.14, 0.18, 0.18, 0.0),
				_home(0.40),
			]
		FOLLOW_SUPPORT_SELF:
			beats = [
				_beat(CameraCue.Zone.CASTER, 1.12, 0.16, 0.18, 0.20, 0.0,
					CameraCue.Ease.ARRIVE),
				_home(0.62),
			]
		_:
			beats = [
				_beat(CameraCue.Zone.CASTER, 1.12, 0.16, 0.16, 0.12, 0.0,
					CameraCue.Ease.ARRIVE),
				_beat(CameraCue.Zone.TARGET, 1.16, 0.20, 0.24, 0.20, 0.0),
				_home(0.28),
			]
	return beats


# The signature cut a double merge earns: the frame closes past the chrome and the picture comes
# in close enough to read a pose on.
static func _cut_beats(preset: StringName) -> Array[CameraCue]:
	var beats: Array[CameraCue]
	match preset:
		STRIKE_AOE:
			beats = [
				_beat(CameraCue.Zone.CASTER, 1.18, 0.26, 0.24, 0.10, 0.72,
					CameraCue.Ease.ARRIVE),
				_beat(CameraCue.Zone.FOE_ROW, 1.20, 0.28, 0.32, 0.14, 0.80),
				_home(0.20),
			]
		SUPPORT_ALLY:
			beats = [
				_beat(CameraCue.Zone.CASTER, 1.18, 0.26, 0.22, 0.14, 0.72,
					CameraCue.Ease.ARRIVE),
				_beat(CameraCue.Zone.SELF_ROW, 1.16, 0.26, 0.20, 0.14, 0.78),
				_home(0.30),
			]
		SUPPORT_SELF:
			beats = [
				_beat(CameraCue.Zone.CASTER, 1.20, 0.28, 0.18, 0.16, 0.74,
					CameraCue.Ease.ARRIVE),
				_home(0.66),
			]
		_:
			beats = [
				_beat(CameraCue.Zone.CASTER, 1.20, 0.28, 0.22, 0.12, 0.72,
					CameraCue.Ease.ARRIVE),
				_beat(CameraCue.Zone.TARGET, 1.26, 0.30, 0.30, 0.15, 0.84),
				_home(0.21),
			]
	return beats


# The top tier: a long dolly onto the caster, the widest frame the game draws, and a return
# unhurried enough to be watched rather than merely survived.
static func _ult_beats(preset: StringName) -> Array[CameraCue]:
	var beats: Array[CameraCue]
	match preset:
		ULT_STRIKE_AOE:
			beats = [
				_beat(CameraCue.Zone.CASTER, 1.30, 0.90, 0.24, 0.12, 0.90,
					CameraCue.Ease.ARRIVE),
				_beat(CameraCue.Zone.FOE_ROW, 1.26, 1.0, 0.26, 0.14, 1.0),
				_home(0.24),
			]
		ULT_SUPPORT:
			beats = [
				_beat(CameraCue.Zone.CASTER, 1.30, 0.88, 0.22, 0.12, 0.88,
					CameraCue.Ease.ARRIVE),
				_beat(CameraCue.Zone.SELF_ROW, 1.20, 0.96, 0.22, 0.12, 0.96),
				_home(0.32),
			]
		_:
			beats = [
				_beat(CameraCue.Zone.CASTER, 1.30, 0.90, 0.24, 0.12, 0.90,
					CameraCue.Ease.ARRIVE),
				_beat(CameraCue.Zone.TARGET, 1.36, 1.0, 0.28, 0.14, 1.0),
				_home(0.22),
			]
	return beats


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


# The last beat of every shot: the picture back where it was authored, the frame open. It gets
# the longest runway in the table, because the return is the move a player catches most.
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

