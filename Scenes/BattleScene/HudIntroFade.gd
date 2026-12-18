class_name HudIntroFade
extends RefCounted
## The battle chrome arriving with the run instead of blinking into place on the launch frame.
##
## `prepare()` hides the top bar, the card hand, the tester button and the two Moxie rails on
## the frame the scene is built; `play()` starts them fading back in on the first
## `show_game_state()`, by which point the consent gate and the resume offer are answered and
## the rows, the rails and the dealt hand are really there; `wait_finished()` is what
## `get_player_action()` awaits, so the first frame a player may aim at is fully opaque.
##
## The End Turn plate is deliberately absent: `EndTurnButton.appear()` already fades it in on
## the same beat, and two writers on one alpha flicker. The alpha written here is the channel
## `CinematicChrome` owns, which is safe because a cut cannot start before the board is handed
## over - and by then the fade has finished at exactly the opaque frame the chrome assumes.
##
## Bounded by `Data/json/features.json` `battle_hud_intro`: off, the first state snaps the
## chrome back to the shipped frame, so rollback is one JSON edit.

#region Signals
## Emitted once the chrome stands at full alpha, whether it faded in or snapped there.
signal finished
#endregion

#region Constants
## Staged flag that bounds the fade (Data/json/features.json).
const FLAG_NAME: String = "battle_hud_intro"
## The chrome that arrives with the run, resolved against the scene root.
const CHROME_PATHS: PackedStringArray = [
	"HUD/TopBar",
	"HUD/HandBar",
	"DebugLayer/DebugButton",
	"BattleOverlay/MoxieRailsLayer/EnemyMoxieRail",
	"BattleOverlay/MoxieRailsLayer/AllyMoxieRail",
]
## How long the chrome takes to arrive: long enough to read as a fade beside the unit intros
## and the opening deal, short enough to be over before the player reaches for a card.
const FADE_SECONDS: float = 0.45
#endregion

#region Private Variables
var _root: Node
var _controls: Array[CanvasItem] = []
var _tween: Tween
var _alpha: float = 1.0
var _started: bool = false
var _done: bool = false
#endregion

#region Public Methods
## Resolves the chrome under `root` and hides it for the launch frame. Called once from
## BattleScene._ready(), after the rails exist and the stage bound its own chrome list.
## @param root - the battle scene the chrome paths resolve against
func prepare(root: Node) -> void:
	_root = root
	_controls.clear()
	if root == null:
		return
	for path: String in CHROME_PATHS:
		var control: CanvasItem = root.get_node_or_null(path) as CanvasItem
		if control != null:
			_controls.append(control)
	_write(0.0)


## Fades the chrome in once, on the run's first state. A run whose flag is off, or a player
## who asked for reduced motion, gets the shipped frame at once instead of a fade.
## @param flags - the run's evaluated flag set (`GameState.flags`)
func play(flags: Dictionary) -> void:
	if _started:
		return
	_started = true
	if not FeatureFlags.is_active(flags, FLAG_NAME) or AccessibilityProfile.reduced_motion:
		_finish()
		return
	if _root == null or not is_instance_valid(_root):
		_finish()
		return
	_tween = _root.create_tween()
	_tween.tween_method(_write, 0.0, 1.0, AccessibilityProfile.motion_duration(FADE_SECONDS)) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(_finish)


## Waits until the chrome stands at full alpha, so a caller hands the board over on the frame
## the HUD has stopped moving. Returns at once when the fade has already finished.
func wait_finished() -> void:
	if _done or not _started:
		return
	await finished


## The alpha the chrome was last given: 0.0 before the fade, 1.0 after it.
func alpha() -> float:
	return _alpha
#endregion

#region Private Methods
func _write(value: float) -> void:
	_alpha = value
	for control: CanvasItem in _controls:
		if is_instance_valid(control):
			control.modulate.a = value


func _finish() -> void:
	_write(1.0)
	_done = true
	finished.emit()
#endregion
