class_name UnitInspectorBinding
extends RefCounted
## Owns the unit inspector: its layer, the panel, the sibling glue cards and the flag.
##
## Split out of `Scenes/HUD/BattleOverlayController.gd` for the reason the pile and inventory
## bindings are: the controller routes a board click and keeps its own callout, while this half
## owns one panel and the glossary cards docked beside it.
##
## The stack is a sibling of the panel on the same `CanvasLayer`, never its child, so the rect
## the panel reports is already in the space `show_keywords()` positions in.
##
## Behind `unit_inspector` in `Data/json/features.json`. Off for a run means a click finds the
## shipped ally-kit callout and an enemy click stays inert, so rollback is one JSON edit.

#region Constants
## Staged flag that bounds the panel (Data/json/features.json).
const FLAG_NAME: String = "unit_inspector"
## Above the HUD (2) and the tester palette (20), below the options window (25), the result
## cutscene (30) and the consent gate (35): the inspector is combat chrome.
const LAYER: int = UiLayers.COMBAT_WINDOW
const POPUP_NAME: String = "UnitInspectorPopup"
const STACK_NAME: String = "UnitInspectorKeywordStack"
## The surface this binding mounts: the frame's fixed node tree and its chrome live in the scene
## and the shared `Scenes/HUD/HudPanelTheme.tres`, so `UnitInspectorPanel.gd` keeps state only.
const INSPECTOR_SCENE: PackedScene = preload("res://Scenes/HUD/UnitInspectorPanel.tscn")
#endregion

#region Public Variables
## The panel, exposed so tooling can click its real chips and read the open skill back.
var popup: UnitInspectorPanel
## Sibling of the panel on the same layer, so its rects need no coordinate conversion.
var keyword_stack: KeywordTooltipStack
var layer: CanvasLayer
## The run whose board and intents the panel reads. Set by the controller's `setup()`.
var game_manager: GameManager
## Resolves a unit widget's portrait; the controller hands its own extractor down, so this
## half never walks a scene tree it does not own.
var portrait_source: Callable
#endregion

#region Private Variables
var _root: Node
var _tooltip_catalog: TooltipIconCatalog
var _chain: Array[Dictionary] = []
var _inspected: UnitUI
# PIN: the cards a click opened, which a moved pointer must not take away again.
var _chain_pinned: bool = false
#endregion


#region Public Methods
## Builds the layer, the panel and the card stack once, under the scene root.
func setup(
	root: Node,
	card_catalog: CardIconCatalog,
	tooltip_catalog: TooltipIconCatalog,
	status_catalog: StatusIconCatalog = null
) -> void:
	_tooltip_catalog = tooltip_catalog
	if root == null or not is_instance_valid(root):
		return
	_root = root

	layer = CanvasLayer.new()
	layer.name = "UnitInspectorLayer"
	layer.layer = LAYER
	root.add_child(layer)

	popup = INSPECTOR_SCENE.instantiate() as UnitInspectorPanel
	popup.name = POPUP_NAME
	layer.add_child(popup)
	popup.set_catalogs(
		card_catalog,
		status_catalog if status_catalog != null else StatusIconCatalog.new(),
		tooltip_catalog
	)
	popup.closed.connect(_on_popup_closed)
	popup.keyword_clicked.connect(_on_keyword_clicked)
	popup.keyword_hover_started.connect(_on_keyword_hover_started)
	popup.keyword_hover_ended.connect(_on_keyword_hover_ended)
	popup.selection_changed.connect(_on_popup_selection_changed)

	keyword_stack = KeywordTooltipStack.new()
	keyword_stack.name = STACK_NAME
	keyword_stack.icon_catalog = tooltip_catalog
	layer.add_child(keyword_stack)
	keyword_stack.keyword_clicked.connect(_on_stack_keyword_clicked)


## Routes one board click: true when the frame took it, either by switching to the unit under
## the pointer or by closing on a click that landed outside it. A click on the frame's own
## widgets is left to them, and the board behind the frame stays live, so a badge or a unit
## still answers the player while the frame is open.
func handle_click(click: InputEventMouseButton, units: Dictionary[Unit, UnitUI]) -> bool:
	if popup == null or not is_active(_state()) or _dragging() or _prompt_pending():
		return false
	if not popup.is_open():
		return open_at(click.position, units)
	if _on_frame(click.position):
		return false
	if open_at(click.position, units):
		_consume()
		return true
	popup.close_panel()
	_consume()
	return true


