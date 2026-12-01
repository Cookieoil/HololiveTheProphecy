class_name HotkeysTabView
extends VBoxContainer
## The Hotkeys page of the options window: one keycap per action, with a
## quick-cast toggle underneath every slot that can cast or play something.
##
## View-only, like every other panel here: it renders the bindings it is handed
## and *asks* for a change with a typed signal. Scenes/BattleScene/BattleScene.gd
## owns the HotkeySettings, so the scene applies the request and pushes a fresh
## snapshot back down - which is what makes Cancel able to put every rebind back.
##
## Clicking a keycap starts a rebind capture: the keycap goes amber, the page
## shows a prompt, and the next key press is taken (Esc cancels, Backspace
## unbinds). The capture consumes the event before the battle's own keyboard
## handling sees it, so rebinding the End Turn key to Escape cannot half-apply.

#region Signals
## A keycap was pressed and the next key should become this action's binding.
signal binding_change_requested(action_id: String, keycode: Key)
## One slot's quick-cast toggle was flipped.
signal quick_cast_change_requested(action_id: String, enabled: bool)
## "Quick Cast All" / "Normal Cast All" was pressed.
signal quick_cast_all_requested(enabled: bool)
## "Quick Cast With Indicator" was toggled.
signal indicator_change_requested(enabled: bool)
## "Switch selected card on press" was toggled.
signal switch_on_press_change_requested(enabled: bool)
#endregion

#region Constants
## Square corners (0 px): the page and the debug palette's chrome are one surface.
const CORNER_RADIUS: int = 0
const KEYCAP_SIZE: Vector2 = Vector2(54.0, 40.0)
## The quick-cast chip under a keycap: the keycap's own width, and tall enough to
## be a real 24 px pointer target instead of a glyph with no hit box.
const BOLT_SIZE: Vector2 = Vector2(54.0, 24.0)
const TILE_SEPARATION: int = 6
const ROW_SEPARATION: int = 6
const BULK_BUTTON_SIZE: Vector2 = Vector2(0.0, 26.0)
const KEYCAP_BORDER_WIDTH: int = 2
const BOLT_BORDER_WIDTH: int = 1
const KEYCAP_FONT_SIZE: int = 15
const CAPTION_FONT_SIZE: int = 10
const BUTTON_STATES: Array[String] = ["normal", "hover", "pressed", "disabled"]
## A toggle button draws `pressed` while it is on and `hover_pressed` while it is
## on *and* hovered, so both need a style or the lit chip loses its hover.
const BOLT_STATES: Array[String] = ["normal", "hover", "pressed", "hover_pressed", "disabled"]

const KEYCAP_BG: Color = Color(0.11, 0.14, 0.20, 1.0)
const KEYCAP_HOVER_BG: Color = Color(0.16, 0.21, 0.29, 1.0)
const KEYCAP_PRESSED_BG: Color = Color(0.09, 0.13, 0.19, 1.0)
const KEYCAP_BORDER: Color = Color(0.34, 0.62, 0.80, 0.9)
const KEYCAP_ACTIVE_BORDER: Color = Color(0.62, 0.88, 1.0)
const BOLT_BG: Color = Color(0.07, 0.09, 0.13, 1.0)
const BOLT_HOVER_BG: Color = Color(0.12, 0.17, 0.23, 1.0)
const BOLT_ON_BG: Color = Color(0.10, 0.26, 0.34, 1.0)
const BOLT_BORDER: Color = Color(0.26, 0.42, 0.54, 0.9)
const BOLT_HOVER_BORDER: Color = Color(0.45, 0.70, 0.88)
const BOLT_ON_BORDER: Color = Color(0.45, 0.95, 1.0)
## The ring a focused control draws, in the tone a hovered keycap already uses.
##
## It lives on this page because this is where the window's control chrome and its
## lit-border tone already are. A player driving the options window with a keyboard or a
## pad has no pointer to read, so the border is the only thing left that can say which
## control the next press will hit.
const FOCUS_BORDER: Color = KEYCAP_ACTIVE_BORDER
const FOCUS_BORDER_WIDTH: int = 2
const CAPTION_COLOR: Color = Color(0.58, 0.66, 0.78)
const CAPTURE_COLOR: Color = Color(1.0, 0.75, 0.38)
## A lit quick-cast chip is bright cyan; an off one reads as inert slate.
const QUICK_CAST_ON_COLOR: Color = Color(0.45, 0.95, 1.0)
const QUICK_CAST_OFF_COLOR: Color = Color(0.46, 0.55, 0.66)
const QUICK_CAST_OFF_HOVER_COLOR: Color = Color(0.66, 0.78, 0.90)

