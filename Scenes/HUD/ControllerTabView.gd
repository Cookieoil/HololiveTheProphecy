class_name ControllerTabView
extends VBoxContainer
## The Controller page of the options window: the on/off switch, whatever Steam is
## doing to the pad, and one chip per action.
##
## View-only, like every other panel here: it renders the bindings it is handed and
## *asks* for a change with a typed signal. Scenes/BattleScene/BattleScene.gd owns
## the ControllerSettings, so the scene applies the request and pushes a fresh
## snapshot back down - which is what makes Cancel able to put every rebind back.
##
## When Steam Input owns the layout (Core/Input/SteamInputDetector.gd) every chip is
## disabled and the page says so: a remap here would be overwritten by Steam a frame
## later, and offering it would be a button that silently does nothing.

#region Signals
## The enable switch was flipped.
signal controller_enabled_requested(enabled: bool)
## A chip was pressed and the next pad button should become this action's binding.
signal binding_change_requested(action_id: String, button: JoyButton)
## \"Configure in Steam\" was pressed.
signal steam_configurator_requested
#endregion

#region Constants
## The tab title, and the node name the TabContainer shows as the tab label.
const TAB_TITLE: String = "Controller"
const ENABLE_TEXT: String = "Enable Controller"
## The page's own heading, so the switch below is not repeating a title.
const GAMEPAD_TITLE: String = "Gamepad"
const STEAM_TITLE: String = "Steam Input"
const STEAM_BUTTON_TEXT: String = "Configure in Steam"
const STEAM_OVERLAY_HINT: String = "Open the Steam overlay (Shift+Tab) and use Controller Configuration."
const BATTLE_GROUP_TITLE: String = "Battle Actions"
const CURSOR_GROUP_TITLE: String = "Cursor"
const CAPTURE_GLYPH: String = "…"
const CAPTURE_PROMPT: String = "Press a controller button for %s  —  Esc cancels, Backspace unbinds"
const RESERVED_PROMPT: String = "That button belongs to Steam's overlay  —  press another"
const LOCKED_PROMPT: String = "Steam Input owns these buttons  —  remap them in Steam"
const DISABLED_PROMPT: String = "Turn the controller on to change its buttons"

## Chrome, borrowed from the Hotkeys page so the two pages are provably one surface.
const CHIP_SIZE: Vector2 = HotkeysTabView.KEYCAP_SIZE
const CHIP_BORDER_WIDTH: int = HotkeysTabView.KEYCAP_BORDER_WIDTH
const CHIP_FONT_SIZE: int = HotkeysTabView.KEYCAP_FONT_SIZE
const CAPTION_FONT_SIZE: int = HotkeysTabView.CAPTION_FONT_SIZE
const SECTION_FONT_SIZE: int = HotkeysTabView.SECTION_FONT_SIZE
const TITLE_FONT_SIZE: int = HotkeysTabView.TITLE_FONT_SIZE
const TILE_SEPARATION: int = HotkeysTabView.TILE_SEPARATION
const ROW_SEPARATION: int = HotkeysTabView.ROW_SEPARATION
const CORNER_RADIUS: int = HotkeysTabView.CORNER_RADIUS
const BUTTON_STATES: Array[String] = ["normal", "hover", "pressed", "disabled"]
const TITLE_COLOR: Color = HotkeysTabView.TITLE_COLOR
const SECTION_COLOR: Color = HotkeysTabView.SECTION_COLOR
const CAPTION_COLOR: Color = HotkeysTabView.CAPTION_COLOR
const CAPTURE_COLOR: Color = HotkeysTabView.CAPTURE_COLOR
const CHIP_BG: Color = HotkeysTabView.KEYCAP_BG
const CHIP_HOVER_BG: Color = HotkeysTabView.KEYCAP_HOVER_BG
const CHIP_PRESSED_BG: Color = HotkeysTabView.KEYCAP_PRESSED_BG
const CHIP_BORDER: Color = HotkeysTabView.KEYCAP_BORDER
const CHIP_ACTIVE_BORDER: Color = HotkeysTabView.KEYCAP_ACTIVE_BORDER
## A locked page reads as inert slate rather than as a broken set of buttons.
const LOCKED_BG: Color = Color(0.09, 0.10, 0.13, 1.0)
const LOCKED_BORDER: Color = Color(0.24, 0.27, 0.32, 0.9)
const LOCKED_TEXT: Color = Color(0.44, 0.49, 0.56)
const STEAM_ON_COLOR: Color = Color(0.45, 0.95, 1.0)
const STEAM_OFF_COLOR: Color = Color(0.58, 0.66, 0.78)
const STEAM_ON_BG: Color = Color(0.08, 0.20, 0.27, 1.0)
const STEAM_ON_BORDER: Color = Color(0.45, 0.95, 1.0)
const STEAM_OFF_BG: Color = Color(0.11, 0.14, 0.20, 1.0)
const STEAM_OFF_BORDER: Color = Color(0.34, 0.42, 0.54, 0.9)
const STATUS_FONT_SIZE: int = 11
#endregion