## True while the inspector is the surface a board click should reach.
func is_active(state: GameState) -> bool:
	return state != null and FeatureFlags.is_active(state.flags, FLAG_NAME)


## Opens the panel on `unit`, beside the board rect its widget occupies and never over it. False
## when the flag is off, there is no run, or no unit.
func open_for(
	unit: Unit,
	allies: Array[Unit],
	enemies: Array[Unit],
	portraits: Dictionary[Unit, Texture2D],
	anchor: Rect2 = Rect2()
) -> bool:
	var state: GameState = _state()
	if unit == null or popup == null or not is_active(state):
		return false
	_clear_chain()
	popup.open_for(unit, allies, enemies, portraits, state, _intents(), anchor)
	return true


## Pushes the latest rows and readouts down, keeping the side and the open skill.
func refresh(
	allies: Array[Unit],
	enemies: Array[Unit],
	portraits: Dictionary[Unit, Texture2D],
	anchor: Rect2 = Rect2()
) -> void:
	if popup == null or not popup.is_open():
		return
	var state: GameState = _state()
	popup.refresh(allies, enemies, portraits, state, _intents(), anchor)


## Closes the panel and its cards. True when there was one to close, so the scene can spend
## an Escape on it instead of passing it on to the board.
func close_if_open() -> bool:
	if popup == null or not popup.is_open():
		return false
	_clear_chain()
	popup.close_panel()
	return true


## A board click at `point`: which live unit on either row it landed on, and only when the
## engine's own hit test says that unit is what the pointer is on - the same evidence rule
## the ally-kit callout uses. A drag, a target prompt or a click on a panel in front is not
## a request to inspect anything.
func open_at(point: Vector2, units: Dictionary[Unit, UnitUI]) -> bool:
	if popup == null or not is_active(_state()) or _dragging() or _prompt_pending():
		return false
	var uui: UnitUI = AllyKitHitTest.unit_under(units, point)
	if uui == null:
		return false
	if not AllyKitHitTest.is_aimed_at(uui, _hovered()):
		return false
	var allies: Array[Unit] = []
	var enemies: Array[Unit] = []
	for unit: Unit in units.keys():
		if unit == null:
			continue
		if unit.is_ally:
			allies.append(unit)
		else:
			enemies.append(unit)
	call_deferred(
		&"_open_deferred", uui, allies, enemies, _portraits_of(units)
	)
	return true


## Pushes the latest rows down while the panel is open, so its readouts follow a hit.
func sync_rows(
	allies: Array[Unit], enemies: Array[Unit], units: Dictionary[Unit, UnitUI]
) -> void:
	if popup == null or not popup.is_open():
		return
	refresh(allies, enemies, _portraits_of(units), _inspected_rect())
	_sync_inspected(units)


func _sync_inspected(units: Dictionary[Unit, UnitUI]) -> void:
	if popup == null or _inspected != null and is_instance_valid(_inspected):
		return
	var selected: Unit = popup.selected_unit()
	if selected != null and units.has(selected):
		_mark_inspected(units[selected])


## True while the panel is on screen.
func is_open() -> bool:
	return popup != null and popup.is_open()


## Repaints the panel from the accessibility profile.
func refresh_accessibility() -> void:
	if popup != null:
		popup.refresh_accessibility()


## Test seam: read back what a real click on a linked term opened.
func keyword_stack_for() -> KeywordTooltipStack:
	return keyword_stack


## Test seam: the unit whose widget the board is marking as inspected, or null.
func inspected_unit() -> Unit:
	var widget: UnitUI = inspected_widget()
	return null if widget == null else widget.unit


## Test seam: the widget wearing the inspected ring, or null.
func inspected_widget() -> UnitUI:
	if _inspected == null or not is_instance_valid(_inspected):
		return null
	return _inspected
#endregion


#region Private Methods
func _state() -> GameState:
	if game_manager == null or not is_instance_valid(game_manager):
		return null
	return game_manager.state


func _open_deferred(
	uui: UnitUI, allies: Array[Unit], enemies: Array[Unit], portraits: Dictionary[Unit, Texture2D]
) -> void:
	if uui == null or not is_instance_valid(uui):
		return
	if not open_for(uui.unit, allies, enemies, portraits, AllyKitHitTest.body_rect(uui)):
		return
	_mark_inspected(uui)