## The tab title, and the node name the TabContainer shows as the tab label.
const TAB_TITLE: String = "Hotkeys"
const ALLY_GROUP_TITLE: String = "Allies & Ultimates"
const TURN_GROUP_TITLE: String = "Turn Actions"
const CARD_GROUP_TITLE: String = "Hand Cards"
const OPTIONS_TITLE: String = "Quick Cast Options"
const QUICK_CAST_ALL_TEXT: String = "Quick Cast All"
const NORMAL_CAST_ALL_TEXT: String = "Normal Cast All"
const INDICATOR_TEXT: String = "Quick Cast With Indicator"
const SWITCH_ON_PRESS_TEXT: String = "Switch selected card upon pressing another slot"
const CAPTURE_GLYPH: String = "…"
## Hover text for a quick-cast bolt. `%s` is the state the press would switch to.
const BOLT_TOOLTIP: String = "Quick Cast\nPlay on the hovered ally without a second key press.\nPress to turn %s."
## Hover text for a turn action's bolt. Those keys have no target to pick, so the flag is
## stored with the slot rather than promising a second press it will never take.
const TURN_BOLT_TOOLTIP: String = "Quick Cast\nStored with this slot, so both cast modes cover every action.\nThis key acts on a single press either way. Press to turn %s."
## One line of why per option button, keyed by its own label.
const OPTION_HINTS: Dictionary = {
	QUICK_CAST_ALL_TEXT: "Turns quick cast on for every slot at once. A quick cast plays the slot's card on the ally under the cursor, without a second key press.",
	NORMAL_CAST_ALL_TEXT: "Turns quick cast off for every slot at once. A slot then takes two presses: one to pick it, one to send it.",
	INDICATOR_TEXT: "A quick cast that finds no ally under the cursor selects and highlights the card instead of doing nothing.",
	SWITCH_ON_PRESS_TEXT: "Pressing another slot moves the selection to it. Unchecked, the two slots are merged instead.",
}
const CAPTURE_PROMPT: String = "Press a key for %s  —  Esc cancels, Backspace unbinds"
const RESERVED_PROMPT: String = "That key is reserved (F1 opens the tester palette)  —  press another"

## Placeholder art for the quick-cast bolt, the same stand-in the mute buttons use.
const QUICK_CAST_ICON: Texture2D = preload("res://Scenes/BattleScene/Assets/icon2.png")
#endregion

#region Public Variables
## Keycap buttons, keyed by action id. Exposed so a test can click a real one.
var keycap_buttons: Dictionary = {}
## Quick-cast toggles, keyed by action id (only the cast/play slots have one).
var quick_cast_buttons: Dictionary = {}
var quick_cast_all_button: Button
var normal_cast_all_button: Button
var indicator_check: CheckBox
var switch_card_check: CheckBox
var capture_label: Label
#endregion

#region Private Variables
var _source: HotkeySettings
var _capturing_action: String = ""
var _hint_override: String = ""
# True while `refresh()` is writing into the widgets: a programmatic toggle move
# must not echo back out as a player edit.
var _syncing: bool = false
#endregion

#region Lifecycle Methods
func _init() -> void:
	name = TAB_TITLE
	add_theme_constant_override("separation", HudOptionsChrome.PAGE_SEPARATION)
	_build_layout()


func _notification(what: int) -> void:
	# Leaving the tab (or the window closing) must drop a half-finished capture,
	# otherwise the next key press anywhere would be swallowed by it.
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		cancel_capture()
#endregion

#region Public Methods
## Pushes a snapshot (HotkeySettings) into the widgets without emitting any change
## signal, so a refresh from the scene is never mistaken for a player edit.
func refresh(settings: HotkeySettings) -> void:
	_source = settings
	_syncing = true
	_render()
	_syncing = false


## True while the page is waiting for the player to press a key.
func is_capturing() -> bool:
	return not _capturing_action.is_empty()


## The action a capture is currently bound to, or `""` when none is.
func capturing_action() -> String:
	return _capturing_action


