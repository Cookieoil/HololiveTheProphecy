class_name ControllerOptionBinding
extends RefCounted
## Owns the controller half of the options window: the ControllerSettings record, the
## Steam Input status, the Controller page's requests, and the pad controller's
## lifetime.
##
## Split out of Scenes/BattleScene/BattleScene.gd deliberately. The scene is already
## the seam every subsystem hangs from, and this half is self-contained: it needs the
## scene only for the popup it refreshes, the flag that bounds it and the file
## overrides, so keeping it here stops the scene growing into a settings god object.
##
## The binding is the only writer of ControllerSettings, so a rebind, an enable flip,
## Cancel and Restore Defaults all land in one place - the popup never holds state of
## its own beyond what it was handed.

#region Public Variables
## The player's gamepad bindings and the on/off switch.
var settings: ControllerSettings
## What Steam is doing to the pad, as Core/Input/SteamInputDetector.gd reports it.
var steam_status: Dictionary = {}
## The pad's route into the turn loop.
var input: BattleControllerInput
#endregion

#region Private Variables
var _scene: BattleScene
var _snapshot: Dictionary = {}
var _steam_override: int = -1
#endregion

#region Lifecycle Methods
## Wires the binding to its scene, loads the record from `path_override` (or the real
## `user://` path) and connects the Controller page's three requests.
func setup(scene: BattleScene, path_override: String, steam_override: int) -> void:
	_scene = scene
	_steam_override = steam_override
	var path: String = path_override if not path_override.is_empty() else ControllerSettings.DEFAULT_PATH
	settings = ControllerSettings.new(path)
	SteamInputDetector.initialise_steam()
	steam_status = SteamInputDetector.detect_with_override(steam_override)
	input = BattleControllerInput.new()
	input.setup(scene, settings)
	var popup: SettingsPopup = scene.settings_popup
	if popup == null:
		return
	popup.controller_enabled_toggled.connect(_on_enabled_toggled)
	popup.controller_bound.connect(_on_bound)
	popup.steam_configurator_requested.connect(_on_steam_configurator)
#endregion

#region Public Methods
## True when a pad press should reach the board: the staged flag is on for this run
## and the player has not switched the controller off.
func active() -> bool:
	if _scene == null or not settings.controller_enabled:
		return false
	var state: GameState = _state()
	if state == null:
		return false
	return FeatureFlags.is_active(state.flags, BattleScene.CONTROLLER_FLAG)


## The options window just opened: remember the bindings so Cancel can put them back
## and push them into the page.
func open() -> void:
	_snapshot = settings.to_dict()
	refresh()


## Re-reads the Steam status and repaints the page. Called on open, after every edit
## and after Restore Defaults, so the two halves of the page never disagree.
func refresh() -> void:
	if _scene == null:
		return
	SteamInputDetector.initialise_steam()
	steam_status = SteamInputDetector.detect_with_override(_steam_override)
	if _scene.settings_popup != null:
		_scene.settings_popup.refresh_controller(settings, steam_status)


## Apply: keep every binding the player just made.
func save() -> void:
	settings.save_to_path()


## Cancel: put every binding back the way it was when the window opened.
func restore() -> void:
	if _snapshot.is_empty():
		return
	settings.apply_dict(_snapshot)
	_snapshot = {}
	refresh()


## Restore Defaults: the shipped bindings, the shipping deadzone and the switch on.
func restore_defaults() -> void:
	settings.restore_defaults()
	refresh()


## Routes one pad event into the board. Returns true when the pad consumed it.
func handle_event(event: InputEvent) -> bool:
	if not active():
		return false
	return input.handle_event(event)


## Drops the pad's cursor and any carried card, the same way a finished action drops
## the keyboard's.
func clear_selection() -> void:
	input.clear_selection()
#endregion

#region Private Methods
func _state() -> GameState:
	if _scene == null or _scene.game_manager == null:
		return null
	if not is_instance_valid(_scene.game_manager):
		return null
	return _scene.game_manager.state
#endregion

#region Signal Handlers
func _on_enabled_toggled(enabled: bool) -> void:
	settings.controller_enabled = enabled
	if not enabled:
		input.clear_selection()
	refresh()


func _on_bound(action_id: String, button: JoyButton) -> void:
	settings.bind_button(action_id, button)
	refresh()


func _on_steam_configurator() -> void:
	if SteamInputDetector.open_configurator():
		return
	if _scene != null:
		_scene.show_message(
			"Open the Steam overlay (Shift+Tab) to configure the controller in Steam."
		)
#endregion