#region Public Variables
## Chips, keyed by action id. Exposed so a test can click a real one.
var binding_buttons: Dictionary = {}
var enabled_check: CheckBox
var steam_status_label: Label
var steam_button: Button
var capture_label: Label
#endregion

#region Private Variables
var _source: ControllerSettings
var _steam: Dictionary = {}
var _capturing_action: String = ""
var _hint_override: String = ""
# True while `refresh()` is writing into the widgets: a programmatic toggle move
# must not echo back out as a player edit.
var _syncing: bool = false
#endregion

#region Lifecycle Methods
func _init() -> void:
	name = TAB_TITLE
	add_theme_constant_override("separation", ROW_SEPARATION)
	_build_layout()


func _notification(what: int) -> void:
	# Leaving the tab (or the window closing) must drop a half-finished capture,
	# otherwise the next pad press anywhere would be swallowed by it.
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		cancel_capture()
#endregion

#region Public Methods
## Pushes a ControllerSettings and the Steam status into the page without emitting
## any change signal, so a refresh from the scene is never mistaken for a player edit.
func refresh(settings: ControllerSettings, steam_status: Dictionary) -> void:
	_source = settings
	_steam = steam_status
	# A page that has just become read-only must not keep silently waiting for a
	# press the player can no longer apply.
	if _locked():
		_capturing_action = ""
		_hint_override = ""
	_syncing = true
	_render()
	_syncing = false


## True while the page is waiting for the player to press a pad button.
func is_capturing() -> bool:
	return not _capturing_action.is_empty()


## The action a capture is currently bound to, or `""` when none is.
func capturing_action() -> String:
	return _capturing_action


## Drops a capture without applying anything, so a pad press outside the page is
## never swallowed.
func cancel_capture() -> void:
	if _capturing_action.is_empty():
		return
	_capturing_action = ""
	_hint_override = ""
	_syncing = true
	_render()
	_syncing = false


## The chip for one action, or null when the id is unknown.
func binding_for(action_id: String) -> Button:
	var raw: Variant = binding_buttons.get(action_id)
	if raw is Button:
		var button: Button = raw
		return button
	return null


## True when Steam Input owns the layout, so the page is read-only.
func steam_active() -> bool:
	return SteamInputDetector.is_active(_steam)
#endregion

#region Private Methods
func _build_layout() -> void:
	add_child(_make_label(GAMEPAD_TITLE, TITLE_FONT_SIZE, TITLE_COLOR))
	enabled_check = _make_check(ENABLE_TEXT)
	enabled_check.toggled.connect(_on_enabled_toggled)
	add_child(enabled_check)
	_build_steam_row()
	_build_group(BATTLE_GROUP_TITLE, _actions_of(false))
	_build_group(CURSOR_GROUP_TITLE, _actions_of(true))
	capture_label = _make_label("", CAPTION_FONT_SIZE, CAPTURE_COLOR)
	capture_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	capture_label.visible = false
	add_child(capture_label)


# The Steam block is the page's headline when it is active and one quiet line when
# it is not, so a player never has to work out which of the two layouts they got.
func _build_steam_row() -> void:
	var row := HBoxContainer.new()
	row.name = "SteamRow"
	row.add_theme_constant_override("separation", ROW_SEPARATION)
	add_child(row)

	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 0)
	row.add_child(column)

	column.add_child(_make_label(STEAM_TITLE, SECTION_FONT_SIZE, SECTION_COLOR))
	steam_status_label = _make_label("", STATUS_FONT_SIZE, STEAM_OFF_COLOR)
	steam_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	steam_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(steam_status_label)

	steam_button = Button.new()
	steam_button.name = "SteamConfigurator"
	steam_button.text = STEAM_BUTTON_TEXT
	steam_button.custom_minimum_size = Vector2(0.0, 26.0)
	steam_button.visible = false
	steam_button.pressed.connect(_on_steam_pressed)
	HotkeysTabView.attach_focus_ring(steam_button)
	row.add_child(steam_button)