## Drops a capture without applying anything, so a key press outside the page is
## never swallowed.
func cancel_capture() -> void:
	if _capturing_action.is_empty():
		return
	_capturing_action = ""
	_hint_override = ""
	_syncing = true
	_render()
	_syncing = false


## The keycap button for one action, or null when the id is unknown.
func keycap_for(action_id: String) -> Button:
	var raw: Variant = keycap_buttons.get(action_id)
	if raw is Button:
		var button: Button = raw
		return button
	return null


## The quick-cast toggle for one action, or null when it has none.
func quick_cast_for(action_id: String) -> Button:
	var raw: Variant = quick_cast_buttons.get(action_id)
	if raw is Button:
		var button: Button = raw
		return button
	return null


## The square ring a focused control draws, drawn on top of its own state box and outside
## its edge, so the control keeps its hit box and its fill and only gains an outline.
static func make_focus_box() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = FOCUS_BORDER
	box.set_border_width_all(FOCUS_BORDER_WIDTH)
	box.set_corner_radius_all(CORNER_RADIUS)
	box.set_expand_margin_all(1.0)
	return box


## Makes one control reachable with a keyboard and a pad, and gives it the cue that shows
## where they are: the ring stylebox for a button-shaped control, and an outlined track for
## a slider, which draws no focus box of its own.
static func attach_focus_ring(control: Control) -> void:
	control.focus_mode = Control.FOCUS_ALL
	control.add_theme_stylebox_override("focus", make_focus_box())
	var slider: Range = control as Range
	if slider != null:
		slider.focus_entered.connect(_mark_slider_focus.bind(slider, true))
		slider.focus_exited.connect(_mark_slider_focus.bind(slider, false))
#endregion

#region Private Methods
func _build_layout() -> void:
	add_child(_build_bulk_row())
	_build_group(ALLY_GROUP_TITLE, HotkeySettings.ALLY_ACTIONS)
	_build_group(TURN_GROUP_TITLE, HotkeySettings.TURN_ACTIONS)
	_build_group(CARD_GROUP_TITLE, HotkeySettings.CARD_ACTIONS)
	HudOptionsChrome.add_section(self, OPTIONS_TITLE)
	indicator_check = _make_check(INDICATOR_TEXT)
	indicator_check.toggled.connect(_on_indicator_toggled)
	add_child(indicator_check)
	switch_card_check = _make_check(SWITCH_ON_PRESS_TEXT)
	switch_card_check.toggled.connect(_on_switch_on_press_toggled)
	add_child(switch_card_check)
	capture_label = _make_label("", CAPTION_FONT_SIZE, CAPTURE_COLOR)
	capture_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	capture_label.visible = false
	add_child(capture_label)


func _build_bulk_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", ROW_SEPARATION)
	quick_cast_all_button = _make_bulk_button(QUICK_CAST_ALL_TEXT)
	quick_cast_all_button.pressed.connect(_on_quick_cast_all_pressed.bind(true))
	row.add_child(quick_cast_all_button)
	normal_cast_all_button = _make_bulk_button(NORMAL_CAST_ALL_TEXT)
	normal_cast_all_button.pressed.connect(_on_quick_cast_all_pressed.bind(false))
	row.add_child(normal_cast_all_button)
	return row


func _build_group(title: String, actions: PackedStringArray) -> void:
	HudOptionsChrome.add_section(self, title)
	var row := HFlowContainer.new()
	row.name = "Group" + HudOptionsChrome.node_suffix(title)
	row.add_theme_constant_override("h_separation", TILE_SEPARATION)
	row.add_theme_constant_override("v_separation", TILE_SEPARATION)
	add_child(row)
	for action_id: String in actions:
		row.add_child(_build_tile(action_id))


func _build_tile(action_id: String) -> VBoxContainer:
	var tile := VBoxContainer.new()
	tile.name = "Tile_" + action_id
	tile.add_theme_constant_override("separation", 2)

	var keycap := Button.new()
	keycap.name = "Keycap_" + action_id
	keycap.custom_minimum_size = KEYCAP_SIZE
	keycap.add_theme_font_size_override("font_size", KEYCAP_FONT_SIZE)
	_apply_keycap_style(keycap)
	keycap.pressed.connect(_on_keycap_pressed.bind(action_id))
	tile.add_child(keycap)
	keycap_buttons[action_id] = keycap

	tile.add_child(_build_bolt(action_id) if HotkeySettings.has_quick_cast(action_id)
		else _make_spacer(BOLT_SIZE))

	var caption := _make_label(
		HotkeySettings.action_short_label(action_id), CAPTION_FONT_SIZE, CAPTION_COLOR
	)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tile.add_child(caption)
	return tile


