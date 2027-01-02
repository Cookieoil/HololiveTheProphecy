class_name InventoryBinding
extends RefCounted
## Opens the shared inventory from a top-bar icon button.
##
## The button is built here rather than added to `Scenes/BattleScene/BattleScene.tscn`, so the
## scene stays the seam every subsystem hangs from and the bar is unchanged on a run whose staged
## flag is off: the rollback is one JSON edit, not a scene edit. It wears the bar's one icon-button
## shape - the 28 px square, no chrome and a hover lift - so it reads as the bar's own action
## beside the Settings icon instead of as a word in a box. The turn leaves are not here: the
## Convert and End Turn plates sit in the hand's free corner (`Scenes/HUD/ConvertButton.gd`).
##
## Split out of the scene for the same reason the pile viewer and the options bindings are: this
## half needs the scene only for its flags, its top bar and its canvas. The window itself is
## `Scenes/HUD/InventoryPopup.gd`; this file is the seam between it and the bar.

#region Constants
## Staged flag that bounds the window (Data/json/features.json).
const FLAG_NAME: String = "grid_inventory"
## Above the HUD (2) and the tester palette (20), the same band the pile viewer sits in, so a
## window the player opened on purpose still covers it.
const LAYER: int = UiLayers.COMBAT_WINDOW
const POPUP_NAME: String = "InventoryPopup"
## The surface this binding mounts: the window's fixed furniture lives in the scene on the shared
## `Scenes/HUD/HudPanelTheme.tres`, so `InventoryPopup.gd` keeps the state and the handlers only.
const POPUP_SCENE: PackedScene = preload("res://Scenes/HUD/InventoryPopup.tscn")
## Where the button goes: the bar's right group, before the Settings icon.
const BUTTON_PARENT_PATH: String = "HUD/TopBar/Margin/HBox/RightGroup"
const BUTTON_NAME: String = "InventoryButton"
## The board's one hover slab, handed to the window so a piece in the hand can hold it shut.
const TOOLTIP_OVERLAY_PATH: String = "HudTooltipLayer/HudTooltipOverlay"
## The square the bar's three action icons wear, so the inventory is a fourth of the same kind.
const BUTTON_SIZE: Vector2 = Vector2(28.0, 28.0)
## The placeholder logo every top-bar icon draws until the art pass gives each one its own.
const BUTTON_ICON: Texture2D = preload("res://Scenes/BattleScene/Assets/icon.svg")
## A slight white tint while the pointer is on the button - the same neutral lift the bar's icon
## buttons wear.
const HOVER_TINT: Color = Color(1.25, 1.25, 1.25, 1.0)
## The tooltip names the inventory and the key that opens it. The key half is filled in from the
## live binding by the scene, so a rebind never leaves the button claiming a key that is gone.
const KEY_BUTTON_TOOLTIP: String = "ui.inventory.button.tooltip"
const SOURCE_BUTTON_TOOLTIP: String = "Inventory - %s\nShared bag. Placed items buff all allies."
## The same slab for a run whose inventory key is unbound: the title line has to survive without
## a key, because a two-line payload is what the hover overlay is built to draw.
const KEY_BUTTON_TOOLTIP_UNBOUND: String = "ui.inventory.button.tooltip.unbound"
const SOURCE_BUTTON_TOOLTIP_UNBOUND: String = "Inventory\nShared bag. Placed items buff all allies."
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
var _hotkey: String = ""
var _hovered: bool = false
var _hover_tween: Tween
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

	popup = POPUP_SCENE.instantiate() as InventoryPopup
	popup.name = POPUP_NAME
	popup.tooltip_overlay = root.get_node_or_null(TOOLTIP_OVERLAY_PATH) as HudTooltipOverlay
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
	_refresh_hover()
	return true


## Opens the shared inventory when it is closed and closes it when it is open. The Inventory button
## and the inventory hotkey both land here, so the two routes can never disagree about the window's
## state.
func toggle() -> void:
	if open():
		return
	close_if_open()


## Closes the window when it is open. True when there was one to close, so the scene can spend an
## Escape on it instead of passing it on to the board.
func close_if_open() -> bool:
	if popup == null or not popup.is_open():
		return false
	popup.close_popup()
	_refresh_hover()
	return true


