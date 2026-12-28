class_name PauseMenuBinding
extends RefCounted
## The pause menu behind the top bar's Settings icon and the Escape key.
##
## Split out of `Scenes/BattleScene/BattleScene.gd` for the same reason the run-save and
## inventory bindings are: the scene stays the seam every subsystem hangs from, and this half
## needs the scene only for its canvas and the turn machine it ends. What it owns is the
## *surface and the route* - which layer the menu is mounted on, when it opens and closes, and
## the hand-off to the options window - while `Scenes/HUD/PauseMenuOverlay.tscn` draws it and
## `Managers/GameManager.gd` is the only thing that can end a run.
##
## Save and Quit deliberately writes through `GameManager.checkpoint_now()`, which refuses
## unless the board is parked on the player's answer: a snapshot taken mid enemy turn would
## freeze a half-resolved round (ADR-0009). A quit during the enemy turn therefore keeps the
## checkpoint taken at the player's last decision, which is the run they were actually in.

#region Constants
## Staged flag this whole path is bounded by (Data/json/features.json). Off, the Settings icon
## and the settings key go straight to the options window exactly as they shipped.
const FLAG_NAME: String = "pause_menu"
## Above the HUD and the tester palette, below the options window it opens (25), the result
## cutscene (30) and the consent gate (35).
const LAYER: int = UiLayers.COMBAT_WINDOW
const LAYER_NAME: String = "PauseMenuLayer"
## The surface this binding mounts: the card layout and row chrome live in the scene and the
## shared `Scenes/HUD/HudPanelTheme.tres`, so `PauseMenuOverlay.gd` only keeps state.
const OVERLAY_SCENE: PackedScene = preload("res://Scenes/HUD/PauseMenuOverlay.tscn")
#endregion

#region Public Variables
## The menu itself, exposed so tooling can click the rows a player clicks.
var overlay: PauseMenuOverlay
var layer: CanvasLayer
## Test seam: what "quit" means. Empty quits the running game; a test installs its own so
## exercising Save and Quit never kills the test runner.
var quit_handler: Callable = Callable()
#endregion

#region Private Variables
var _scene: BattleScene
#endregion

#region Public Methods
## Mounts the menu on its own canvas above the board.
func setup(scene: BattleScene) -> void:
	_scene = scene
	if scene == null:
		return
	layer = CanvasLayer.new()
	layer.name = LAYER_NAME
	layer.layer = LAYER
	scene.add_child(layer)
	overlay = OVERLAY_SCENE.instantiate() as PauseMenuOverlay
	if overlay == null:
		return
	overlay.resume_requested.connect(_on_resume_requested)
	overlay.settings_requested.connect(_on_settings_requested)
	overlay.give_up_confirmed.connect(_on_give_up_confirmed)
	overlay.save_and_quit_requested.connect(_on_save_and_quit_requested)
	layer.add_child(overlay)


## True while the menu is on screen.
func is_open() -> bool:
	return overlay != null and overlay.is_open()


## True while the staged flag is on for this run. The menu is a player-action surface, so it
## also stays shut when no battle is running: an overlay over the result cutscene or the
## resume offer would be a pause with nothing to pause.
func is_enabled() -> bool:
	if _scene == null or not is_instance_valid(_scene):
		return false
	var manager: GameManager = _scene.game_manager
	if manager == null or not manager.game_running or manager.state == null:
		return false
	return FeatureFlags.is_active(manager.state.flags, FLAG_NAME)


## Opens the menu. Returns false when the flag is off or no battle is running, so a caller can
## fall back to the route that shipped.
func open() -> bool:
	if not is_enabled() or overlay == null:
		return false
	overlay.open()
	return true


## Hides the menu.
func close() -> void:
	if overlay != null:
		overlay.close()


## Opens the menu when it is closed and closes it when it is open.
func toggle() -> void:
	if is_open():
		close()
		return
	open()


## One Escape press: the Give Up card steps back to the stack and the stack closes the menu.
func back() -> void:
	if overlay != null:
		overlay.back()


## Closes the game. `quit_handler` is the test seam; empty means the real thing.
func quit_game() -> void:
	if quit_handler.is_valid():
		quit_handler.call()
		return
	if _scene == null or not is_instance_valid(_scene):
		return
	var tree: SceneTree = _scene.get_tree()
	if tree != null:
		tree.quit()
#endregion

#region Signal Handlers
func _on_resume_requested() -> void:
	close()


func _on_settings_requested() -> void:
	if overlay != null:
		overlay.close()
	if _scene != null:
		_scene.open_settings()


func _on_give_up_confirmed() -> void:
	close()
	if _scene != null:
		_scene.request_give_up()


func _on_save_and_quit_requested() -> void:
	close()
	if _scene != null:
		_scene.save_and_quit()
#endregion
