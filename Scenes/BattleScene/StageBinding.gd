class_name StageBinding
extends RefCounted
## Owns the multi-plane battle backdrop for one battle: creates the stage, switches it on for
## the run's flag, and hands the camera the two moments worth a cut and the moment a hit
## lands.
##
## Split out of Scenes/BattleScene/BattleScene.gd for the same reason the options bindings
## are: the scene is the seam every subsystem hangs from, and this half needs it only for its
## flag set and its unit row. The stage itself is Scenes/BattleScene/BattleStage.gd; this
## binding is the four lines of policy that decide when it moves.
##
## Scene-side additions are deliberately one call each, so a scene that is already at its
## length ceiling does not grow a second overlay's worth of wiring.

#region Constants
## How much damage counts as a full-strength hit. Anything at or above this shakes the
## picture as hard as it goes; a graze still reads, because nothing lands at zero.
const IMPACT_FULL_DAMAGE: float = 12.0
const IMPACT_MIN: float = 0.2
## The canvas layer holding the unit rows, resolved from the scene root by `setup`.
const OVERLAY_PATH: String = "EntityOverlay"
const STAGE_NAME: String = "BattleStage"
## Seconds the camera is given to come home before the board is handed back to the player.
## Long enough that the return is watched rather than merely survived, and still shorter
## than a player's own beat, so nobody waits for it.
const RELEASE_SECONDS: float = 0.3
#endregion

#region Public Variables
## The stage this binding mounted. Null when the scene has no unit row to draw around, which
## a test can hit by mounting the binding on a bare node.
var stage: BattleStage
#endregion

#region Lifecycle Methods
## Creates the stage under `root` and wires it to the events it answers.
## Called from BattleScene._ready() with the scene root, after every other overlay, so the
## stage is the root's last child and its foreground planes draw over the units.
## @param root - the battle scene
func setup(root: Node) -> void:
	var overlay: CanvasLayer = root.get_node_or_null(OVERLAY_PATH) as CanvasLayer
	if overlay == null:
		return
	stage = BattleStage.new()
	stage.name = STAGE_NAME
	root.add_child(stage)
	stage.setup(root, overlay)
	EventBus.damage_dealt.connect(_on_damage_dealt)
	stage.tree_exiting.connect(_on_stage_exiting)
#endregion

#region Public Methods
## Whether the stage is drawing this run's planes.
func is_active() -> bool:
	return stage != null and stage.is_active()


## Switches the stage on or off for the run whose state this is. Presentation only, so it is
## decided from the same flag set the board uses and costs nothing when it is off.
## @param state - the run to read, left untouched
func apply_flag(state: GameState) -> void:
	if stage != null and state != null:
		stage.set_active(FeatureFlags.is_active(state.flags, BattleStage.FLAG_NAME))


## Leans the camera toward the unit that is about to act.
## @param unit_ui - the unit on screen to bring toward the middle
func focus_unit(unit_ui: Control) -> void:
	if stage == null:
		return
	stage.focus_unit(unit_ui)
	_lean_for(unit_ui)


## The deeper cut an Ultimate earns.
## @param unit_ui - the caster on screen
func focus_ultimate(unit_ui: Control) -> void:
	if stage == null:
		return
	stage.focus_ultimate(unit_ui)
	_lean_for(unit_ui)


## Plays the camera move a skill earns: the shot the choreography names for it, framed on the
## caster and on what the skill landed on, and sized to the animation the caster will play.
## @param caster - the unit acting
## @param units - what the skill landed on, in the order it resolved them
## @param skill - the skill being cast, null when the caller has only a unit
## @param is_merged - which of the skill's effects are in play
## @param skill_index - 1 for the odd skill, 2 for the even one
## @param rank - 0 plain, 1 merged, 2 double merged
func play_skill_cue(
	caster: Control, units: Array[Unit], skill: SkillData, is_merged: bool,
	skill_index: int, rank: int
) -> void:
	if stage == null:
		return
	var portrait: SpinePortrait = _portrait(caster)
	var seconds: float = 0.0 if portrait == null \
		else portrait.skill_animation_duration(skill_index, rank)
	stage.play_skill_cue(
		caster, _controls(units),
		CameraChoreography.resolve_preset(skill, false, is_merged), seconds
	)
	_lean_for(caster)