# INSPECTED: the widget the frame is reading, so a refresh keeps the frame beside it.
func _inspected_rect() -> Rect2:
	if _inspected == null or not is_instance_valid(_inspected):
		return Rect2()
	return AllyKitHitTest.body_rect(_inspected)


func _mark_inspected(uui: UnitUI) -> void:
	if _inspected != null and is_instance_valid(_inspected):
		_inspected.set_inspected_highlight(false)
	_inspected = uui
	if _inspected != null and is_instance_valid(_inspected):
		_inspected.set_inspected_highlight(true)


func _consume() -> void:
	var viewport: Viewport = _viewport()
	if viewport != null:
		viewport.set_input_as_handled()


func _portraits_of(units: Dictionary[Unit, UnitUI]) -> Dictionary[Unit, Texture2D]:
	var out: Dictionary[Unit, Texture2D] = {}
	if not portrait_source.is_valid():
		return out
	for unit: Unit in units.keys():
		var uui: UnitUI = units[unit]
		if uui == null or not is_instance_valid(uui):
			continue
		var raw: Variant = portrait_source.call(uui, unit)
		if raw is Texture2D:
			var texture: Texture2D = raw
			out[unit] = texture
	return out


func _viewport() -> Viewport:
	if _root == null or not is_instance_valid(_root):
		return null
	return _root.get_viewport()


func _dragging() -> bool:
	var viewport: Viewport = _viewport()
	return viewport != null and viewport.gui_is_dragging()


func _hovered() -> Control:
	var viewport: Viewport = _viewport()
	return null if viewport == null else viewport.gui_get_hovered_control()


func _on_frame(point: Vector2) -> bool:
	if popup == null:
		return false
	if popup.frame_rect().has_point(point):
		return true
	return keyword_stack != null and keyword_stack.is_open() \
		and keyword_stack.get_stack_rect().has_point(point)


func _prompt_pending() -> bool:
	if _root == null or not is_instance_valid(_root) or not ("target_candidates" in _root):
		return false
	var raw: Variant = _root.get("target_candidates")
	if raw is Array:
		var candidates: Array = raw
		return not candidates.is_empty()
	return false


func _intents() -> Array[EnemyIntent]:
	var out: Array[EnemyIntent] = []
	if game_manager == null or not is_instance_valid(game_manager):
		return out
	var raw: Variant = game_manager.get("current_intents")
	if raw is Array:
		var list: Array = raw
		for item: Variant in list:
			if item is EnemyIntent:
				var intent: EnemyIntent = item
				out.append(intent)
	return out


func _open_keyword_card(id: String, depth: int, anchor: Rect2) -> void:
	if keyword_stack == null or popup == null or not popup.is_open():
		return
	var card: Dictionary = KeywordGlossary.card_for(id, _tooltip_catalog, depth)
	if card.is_empty():
		return
	if _chain.size() > depth:
		_chain.resize(depth)
	_chain.append(card)
	# PEEK: a hovered card ignores the pointer; crossing into it must not yank it away.
	keyword_stack.set_interactive(_chain_pinned)
	keyword_stack.show_keywords(_chain, anchor, popup.docked_right())


func _clear_chain() -> void:
	_chain.clear()
	_chain_pinned = false
	if keyword_stack != null:
		keyword_stack.set_interactive(false)
		keyword_stack.hide_keywords()
#endregion


#region Signal Handlers
func _on_popup_closed() -> void:
	_clear_chain()
	_mark_inspected(null)


func _on_popup_selection_changed() -> void:
	_clear_chain()


func _on_keyword_clicked(keyword_id: String, anchor: Rect2) -> void:
	_chain_pinned = true
	_open_keyword_card(keyword_id, 0, anchor)


# HOVER: a term under the pointer peeks its card; the click is what keeps it there.
func _on_keyword_hover_started(keyword_id: String, anchor: Rect2) -> void:
	if _chain_pinned:
		return
	_open_keyword_card(keyword_id, 0, anchor)


func _on_keyword_hover_ended(keyword_id: String) -> void:
	if _chain_pinned or _chain.is_empty():
		return
	if str(_chain[0].get("id", "")) != keyword_id:
		return
	_clear_chain()


func _on_stack_keyword_clicked(keyword_id: String, depth: int) -> void:
	if popup == null:
		return
	_chain_pinned = true
	_open_keyword_card(keyword_id, depth + 1, popup.panel_edge_rect())
#endregion