func _actions_of(navigation: bool) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	for action_id: String in ControllerSettings.ACTIONS:
		if ControllerSettings.is_navigation(action_id) == navigation:
			found.append(action_id)
	return found


func _build_group(title: String, actions: PackedStringArray) -> void:
	add_child(_make_label(title, SECTION_FONT_SIZE, SECTION_COLOR))
	var row := HFlowContainer.new()
	row.name = "Group" + title.replace(" ", "")
	row.add_theme_constant_override("h_separation", TILE_SEPARATION)
	row.add_theme_constant_override("v_separation", TILE_SEPARATION)
	add_child(row)
	for action_id: String in actions:
		row.add_child(_build_tile(action_id))


func _build_tile(action_id: String) -> VBoxContainer:
	var tile := VBoxContainer.new()
	tile.name = "Tile_" + action_id
	tile.add_theme_constant_override("separation", 2)

	var chip := Button.new()
	chip.name = "Chip_" + action_id
	chip.custom_minimum_size = CHIP_SIZE
	chip.add_theme_font_size_override("font_size", CHIP_FONT_SIZE)
	_apply_chip_style(chip)
	chip.pressed.connect(_on_chip_pressed.bind(action_id))
	tile.add_child(chip)
	binding_buttons[action_id] = chip

	var caption := _make_label(
		ControllerSettings.action_short_label(action_id), CAPTION_FONT_SIZE, CAPTION_COLOR
	)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tile.add_child(caption)
	return tile


func _apply_chip_style(button: Button) -> void:
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state: String in BUTTON_STATES:
		var box := StyleBoxFlat.new()
		box.bg_color = _chip_fill(state)
		box.border_color = _chip_edge(state)
		box.set_border_width_all(CHIP_BORDER_WIDTH)
		box.set_corner_radius_all(CORNER_RADIUS)
		box.content_margin_left = 4.0
		box.content_margin_right = 4.0
		box.content_margin_top = 2.0
		box.content_margin_bottom = 2.0
		button.add_theme_stylebox_override(state, box)
	HotkeysTabView.attach_focus_ring(button)


func _chip_fill(state: String) -> Color:
	if _locked():
		return LOCKED_BG
	if state == "pressed":
		return CHIP_PRESSED_BG
	if state == "hover":
		return CHIP_HOVER_BG
	return CHIP_BG


func _chip_edge(state: String) -> Color:
	if _locked():
		return LOCKED_BORDER
	if state == "hover" or state == "pressed":
		return CHIP_ACTIVE_BORDER
	return CHIP_BORDER


func _make_check(text: String) -> CheckBox:
	var box := CheckBox.new()
	box.name = "EnableController"
	box.text = text
	box.tooltip_text = "%s\nOff ignores the pad entirely, so a mouse-only run is never disturbed." % text
	HotkeysTabView.attach_focus_ring(box)
	return box


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _render() -> void:
	if _source == null:
		return
	enabled_check.button_pressed = _source.controller_enabled
	var locked: bool = _locked()
	for action_id: String in ControllerSettings.ACTIONS:
		_render_chip(action_id, locked)
	_render_steam()
	_render_capture_label()


func _render_chip(action_id: String, locked: bool) -> void:
	var chip: Button = binding_for(action_id)
	if chip == null:
		return
	var capturing: bool = action_id == _capturing_action
	var button: JoyButton = _source.get_button(action_id)
	_apply_chip_style(chip)
	chip.disabled = locked
	chip.text = CAPTURE_GLYPH if capturing else ControllerSettings.format_button(button)
	chip.self_modulate = _chip_tint(capturing, locked)
	chip.tooltip_text = ControllerSettings.action_tooltip(action_id, button)
	if locked:
		chip.tooltip_text = "%s\n%s" % [
			ControllerSettings.action_title(action_id), _lock_reason()
		]