func _build_bolt(action_id: String) -> Button:
	var bolt := Button.new()
	bolt.name = "QuickCast_" + action_id
	bolt.toggle_mode = true
	bolt.custom_minimum_size = BOLT_SIZE
	bolt.icon = QUICK_CAST_ICON
	bolt.expand_icon = true
	# A Button aligns its icon left by default, which left the bolt hugging the
	# tile's own left edge instead of sitting centred under its keycap.
	bolt.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bolt.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	bolt.tooltip_text = _bolt_tooltip(action_id, false)
	_apply_bolt_style(bolt)
	bolt.toggled.connect(_on_quick_cast_toggled.bind(action_id))
	quick_cast_buttons[action_id] = bolt
	return bolt


# The bolt means a different thing under a turn action, which has no target to pick.
func _bolt_tooltip(action_id: String, quick: bool) -> String:
	var state: String = "off" if quick else "on"
	if HotkeySettings.slot_of(action_id) < 0:
		return TURN_BOLT_TOOLTIP % state
	return BOLT_TOOLTIP % state


func _apply_bolt_style(button: Button) -> void:
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state: String in BOLT_STATES:
		var box := StyleBoxFlat.new()
		box.bg_color = _bolt_fill(state)
		box.border_color = _bolt_edge(state)
		box.set_border_width_all(BOLT_BORDER_WIDTH)
		box.set_corner_radius_all(CORNER_RADIUS)
		box.content_margin_left = 1.0
		box.content_margin_right = 1.0
		box.content_margin_top = 1.0
		box.content_margin_bottom = 1.0
		button.add_theme_stylebox_override(state, box)
	button.add_theme_color_override("icon_normal_color", QUICK_CAST_OFF_COLOR)
	button.add_theme_color_override("icon_hover_color", QUICK_CAST_OFF_HOVER_COLOR)
	button.add_theme_color_override("icon_pressed_color", QUICK_CAST_ON_COLOR)
	button.add_theme_color_override("icon_hover_pressed_color", QUICK_CAST_ON_COLOR)
	button.add_theme_color_override("icon_disabled_color", QUICK_CAST_OFF_COLOR)
	attach_focus_ring(button)


func _bolt_fill(state: String) -> Color:
	if state == "pressed" or state == "hover_pressed":
		return BOLT_ON_BG
	if state == "hover":
		return BOLT_HOVER_BG
	return BOLT_BG


func _bolt_edge(state: String) -> Color:
	if state == "pressed" or state == "hover_pressed":
		return BOLT_ON_BORDER
	if state == "hover":
		return BOLT_HOVER_BORDER
	return BOLT_BORDER


func _apply_keycap_style(button: Button) -> void:
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state: String in BUTTON_STATES:
		var box := StyleBoxFlat.new()
		box.bg_color = _keycap_fill(state)
		box.border_color = _keycap_edge(state)
		box.set_border_width_all(KEYCAP_BORDER_WIDTH)
		box.set_corner_radius_all(CORNER_RADIUS)
		box.content_margin_left = 4.0
		box.content_margin_right = 4.0
		box.content_margin_top = 2.0
		box.content_margin_bottom = 2.0
		button.add_theme_stylebox_override(state, box)
	attach_focus_ring(button)


func _keycap_fill(state: String) -> Color:
	if state == "pressed":
		return KEYCAP_PRESSED_BG
	if state == "hover":
		return KEYCAP_HOVER_BG
	return KEYCAP_BG


func _keycap_edge(state: String) -> Color:
	if state == "hover" or state == "pressed":
		return KEYCAP_ACTIVE_BORDER
	return KEYCAP_BORDER