## True while the window is on screen.
func is_open() -> bool:
	return popup != null and popup.is_open()


## Re-reads the run: pushes the current bag into an open window and turns the button on or off for
## this run's flag. Called on every state change, so a bag granted mid-battle shows up.
func refresh(state: GameState) -> void:
	var active: bool = state != null and _active(state)
	_apply_interaction(active)
	_apply_tooltip()
	if popup != null and popup.is_open() and state != null:
		popup.refresh()


## Re-titles the button's tooltip from the live binding, so the icon names the key that opens the
## same window. The scene calls this whenever the bindings change.
func set_hotkey_label(hotkey: String) -> void:
	_hotkey = hotkey
	_apply_tooltip()
#endregion

#region Private Methods
func _build_button() -> Button:
	var bar: Node = null
	if _root != null and is_instance_valid(_root):
		bar = _root.get_node_or_null(BUTTON_PARENT_PATH)
	if not (bar is HBoxContainer):
		return null
	var added: Button = Button.new()
	added.name = BUTTON_NAME
	added.custom_minimum_size = BUTTON_SIZE
	added.focus_mode = Control.FOCUS_NONE
	var empty: StyleBoxEmpty = StyleBoxEmpty.new()
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		added.add_theme_stylebox_override(state, empty)
	added.icon = BUTTON_ICON
	added.expand_icon = true
	added.mouse_filter = Control.MOUSE_FILTER_STOP
	added.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	added.pressed.connect(_on_button_pressed)
	added.mouse_entered.connect(_on_button_hovered.bind(true))
	added.mouse_exited.connect(_on_button_hovered.bind(false))
	added.resized.connect(func() -> void: added.pivot_offset = added.size * 0.5)
	var group: HBoxContainer = bar
	group.add_child(added)
	group.move_child(added, 0)
	_apply_tooltip()
	return added


func _apply_tooltip() -> void:
	if button == null or not is_instance_valid(button):
		return
	_hotkey = ""
	if _root != null and is_instance_valid(_root) and ("hotkey_settings" in _root):
		var raw: Variant = _root.get("hotkey_settings")
		if raw is HotkeySettings:
			var settings: HotkeySettings = raw
			if settings.is_bound(HotkeySettings.ACTION_BAG):
				_hotkey = HotkeySettings.format_keycode(settings.get_key(HotkeySettings.ACTION_BAG))
	if _hotkey.is_empty():
		button.tooltip_text = TranslationLoader.translate_key(
			KEY_BUTTON_TOOLTIP_UNBOUND, SOURCE_BUTTON_TOOLTIP_UNBOUND
		)
		return
	var marked_up: String = TranslationLoader.translate_key(KEY_BUTTON_TOOLTIP, SOURCE_BUTTON_TOOLTIP)
	button.tooltip_text = marked_up % _hotkey


func _active(state: GameState) -> bool:
	return FeatureFlags.is_active(state.flags, FLAG_NAME)


# INV: flag off -> button removed + window closed; no control survives a run.
func _apply_interaction(active: bool) -> void:
	if button == null or not is_instance_valid(button):
		return
	button.visible = active
	button.disabled = not active
	if active:
		return
	_hovered = false
	_hover_tween = HoverPopCurve.tween_control(
		button, false, HoverPopCurve.ICON_HOVER_SCALE, HOVER_TINT, "self_modulate",
		_hover_tween, true
	)
	if popup != null and popup.is_open():
		popup.close_popup()


func _refresh_hover(instant: bool = false) -> void:
	if button == null or not is_instance_valid(button):
		return
	var lit: bool = button.visible and (_hovered or is_open())
	_hover_tween = HoverPopCurve.tween_control(
		button, lit, HoverPopCurve.ICON_HOVER_SCALE, HOVER_TINT, "self_modulate",
		_hover_tween, instant
	)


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
	if hovered:
		_apply_tooltip()
	_hovered = hovered
	_refresh_hover()


func _on_inventory_changed() -> void:
	if _root != null and is_instance_valid(_root) and _root.is_inside_tree():
		_root.get_viewport().set_input_as_handled()
	if game_manager != null and is_instance_valid(game_manager):
		game_manager.checkpoint_now()


func _on_popup_closed() -> void:
	if button == null or not is_instance_valid(button):
		return
	_refresh_hover()
#endregion