# Two different locks read as two different reasons: Steam owns the layout, or the
# player switched the pad off. A single message would send a mouse-only player to
# Steam's configurator to fix a switch that is on this page.
func _lock_reason() -> String:
	return LOCKED_PROMPT if steam_active() else DISABLED_PROMPT


# Amber while the chip is waiting for a press, slate while the page is locked, and
# plain white when it is just showing a binding.
func _chip_tint(capturing: bool, locked: bool) -> Color:
	if capturing:
		return CAPTURE_COLOR
	return LOCKED_TEXT if locked else Color.WHITE


func _render_steam() -> void:
	var active: bool = steam_active()
	steam_status_label.text = _reason()
	steam_status_label.add_theme_color_override(
		"font_color", STEAM_ON_COLOR if active else STEAM_OFF_COLOR
	)
	var can_open: bool = active and _bool_of(_steam.get(SteamInputDetector.KEY_CAN_OPEN))
	steam_button.visible = can_open
	steam_button.tooltip_text = STEAM_OVERLAY_HINT
	_style_steam_button(active)


func _style_steam_button(active: bool) -> void:
	for state: String in BUTTON_STATES:
		var box := StyleBoxFlat.new()
		box.bg_color = STEAM_ON_BG if active else STEAM_OFF_BG
		box.border_color = STEAM_ON_BORDER if active else STEAM_OFF_BORDER
		box.set_border_width_all(CHIP_BORDER_WIDTH)
		box.set_corner_radius_all(CORNER_RADIUS)
		box.content_margin_left = 6.0
		box.content_margin_right = 6.0
		steam_button.add_theme_stylebox_override(state, box)


func _reason() -> String:
	var raw: Variant = _steam.get(SteamInputDetector.KEY_REASON)
	if raw is String:
		var text: String = raw
		if not text.is_empty():
			return text
	return SteamInputDetector.REASON_NONE


func _render_capture_label() -> void:
	if capture_label == null:
		return
	capture_label.visible = not _capturing_action.is_empty()
	if not capture_label.visible:
		return
	capture_label.text = _hint_override if not _hint_override.is_empty() \
		else CAPTURE_PROMPT % ControllerSettings.action_title(_capturing_action)


func _begin_capture(action_id: String) -> void:
	_capturing_action = action_id
	_hint_override = ""
	_render()


func _locked() -> bool:
	if steam_active():
		return true
	return _source != null and not _source.controller_enabled


static func _bool_of(raw: Variant) -> bool:
	if raw is bool:
		var bool_value: bool = raw
		return bool_value
	return false
#endregion


#region Signal Handlers
func _input(event: InputEvent) -> void:
	if _capturing_action.is_empty() or not is_visible_in_tree():
		return
	var key_event: InputEventKey = event as InputEventKey
	if key_event != null:
		_handle_capture_key(key_event)
		return
	var button_event: InputEventJoypadButton = event as InputEventJoypadButton
	if button_event != null and button_event.pressed:
		_handle_capture_button(button_event)


func _handle_capture_key(event: InputEventKey) -> void:
	if not event.pressed or event.echo:
		return
	var code: Key = event.keycode
	if code == KEY_NONE:
		code = event.physical_keycode
	if code != KEY_ESCAPE and code != KEY_BACKSPACE and code != KEY_DELETE:
		return
	get_viewport().set_input_as_handled()
	if code == KEY_ESCAPE:
		cancel_capture()
		return
	var action_id: String = _capturing_action
	binding_change_requested.emit(action_id, JOY_BUTTON_INVALID)
	cancel_capture()


func _handle_capture_button(event: InputEventJoypadButton) -> void:
	# The capture owns the very next pad press: it must not also reach the battle's
	# own controller handling, or rebinding Confirm onto B would confirm and cancel.
	get_viewport().set_input_as_handled()
	var button: JoyButton = event.button_index
	if not ControllerSettings.is_bindable(button):
		_hint_override = RESERVED_PROMPT
		_render()
		return
	var action_id: String = _capturing_action
	binding_change_requested.emit(action_id, button)
	cancel_capture()


func _on_chip_pressed(action_id: String) -> void:
	if _locked():
		return
	if _capturing_action == action_id:
		cancel_capture()
		return
	_begin_capture(action_id)


func _on_enabled_toggled(pressed: bool) -> void:
	if _syncing:
		return
	controller_enabled_requested.emit(pressed)


func _on_steam_pressed() -> void:
	steam_configurator_requested.emit()
#endregion
