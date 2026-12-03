class_name PileViewerBinding
extends RefCounted
## Opens the Deck / Discard pile viewer from the two top-bar stat widgets.
##
## View-only, like every other panel here: it reads `GameState.deck` and `GameState.discard`
## and never writes to either, so opening the viewer cannot change the next draw.
##
## Behind a staged flag: `pile_viewer` in `Data/json/features.json`. Off for a run means a
## click on a stat does nothing and the pointing-hand cue never lights, so the bar reads
## exactly as it shipped and rollback is one JSON edit.
##
## Split out of Scenes/BattleScene/BattleScene.gd for the same reason the options bindings
## are: the scene is the seam every subsystem hangs from, and this half needs the scene only
## for its flags and its two stat widgets.

#region Constants
## Staged flag that bounds the viewer (Data/json/features.json).
const FLAG_NAME: String = "pile_viewer"
## Above the HUD (2) and the tester palette (20), below the options window (25), the result
## cutscene (30) and the telemetry consent gate (35): the viewer is combat chrome, so a
## window the player opened on purpose still covers it.
const LAYER: int = 24
const POPUP_NAME: String = "PileViewerPopup"
#endregion

#region Public Variables
## The viewer, exposed so tooling can click the stats with real input and read the list back.
var popup: PileViewerPopup
var layer: CanvasLayer
## The run whose piles the viewer reads. Set by BattleOverlayController.setup(), which is
## the moment the battle scene hands its GameManager down.
var game_manager: GameManager
#endregion

#region Private Variables
var _root: Node
var _deck_stat: Control
var _discard_stat: Control
#endregion


#region Lifecycle Methods
## Wires the viewer to the scene root and to the two widgets that open it.
## @param root         - the scene whose canvas the viewer is mounted on
## @param deck_stat    - the top-bar widget that opens the draw pile
## @param discard_stat - the top-bar widget that opens the discard pile
func setup(root: Node, deck_stat: Control, discard_stat: Control) -> void:
	_root = root
	_deck_stat = deck_stat
	_discard_stat = discard_stat

	layer = CanvasLayer.new()
	layer.name = "PileViewerLayer"
	layer.layer = LAYER
	root.add_child(layer)

	popup = PileViewerPopup.new()
	popup.name = POPUP_NAME
	layer.add_child(popup)

	_make_clickable(_deck_stat)
	_make_clickable(_discard_stat)
	_deck_stat.gui_input.connect(_on_stat_gui_input.bind(PileViewerPopup.TAB_DECK))
	_discard_stat.gui_input.connect(_on_stat_gui_input.bind(PileViewerPopup.TAB_DISCARD))
	_apply_interaction(false)
#endregion


#region Public Methods
## Opens the viewer on `tab`. Returns false when the flag is off or there is no run to read.
## @param tab - PileViewerPopup.TAB_DECK or PileViewerPopup.TAB_DISCARD
## @return bool - true when the viewer opened
func open(tab: String) -> bool:
	var state: GameState = _state()
	if state == null or not _active(state) or popup == null:
		return false
	popup.open_with(state.deck, state.discard)
	popup.show_tab(tab)
	return true


## Closes the viewer when it is open. Returns true when there was one to close, so the
## scene can spend an Escape on it instead of passing it on to the board.
func close_if_open() -> bool:
	if popup == null or not popup.is_open():
		return false
	popup.close_popup()
	return true


## True while the viewer is on screen.
func is_open() -> bool:
	return popup != null and popup.is_open()


## Pushes the current piles down and keeps the stat cursor honest. Called on every state
## change, so a card drawn behind an open viewer lands in the list.
## @param state - the run to read, left untouched
func refresh(state: GameState) -> void:
	if state == null:
		return
	_apply_interaction(_active(state))
	if popup != null and popup.is_open():
		popup.refresh(state.deck, state.discard)
#endregion


#region Private Methods
# The stat is an HBoxContainer of an icon and a value label. A TextureRect still takes the
# click on its own, so a press that lands on the icon would never reach the widget that
# carries the handler: the children ignore the pointer instead, and the stat is the target.
func _make_clickable(stat: Control) -> void:
	if stat == null or not is_instance_valid(stat):
		return
	stat.mouse_filter = Control.MOUSE_FILTER_STOP
	for node: Node in stat.find_children("*", "Control", true, false):
		var child: Control = node as Control
		if child != null:
			child.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _on_stat_gui_input(event: InputEvent, tab: String) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or click.button_index != MOUSE_BUTTON_LEFT or not click.pressed:
		return
	var state: GameState = _state()
	if state == null or not _active(state):
		return
	if popup != null and popup.is_open() and popup.current_tab_key() == tab:
		popup.close_popup()
	else:
		open(tab)
	if _root != null and is_instance_valid(_root) and _root.is_inside_tree():
		_root.get_viewport().set_input_as_handled()


func _active(state: GameState) -> bool:
	return FeatureFlags.is_active(state.flags, FLAG_NAME)


func _apply_interaction(active: bool) -> void:
	var shape: Control.CursorShape = Control.CURSOR_POINTING_HAND if active \
		else Control.CURSOR_ARROW
	_apply_cursor(_deck_stat, shape)
	_apply_cursor(_discard_stat, shape)


func _apply_cursor(control: Control, shape: Control.CursorShape) -> void:
	if control == null or not is_instance_valid(control):
		return
	control.mouse_default_cursor_shape = shape


func _state() -> GameState:
	if game_manager == null or not is_instance_valid(game_manager):
		return null
	return game_manager.state
#endregion