## The deeper, dimmed shot an Ultimate earns, sized to the animation it plays.
## @param caster - the caster on screen
## @param units - what the Ultimate landed on
## @param skill - the Ultimate being cast
func play_skill_ultimate(caster: Control, units: Array[Unit], skill: SkillData) -> void:
	if stage == null:
		return
	var portrait: SpinePortrait = _portrait(caster)
	var seconds: float = 0.0 if portrait == null else portrait.ultimate_animation_duration()
	stage.play_skill_cue(
		caster, _controls(units),
		CameraChoreography.resolve_preset(skill, true, false), seconds
	)
	_lean_for(caster)


## Eases the picture home instead of teleporting it. The board is handed to the player only
## after this, so the first frame they may aim at is also the frame nothing is sliding.
## @param duration - seconds the ease home may take
func release_to_neutral(duration: float = RELEASE_SECONDS) -> void:
	if stage != null:
		stage.release_to_neutral(duration)


## Eases the picture home and returns when it is drawn exactly where it was authored, which is
## the frame a player may aim at it. Returns at once when nothing was moving.
## @param duration - seconds the ease home may take
func release_and_wait(duration: float = RELEASE_SECONDS) -> void:
	if stage == null:
		return
	release_to_neutral(duration)
	# Not only the shot: a hit landed a moment ago is still shaking the picture, and the board
	# may not be handed over until that is gone too.
	if not stage.is_moving():
		return
	await stage.shot_finished


## Whether the picture is still moving.
func is_cutting() -> bool:
	return stage != null and stage.is_cutting()


## Lands the camera on this frame. A teleport: for a reset or a cutscene, never for a board
## that is about to be aimable - that asks `release_to_neutral()`.
func settle_now() -> void:
	if stage != null:
		stage.settle_now()
#endregion

#region Private Methods
# The card on screen behind each unit, skipping any the board no longer draws: what the camera
# frames has to be a rect, not a model.
func _controls(units: Array[Unit]) -> Array[Control]:
	var controls: Array[Control] = []
	if stage == null:
		return controls
	for unit: Unit in units:
		var control: Control = stage.unit_control(unit)
		if control != null:
			controls.append(control)
	return controls


# The Spine portrait behind a unit card, which is the only thing that knows how long an action
# lasts - so the shot can be stretched over the animation instead of over a guess.
func _portrait(control: Control) -> SpinePortrait:
	var ui: UnitUI = control as UnitUI
	if ui == null:
		return null
	return ui.sprite as SpinePortrait


# The lean follows whose unit is acting. An enemy phase holds the planes toward the enemy
# row; the player's own action releases them, and `settle_now()` does the same whenever the
# board becomes aimable. Read from the UnitUI the scene already hands over, so the scene
# needs no line of its own for this.
func _lean_for(unit_ui: Control) -> void:
	var ui: UnitUI = unit_ui as UnitUI
	if stage != null and ui != null and ui.unit != null:
		stage.lean_toward_enemies(not ui.unit.is_ally)
#endregion

#region Signal Handlers
# A landed hit punches the picture, scaled by the damage so a graze breathes and a big hit
# snaps, and thrown along the line the blow travelled: a bounce is what a punch is.
func _on_damage_dealt(source: Unit, target: Unit, amount: int, _hp_lost: int) -> void:
	if stage != null:
		stage.impact_for(
			source, target, clampf(float(amount) / IMPACT_FULL_DAMAGE, IMPACT_MIN, 1.0)
		)


# The bus is an autoload and the stage is not, so a scene that goes away has to let go of
# it: a connection that outlives the picture keeps this binding alive and reaches a freed
# node on the next hit.
func _on_stage_exiting() -> void:
	if EventBus.damage_dealt.is_connected(_on_damage_dealt):
		EventBus.damage_dealt.disconnect(_on_damage_dealt)
#endregion