# A slider paints no `focus` box, so its cue is its own track: outlined while the keyboard
# or a pad is on it, and the theme's track again once focus leaves.
static func _mark_slider_focus(slider: Range, focused: bool) -> void:
	if not focused:
		slider.remove_theme_stylebox_override("slider")
		return
	var base: StyleBox = slider.get_theme_stylebox("slider")
	var box: StyleBoxFlat = base.duplicate() as StyleBoxFlat
	if box == null:
		return
	box.border_color = FOCUS_BORDER
	box.set_border_width_all(FOCUS_BORDER_WIDTH)
	box.set_expand_margin_all(1.0)
	slider.add_theme_stylebox_override("slider", box)


func _make_bulk_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = BULK_BUTTON_SIZE
	button.tooltip_text = "%s\n%s" % [text, OPTION_HINTS.get(text, "")]
	attach_focus_ring(button)
	return button


func _make_check(text: String) -> CheckBox:
	var box := CheckBox.new()
	box.text = text
	box.tooltip_text = "%s\n%s" % [text, OPTION_HINTS.get(text, "")]
	attach_focus_ring(box)
	return box


func _make_spacer(min_size: Vector2) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size = min_size
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return spacer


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
	for action_id: String in HotkeySettings.ACTIONS:
		_render_keycap(action_id)
		_render_bolt(action_id)
	if indicator_check != null:
		indicator_check.button_pressed = _source.show_cast_indicator
	if switch_card_check != null:
		switch_card_check.button_pressed = _source.switch_card_on_press
	_render_capture_label()


func _render_keycap(action_id: String) -> void:
	var keycap: Button = keycap_for(action_id)
	if keycap == null:
		return
	var capturing: bool = action_id == _capturing_action
	var keycode: Key = _source.get_key(action_id)
	keycap.text = CAPTURE_GLYPH if capturing else HotkeySettings.format_keycode(keycode)
	keycap.self_modulate = CAPTURE_COLOR if capturing else Color.WHITE
	keycap.tooltip_text = HotkeySettings.action_tooltip(
		action_id, keycode, _source.is_quick_cast(action_id)
	)


func _render_bolt(action_id: String) -> void:
	var bolt: Button = quick_cast_for(action_id)
	if bolt == null:
		return
	var quick: bool = _source.is_quick_cast(action_id)
	bolt.button_pressed = quick
	bolt.tooltip_text = _bolt_tooltip(action_id, quick)


func _render_capture_label() -> void:
	if capture_label == null:
		return
	capture_label.visible = not _capturing_action.is_empty()
	if not capture_label.visible:
		return
	capture_label.text = _hint_override if not _hint_override.is_empty() \
		else CAPTURE_PROMPT % HotkeySettings.action_title(_capturing_action)


func _begin_capture(action_id: String) -> void:
	_capturing_action = action_id
	_hint_override = ""
	_render()
#endregion


#region Signal Handlers
func _input(event: InputEvent) -> void:
	if _capturing_action.is_empty() or not is_visible_in_tree():
		return
	var key_event: InputEventKey = event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return
	var code: Key = key_event.keycode
	if code == KEY_NONE:
		code = key_event.physical_keycode
	if HotkeySettings.is_modifier(code):
		return
	# The capture owns the very next key: it must not also reach the battle's own
	# keyboard handling, or rebinding End Turn onto Escape would fire both.
	get_viewport().set_input_as_handled()
	var action_id: String = _capturing_action
	if code == KEY_ESCAPE:
		cancel_capture()
		return
	if code == KEY_BACKSPACE or code == KEY_DELETE:
		binding_change_requested.emit(action_id, KEY_NONE)
		cancel_capture()
		return
	if not HotkeySettings.is_bindable(code):
		_hint_override = RESERVED_PROMPT
		_render()
		return
	binding_change_requested.emit(action_id, code)
	cancel_capture()


func _on_keycap_pressed(action_id: String) -> void:
	if _capturing_action == action_id:
		cancel_capture()
		return
	_begin_capture(action_id)


func _on_quick_cast_toggled(pressed: bool, action_id: String) -> void:
	if _syncing:
		return
	quick_cast_change_requested.emit(action_id, pressed)


func _on_quick_cast_all_pressed(enabled: bool) -> void:
	quick_cast_all_requested.emit(enabled)


func _on_indicator_toggled(pressed: bool) -> void:
	if _syncing:
		return
	indicator_change_requested.emit(pressed)


func _on_switch_on_press_toggled(pressed: bool) -> void:
	if _syncing:
		return
	switch_on_press_change_requested.emit(pressed)
#endregion
