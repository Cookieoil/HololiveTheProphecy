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
## The node inside a stat widget that carries the icon.
const ICON_NAME: String = "Icon"
## The light a stat wears while the pointer is on it or its pile is open: a warm lift past
## white, so the tell reads on the bar without repainting its chrome.
const HIGHLIGHT_TINT: Color = Color(1.45, 1.34, 1.05, 1.0)
## How much the icon grows under the pointer. Small on purpose: a stat is chrome, and a jump
## big enough to nudge the bar would be a worse tell than the one it adds.
const HIGHLIGHT_ICON_SCALE: float = 1.14
## Cross-fade into and out of the highlight.
const HIGHLIGHT_FADE_TIME: float = 0.09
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
var _deck_icon: TextureRect
var _discard_icon: TextureRect
# True when this run's flag lets the stats be clicked at all.
var _interactive: bool = false
var _deck_hovered: bool = false
var _discard_hovered: bool = false
# The pile the viewer is showing, or empty when it is closed. A stat whose pile is open keeps
# its highlight after the pointer leaves it for the panel.
var _open_tab: String = ""
var _deck_tween: Tween
var _discard_tween: Tween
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
	popup.closed.connect(_on_popup_closed)

	_make_clickable(_deck_stat)
	_make_clickable(_discard_stat)
	_deck_icon = _icon_of(_deck_stat)
	_discard_icon = _icon_of(_discard_stat)
	_deck_stat.gui_input.connect(_on_stat_gui_input.bind(PileViewerPopup.TAB_DECK))
	_discard_stat.gui_input.connect(_on_stat_gui_input.bind(PileViewerPopup.TAB_DISCARD))
	_deck_stat.mouse_entered.connect(_on_stat_mouse_entered.bind(PileViewerPopup.TAB_DECK))
	_deck_stat.mouse_exited.connect(_on_stat_mouse_exited.bind(PileViewerPopup.TAB_DECK))
	_discard_stat.mouse_entered.connect(
		_on_stat_mouse_entered.bind(PileViewerPopup.TAB_DISCARD)
	)
	_discard_stat.mouse_exited.connect(
		_on_stat_mouse_exited.bind(PileViewerPopup.TAB_DISCARD)
	)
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
		# The stat showing its pile closes it again.
		_open_tab = ""
		popup.close_popup()
	else:
		_open_tab = tab if open(tab) else ""
	_refresh_highlights()
	if _root != null and is_instance_valid(_root) and _root.is_inside_tree():
		_root.get_viewport().set_input_as_handled()


func _active(state: GameState) -> bool:
	return FeatureFlags.is_active(state.flags, FLAG_NAME)


# Turns the click, the cursor and the highlight on or off together, so a run whose flag is
# off cannot inherit a lit stat from the run before it - and closes a viewer a player still
# has open when the flag goes off underneath them.
func _apply_interaction(active: bool) -> void:
	if not active:
		_deck_hovered = false
		_discard_hovered = false
		_open_tab = ""
		if popup != null and popup.is_open():
			popup.close_popup()
	_interactive = active
	var shape: Control.CursorShape = Control.CURSOR_POINTING_HAND if active \
		else Control.CURSOR_ARROW
	_apply_cursor(_deck_stat, shape)
	_apply_cursor(_discard_stat, shape)
	_refresh_highlights(true)


func _apply_cursor(control: Control, shape: Control.CursorShape) -> void:
	if control == null or not is_instance_valid(control):
		return
	control.mouse_default_cursor_shape = shape


func _icon_of(stat: Control) -> TextureRect:
	if stat == null or not is_instance_valid(stat):
		return null
	var icon: TextureRect = stat.get_node_or_null(ICON_NAME) as TextureRect
	if icon == null:
		return null
	# Grown from its own centre, or the highlight would drift the icon out of its row.
	_centre_pivot(icon)
	if not icon.resized.is_connected(_centre_pivot.bind(icon)):
		icon.resized.connect(_centre_pivot.bind(icon))
	return icon


func _centre_pivot(icon: TextureRect) -> void:
	if icon == null or not is_instance_valid(icon):
		return
	icon.pivot_offset = icon.size * 0.5


# A stat is lit while the pointer is on it, or while the pile it opens is the one on screen.
func _refresh_highlights(instant: bool = false) -> void:
	var deck_lit: bool = _interactive and (_deck_hovered or _open_tab == PileViewerPopup.TAB_DECK)
	var discard_lit: bool = _interactive \
		and (_discard_hovered or _open_tab == PileViewerPopup.TAB_DISCARD)
	_fade_stat(_deck_stat, _deck_icon, deck_lit, instant)
	_fade_stat(_discard_stat, _discard_icon, discard_lit, instant)


func _fade_stat(stat: Control, icon: TextureRect, lit: bool, instant: bool) -> void:
	if stat == null or not is_instance_valid(stat):
		return

	var animation: Tween = _deck_tween if stat == _deck_stat else _discard_tween
	if animation != null and animation.is_valid():
		animation.kill()
	if instant:
		animation = null
		stat.modulate = HIGHLIGHT_TINT if lit else Color.WHITE
		if icon != null and is_instance_valid(icon):
			icon.scale = Vector2.ONE * (HIGHLIGHT_ICON_SCALE if lit else 1.0)
	else:
		var duration: float = AccessibilityProfile.motion_duration(HIGHLIGHT_FADE_TIME)
		animation = stat.create_tween()
		animation.set_parallel(true)
		animation.tween_property(
			stat, "modulate", HIGHLIGHT_TINT if lit else Color.WHITE, duration
		)
		if icon != null and is_instance_valid(icon):
			animation.tween_property(
				icon, "scale", Vector2.ONE * (HIGHLIGHT_ICON_SCALE if lit else 1.0), duration
			)

	if stat == _deck_stat:
		_deck_tween = animation
	else:
		_discard_tween = animation


func _state() -> GameState:
	if game_manager == null or not is_instance_valid(game_manager):
		return null
	return game_manager.state
#endregion


#region Signal Handlers
func _on_stat_mouse_entered(tab: String) -> void:
	if not _interactive:
		return
	if tab == PileViewerPopup.TAB_DECK:
		_deck_hovered = true
	else:
		_discard_hovered = true
	_refresh_highlights()


func _on_stat_mouse_exited(tab: String) -> void:
	if not _interactive:
		return
	if tab == PileViewerPopup.TAB_DECK:
		_deck_hovered = false
	else:
		_discard_hovered = false
	_refresh_highlights()


func _on_popup_closed() -> void:
	_open_tab = ""
	_refresh_highlights()
#endregion
