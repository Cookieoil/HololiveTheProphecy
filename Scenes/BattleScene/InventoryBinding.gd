class_name InventoryBinding
extends RefCounted
## Opens the shared bag from a top-bar button.
##
## The button is built here rather than added to `Scenes/BattleScene/BattleScene.tscn`, so the
## scene stays the seam every subsystem hangs from and the bar is unchanged on a run whose staged
## flag is off: the rollback is one JSON edit, not a scene edit.
##
## Split out of the scene for the same reason the pile viewer and the options bindings are: this
## half needs the scene only for its flags, its top bar and its canvas.

#region Constants
## Staged flag that bounds the window (Data/json/features.json).
const FLAG_NAME: String = "grid_inventory"
## Above the HUD (2) and the tester palette (20), the same band the pile viewer sits in, so a
## window the player opened on purpose still covers it.
const LAYER: int = 24
const POPUP_NAME: String = "InventoryPopup"
## Where the button goes: the bar's right group, before Convert, End Turn and Settings.
const BUTTON_PARENT_PATH: String = "HUD/TopBar/Margin/HBox/RightGroup"
const BUTTON_NAME: String = "InventoryButton"
const BUTTON_SIZE: Vector2 = Vector2(28.0, 28.0)
## A slight white tint while the pointer is on the button - the same neutral lift the bar's icon
## buttons wear.
const HOVER_TINT: Color = Color(1.25, 1.25, 1.25, 1.0)
const BUTTON_TOOLTIP: String = "Bag\nThe squad's shared inventory. Placed items buff every ally."
#endregion

#region Public Variables
## The window, exposed so tooling can click the button with real input and read the bag back.
var popup: InventoryPopup
var layer: CanvasLayer
var button: Button
## The run whose bag the window shows. Set by BattleOverlayController.setup().
var game_manager: GameManager
#endregion

#region Private Variables
var _root: Node
#endregion

#region Lifecycle Methods
## Wires the window to the scene root and adds the top-bar button that opens it.
## @param root the scene whose canvas the window is mounted on
func setup(root: Node) -> void:
	_root = root
	layer = CanvasLayer.new()
	layer.name = "InventoryLayer"
	layer.layer = LAYER
	root.add_child(layer)

	popup = InventoryPopup.new()
	popup.name = POPUP_NAME
	layer.add_child(popup)
	popup.inventory_changed.connect(_on_inventory_changed)
	popup.closed.connect(_on_popup_closed)

	button = _build_button()
#endregion

#region Public Methods
## Opens the window for the current run. False when the flag is off, the run is gone or the
## window is already open.
func open() -> bool:
	var state: GameState = _state()
	if state == null or not _active(state) or popup == null:
		return false
	if popup.is_open():
		return false
	popup.open_with(state)
	return true


## Closes the window when it is open. True when there was one to close, so the scene can spend an
## Escape on it instead of passing it on to the board.
func close_if_open() -> bool:
	if popup == null or not popup.is_open():
		return false
	popup.close_popup()
	return true


## True while the window is on screen.
func is_open() -> bool:
	return popup != null and popup.is_open()


## Re-reads the run: pushes the current bag into an open window and turns the button on or off for
## this run's flag. Called on every state change, so a bag granted mid-battle shows up.
func refresh(state: GameState) -> void:
	var active: bool = state != null and _active(state)
	_apply_interaction(active)
	if popup != null and popup.is_open() and state != null:
		popup.refresh()
#endregion

#region Private Methods
# The button is added to the bar's right group at position 0, so it reads before Convert: the bag
# is something the player opens, and the turn buttons are what they press.
func _build_button() -> Button:
	var bar: Node = null
	if _root != null and is_instance_valid(_root):
		bar = _root.get_node_or_null(BUTTON_PARENT_PATH)
	if not (bar is HBoxContainer):
		return null
	var added: Button = Button.new()
	added.name = BUTTON_NAME
	added.custom_minimum_size = BUTTON_SIZE
	added.tooltip_text = BUTTON_TOOLTIP
	added.focus_mode = Control.FOCUS_NONE
	added.text = "BAG"
	added.add_theme_font_size_override("font_size", 10)
	added.mouse_filter = Control.MOUSE_FILTER_STOP
	added.pressed.connect(_on_button_pressed)
	added.mouse_entered.connect(_on_button_hovered.bind(true))
	added.mouse_exited.connect(_on_button_hovered.bind(false))
	var group: HBoxContainer = bar
	group.add_child(added)
	group.move_child(added, 0)
	return added


func _active(state: GameState) -> bool:
	return FeatureFlags.is_active(state.flags, FLAG_NAME)


# Turning the flag off takes the button away with it: a run whose bag is not active must not keep
# a control from the run before it, and a window left open has to close.
func _apply_interaction(active: bool) -> void:
	if button == null or not is_instance_valid(button):
		return
	button.visible = active
	button.disabled = not active
	if active:
		return
	button.modulate = Color.WHITE
	if popup != null and popup.is_open():
		popup.close_popup()


func _state() -> GameState:
	if game_manager == null or not is_instance_valid(game_manager):
		return null
	return game_manager.state
#endregion

#region Signal Handlers
func _on_button_pressed() -> void:
	if open():
		return
	close_if_open()


func _on_button_hovered(hovered: bool) -> void:
	if button == null or not is_instance_valid(button) or not button.visible:
		return
	button.modulate = HOVER_TINT if hovered else Color.WHITE


func _on_inventory_changed() -> void:
	if _root != null and is_instance_valid(_root) and _root.is_inside_tree():
		_root.get_viewport().set_input_as_handled()


func _on_popup_closed() -> void:
	if button == null or not is_instance_valid(button):
		return
	button.modulate = Color.WHITE
#endregion
