class_name SettingsPopup
extends PanelContainer
## The options window, opened from the top bar's Settings icon.
##
## Built in code and drawn in the debug palette's chrome - the same background,
## border, corner and padding constants - so the two surfaces read as one HUD
## instead of two unrelated windows.
##
## View-only, like every other panel here: it renders the mixer values it is
## handed and *asks* for a change with a typed signal. BattleScene owns the
## AudioSettings and the AudioManager, so a slider drag previews the mix live
## while Cancel can still put the previous one back.
##
## Five pages so far. Sound renders the mixer; Graphics renders the display record
## (Scenes/HUD/GraphicsTabView.gd); Accessibility renders the colour-blind and
## comfort record (Scenes/HUD/AccessibilityTabView.gd); Hotkeys renders the keyboard
## bindings (Scenes/HUD/HotkeysTabView.gd) and asks for a rebind the same way, so
## Cancel puts every new key back too; Controller renders the gamepad bindings
## (Scenes/HUD/ControllerTabView.gd), the pad's on/off switch and whatever Steam
## Input is doing to the pad. The tab strip is a TabContainer, so a Game page is one
## builder call away.
##
## Reachable without a mouse: every control is a real Tab stop wearing the same focus ring,
## opening the window puts the keyboard on the tab strip so Left and Right change page from
## the first press, and closing it hands the keyboard back to the board. A player who only
## ever touches a pad can still turn on Reduced Motion.
##
## That navigation lives in `_input` rather than in the strip's own key handling, so one
## press is exactly one page for an arrow key and a d-pad alike and a slider inside a page
## keeps its own arrows. The `tab_focus` box is set on the TabContainer, because it
## re-applies its theme items to the internal TabBar and would paint over a box placed
## there, and a hidden page is skipped rather than becoming a stop that shows nothing.
##
## The window also fits the screen it is on. The UI scale the Accessibility page offers tops
## out at 150%, which on a 720p screen leaves an 853x480 logical viewport: 40 px shorter
## than this panel ships as, so the header and the footer - and with them Apply and Cancel -
## used to hang off the bottom edge. The panel shrinks to the screen less a margin and every
## page scrolls, because a player who needs the larger type still has to be able to save it.

#region Signals
## A slider moved. `linear` is the normalised volume, 0.0 to 1.0.
signal volume_changed(bus: String, linear: float)
## A channel's mute button was toggled.
signal bus_mute_toggled(bus: String, muted: bool)
## "Disable All Sound" was toggled.
signal mute_all_toggled(muted: bool)
## "Mute When Unfocused" was toggled.
signal mute_unfocused_toggled(muted: bool)
## "Restore Defaults" was pressed.
signal restore_defaults_requested()
## A keycap was pressed on the Hotkeys page and the next key should become that
## action's binding. KEY_NONE means the player asked to unbind it.
signal hotkey_bound(action_id: String, keycode: Key)
## One slot's quick-cast toggle was flipped.
signal hotkey_quick_cast_toggled(action_id: String, enabled: bool)
## "Quick Cast All" / "Normal Cast All" was pressed.
signal hotkey_quick_cast_all(enabled: bool)
## "Quick Cast With Indicator" was toggled.
signal hotkey_indicator_toggled(enabled: bool)
## "Switch selected card upon pressing another slot" was toggled.
signal hotkey_switch_on_press_toggled(enabled: bool)
## The Controller page's enable switch was flipped.
signal controller_enabled_toggled(enabled: bool)
## A Controller page chip was pressed and the next pad button should become that
## action's binding. JOY_BUTTON_INVALID means the player asked to unbind it.
signal controller_bound(action_id: String, button: JoyButton)
## The Controller page asked Steam to open its own Controller Configurator.
signal steam_configurator_requested
## A Graphics page control changed. The payload is a fresh GraphicsSettings.to_dict().
signal graphics_changed(snapshot: Dictionary)
## An Accessibility page control changed. The payload is a fresh
## AccessibilitySettings.to_dict().
signal accessibility_changed(snapshot: Dictionary)
## The window just became visible. DisplayOptionBinding snapshots its two records
## here so Cancel can put them back, and repaints both pages from the live engine.
signal opened()
## "Okay" (or the close button) was pressed: keep the changes.
signal accepted()
## "Cancel" was pressed: put the mix back the way it was when the window opened.
signal cancelled()
#endregion

#region Constants
const PANEL_WIDTH: float = 560.0
const PANEL_HEIGHT: float = 520.0
## Screen space the panel keeps clear on every edge when the screen is smaller than it is.
const VIEWPORT_MARGIN: float = 16.0
const PADDING: int = 12
## Square corners (0 px): the panel and the hover tooltip slabs are one flat surface.
const CORNER_RADIUS: int = 0
## Accent border width, shared with the debug palette and the hover tooltip slab.
const BORDER_WIDTH: int = 2
const ROW_SEPARATION: int = 8
const SLIDER_MIN_WIDTH: float = 260.0
const READOUT_WIDTH: float = 34.0
const MUTE_BUTTON_SIZE: Vector2 = Vector2(28.0, 28.0)
const FOOTER_BUTTON_SIZE: Vector2 = Vector2(110.0, 30.0)
## The thin outline the Apply button wears while the mix has unsaved changes.
const APPLY_OUTLINE_WIDTH: int = 1
const APPLY_OUTLINE_COLOR: Color = Color(1.0, 1.0, 1.0, 0.9)
const BUTTON_STATES: Array[String] = ["normal", "hover", "pressed", "disabled"]
## Icon buttons draw no chrome, so hovering brightens the glyph instead - the same
## cue the top-bar icons give.
const ICON_HOVER_TINT: Color = Color(1.25, 1.25, 1.25)

## Palette lifted from the debug palette, so the two panels are provably one chrome.
const PANEL_BG: Color = DebugMenuPopup.PANEL_BG
const PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER
const TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR
const SECTION_COLOR: Color = DebugMenuPopup.SECTION_COLOR
const READOUT_COLOR: Color = DebugMenuPopup.READOUT_COLOR
const MUTED_COLOR: Color = Color(1.0, 0.72, 0.35)

const TITLE_TEXT: String = "≡ SETTINGS"
const RESTORE_TEXT: String = "Restore Defaults"
const APPLY_TEXT: String = "Apply"
const CANCEL_TEXT: String = "Cancel"
const SOUND_TAB_TITLE: String = "Sound"
const MUTE_ALL_TEXT: String = "Disable All Sound"
const MUTE_UNFOCUSED_TEXT: String = "Mute When Unfocused"
## Placeholder art: the two Godot logos stand in for the speaker glyphs until the
## real mute / unmute icons are drawn. Swapping them is a one-line change here.
const MUTE_ICON: Texture2D = preload("res://Scenes/BattleScene/Assets/icon.svg")
const UNMUTE_ICON: Texture2D = preload("res://Scenes/BattleScene/Assets/icon2.png")
#endregion

#region Public Variables
## Per-bus widgets, keyed by bus name. Exposed so a test can drive a real slider
## instead of reaching into private state.
var sliders: Dictionary = {}
var mute_buttons: Dictionary = {}
var readouts: Dictionary = {}
## The two global switches and the four header/footer buttons.
var mute_all_box: CheckBox
var mute_unfocused_box: CheckBox
var apply_button: Button
var cancel_button: Button
var restore_button: Button
var close_button: Button
## The header bar, which doubles as the drag handle: exposed so tooling can move the window
## with a real pointer drag instead of poking its offsets.
var header: HBoxContainer
## The Hotkeys page, exposed so tooling can click a real keycap and so a test can
## read a keycap's label back.
var hotkeys_view: HotkeysTabView
## The Controller page, exposed so a test can click a real chip, read its label back
## and check the Steam banner without reaching into private state.
var controller_view: ControllerTabView
## The Graphics page, exposed so a test can click a real stepper arrow and read its
## value label back.
var graphics_view: GraphicsTabView
## The Accessibility page, exposed so a test can click a real checkbox and read the
## colour-blind value back.
var accessibility_view: AccessibilityTabView
#endregion

#region Private Variables
var _tabs: TabContainer
var _dragging: bool = false
# True while `refresh()` is writing into the widgets: a programmatic slider move
# must not echo back out as a player edit.
var _syncing: bool = false
# True once the player has changed something, so the Apply button wears its
# outline. Cleared when the window opens and when Apply is pressed.
var _dirty: bool = false
#endregion

#region Lifecycle Methods
func _init() -> void:
	name = "SettingsPopup"
	visible = false
	custom_minimum_size = Vector2(PANEL_WIDTH, PANEL_HEIGHT)
	# Opaque to clicks: the window must never let a click through to the hand
	# cards behind it.
	mouse_filter = Control.MOUSE_FILTER_STOP
	_seat_centered()
	_build_layout()
	_apply_chrome()


func _ready() -> void:
	var viewport: Viewport = get_viewport()
	if viewport != null and not viewport.size_changed.is_connected(_fit_to_viewport):
		viewport.size_changed.connect(_fit_to_viewport)
	_fit_to_viewport()


func _input(event: InputEvent) -> void:
	if not visible or _tabs == null:
		return
	var strip: TabBar = _tab_strip()
	if strip == null or not strip.has_focus():
		return
	if event.is_action_pressed("ui_left"):
		_shift_tab(-1)
	elif event.is_action_pressed("ui_right"):
		_shift_tab(1)
	else:
		return
	get_viewport().set_input_as_handled()
#endregion


#region Public Methods
## Pushes a snapshot (AudioSettings.to_dict()) into the widgets without emitting
## any change signal, so a refresh from the scene is never mistaken for a player
## edit.
func refresh(snapshot: Dictionary) -> void:
	_syncing = true
	_apply_volumes(snapshot)
	_apply_mutes(snapshot)
	_syncing = false


## Pushes a HotkeySettings into the Hotkeys page without emitting any change
## signal, so a refresh from the scene is never mistaken for a player edit.
func refresh_hotkeys(settings: HotkeySettings) -> void:
	if hotkeys_view == null:
		return
	hotkeys_view.refresh(settings)


## Pushes a ControllerSettings and the Steam Input status into the Controller page
## without emitting any change signal.
func refresh_controller(settings: ControllerSettings, steam_status: Dictionary) -> void:
	if controller_view == null:
		return
	controller_view.refresh(settings, steam_status)


## Pushes a GraphicsSettings and the monitor count into the Graphics page without
## emitting any change signal.
func refresh_graphics(settings: GraphicsSettings, monitor_count: int) -> void:
	if graphics_view == null:
		return
	graphics_view.refresh(settings, monitor_count)


## Pushes an AccessibilitySettings into the Accessibility page without emitting any
## change signal.
func refresh_accessibility(settings: AccessibilitySettings) -> void:
	if accessibility_view == null:
		return
	accessibility_view.refresh(settings)


## Hides or shows the Graphics and Accessibility pages. A staged flag that is off for
## this run leaves the options window exactly as it shipped, without the two new pages.
func set_display_pages_visible(is_visible: bool) -> void:
	_set_page_hidden(GraphicsTabView.TAB_TITLE, not is_visible)
	_set_page_hidden(AccessibilityTabView.TAB_TITLE, not is_visible)


## Shows the window with a snapshot of the current mix. Nothing has been changed
## yet, so the Apply button starts without its outline.
func open_with(snapshot: Dictionary) -> void:
	refresh(snapshot)
	_set_dirty(false)
	_fit_to_viewport()
	visible = true
	opened.emit()
	focus_first_control.call_deferred()


## True while the window is on screen.
func is_open() -> bool:
	return visible


## True while the mix holds changes the player has not saved yet.
func is_dirty() -> bool:
	return _dirty


## Keeps the changes and closes.
func accept() -> void:
	if not visible:
		return
	_release_focus()
	visible = false
	_set_dirty(false)
	accepted.emit()


## Puts the mix back the way it was when the window opened, and closes.
func cancel() -> void:
	if not visible:
		return
	_release_focus()
	visible = false
	_set_dirty(false)
	cancelled.emit()


## Selects a tab by its title. Tooling seam: the UI snapshot runner captures each
## tab, and a tester can jump straight to one.
func show_tab(title: String) -> bool:
	if _tabs == null:
		return false
	for index: int in range(_tabs.get_tab_count()):
		if _tabs.get_tab_title(index) == title:
			_tabs.current_tab = index
			return true
	return false


## The title of the tab on screen, so a test can prove which page is showing.
func current_tab_title() -> String:
	if _tabs == null or _tabs.get_tab_count() == 0:
		return ""
	return _tabs.get_tab_title(_tabs.current_tab)


## Puts the keyboard on the page that is showing and returns the control that took it.
##
## Godot focuses nothing when a Control becomes visible, so a window opened with a pad had
## no focus at all and every press fell through to the board behind it. The tab strip comes
## first when it is on screen - it is the way into every other page - and the page's own
## first stop otherwise. `open_with()` defers this, because a Control cannot take the key
## focus until it is visible in the tree and that frame's layout has run.
func focus_first_control() -> Control:
	if not visible:
		return null
	var target: Control = _first_focusable(_tab_strip())
	if target == null:
		target = _first_focusable(_current_page())
	if target == null:
		return null
	target.grab_focus()
	return target
#endregion


#region Private Methods
func _seat_centered() -> void:
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = -custom_minimum_size.x * 0.5
	offset_right = custom_minimum_size.x * 0.5
	offset_top = -custom_minimum_size.y * 0.5
	offset_bottom = custom_minimum_size.y * 0.5


func _fit_to_viewport() -> void:
	var screen: Vector2 = get_viewport_rect().size
	if screen.x <= 0.0 or screen.y <= 0.0:
		return
	var target := Vector2(
		minf(PANEL_WIDTH, maxf(0.0, screen.x - VIEWPORT_MARGIN * 2.0)),
		minf(PANEL_HEIGHT, maxf(0.0, screen.y - VIEWPORT_MARGIN * 2.0))
	)
	if not target.is_equal_approx(custom_minimum_size):
		custom_minimum_size = target
		_seat_centered()
	_move_by(Vector2.ZERO, target)


# Slides the panel by a mouse delta, clamped so the window always stays inside the
# viewport. The clamp runs in screen space: a centre-anchored panel starts at a
# negative offset, so clamping the raw offset would snap it on the first drag.
func _move_by(delta: Vector2, panel_size: Vector2 = Vector2.ZERO) -> void:
	var viewport_size: Vector2 = get_viewport_rect().size
	var width: float = panel_size.x if panel_size.x > 0.0 else maxf(size.x, custom_minimum_size.x)
	var height: float = panel_size.y if panel_size.y > 0.0 else maxf(size.y, custom_minimum_size.y)
	var origin := Vector2(anchor_left * viewport_size.x, anchor_top * viewport_size.y)

	var left: float = clampf(origin.x + offset_left + delta.x, 0.0, maxf(0.0, viewport_size.x - width))
	var top: float = clampf(origin.y + offset_top + delta.y, 0.0, maxf(0.0, viewport_size.y - height))

	offset_left = left - origin.x
	offset_right = offset_left + width
	offset_top = top - origin.y
	offset_bottom = offset_top + height


func _apply_chrome() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = PANEL_BG
	box.border_color = PANEL_BORDER
	box.set_border_width_all(BORDER_WIDTH)
	box.set_corner_radius_all(CORNER_RADIUS)
	box.content_margin_left = float(PADDING)
	box.content_margin_right = float(PADDING)
	box.content_margin_top = float(PADDING)
	box.content_margin_bottom = float(PADDING)
	add_theme_stylebox_override("panel", box)


func _tab_strip() -> TabBar:
	if _tabs == null:
		return null
	return _tabs.get_tab_bar()


func _current_page() -> Control:
	if _tabs == null or _tabs.get_tab_count() == 0:
		return null
	return _tabs.get_tab_control(clampi(_tabs.current_tab, 0, _tabs.get_tab_count() - 1))


func _shift_tab(direction: int) -> void:
	var count: int = _tabs.get_tab_count()
	if count == 0:
		return
	for _step: int in range(count):
		_tabs.current_tab = posmod(_tabs.current_tab + direction, count)
		if not _tabs.is_tab_hidden(_tabs.current_tab):
			return


func _first_focusable(node: Node) -> Control:
	if node == null:
		return null
	var control: Control = node as Control
	if control != null:
		if control.focus_mode == Control.FOCUS_NONE or not control.is_visible_in_tree():
			return null
		return control
	for child: Node in node.get_children():
		var found: Control = _first_focusable(child)
		if found != null:
			return found
	return null


func _release_focus() -> void:
	if not is_inside_tree():
		return
	var holder: Control = get_viewport().gui_get_focus_owner()
	if holder == null or not is_ancestor_of(holder):
		return
	holder.release_focus()


func _build_layout() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", ROW_SEPARATION)
	add_child(column)

	column.add_child(_build_header())

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_tabs)
	_tabs.add_theme_stylebox_override("tab_focus", HotkeysTabView.make_focus_box())
	var strip: TabBar = _tab_strip()
	if strip != null:
		strip.focus_mode = Control.FOCUS_ALL
	_build_sound_tab(_tabs)
	_build_graphics_tab(_tabs)
	_build_accessibility_tab(_tabs)
	_build_hotkeys_tab(_tabs)
	_build_controller_tab(_tabs)

	column.add_child(_build_footer())


func _build_header() -> HBoxContainer:
	header = HBoxContainer.new()
	header.add_theme_constant_override("separation", ROW_SEPARATION)
	# The header doubles as the drag handle: it slides the whole window, so a
	# player can push it clear of whatever they are looking at.
	header.mouse_filter = Control.MOUSE_FILTER_STOP
	header.mouse_default_cursor_shape = Control.CURSOR_MOVE
	header.tooltip_text = "Drag to move the settings window"
	header.gui_input.connect(_on_header_gui_input)

	var title := _make_label(TITLE_TEXT, 13, TITLE_COLOR)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	restore_button = Button.new()
	restore_button.text = RESTORE_TEXT
	restore_button.custom_minimum_size = Vector2(0.0, 24.0)
	restore_button.tooltip_text = "Restore Defaults\nPut every page back where it shipped."
	restore_button.pressed.connect(_on_restore_pressed)
	SettingsRowChrome.attach_focus_ring(restore_button)
	header.add_child(restore_button)

	close_button = Button.new()
	close_button.text = "X"
	close_button.custom_minimum_size = Vector2(28.0, 24.0)
	close_button.tooltip_text = "Close\nKeep the changes and close the settings window."
	close_button.pressed.connect(_on_close_pressed)
	SettingsRowChrome.attach_focus_ring(close_button)
	header.add_child(close_button)
	return header


func _build_sound_tab(tabs: TabContainer) -> void:
	var page := _make_tab(tabs, SOUND_TAB_TITLE)
	for bus: String in AudioSettings.ALL_BUSES:
		_build_channel_row(page, bus)

	var switches := HBoxContainer.new()
	switches.add_theme_constant_override("separation", 18)
	page.add_child(switches)

	mute_all_box = _make_check(
		MUTE_ALL_TEXT,
		"Disable All Sound\nSilence every channel without losing the slider positions."
	)
	mute_all_box.toggled.connect(_on_mute_all_toggled)
	switches.add_child(mute_all_box)

	mute_unfocused_box = _make_check(
		MUTE_UNFOCUSED_TEXT,
		"Mute When Unfocused\nSilence the game while another window has focus."
	)
	mute_unfocused_box.toggled.connect(_on_mute_unfocused_toggled)
	switches.add_child(mute_unfocused_box)


# One channel: a caption row carrying the live readout, then the slider and its
# mute button. The readout is the number the reference options screen shows, and
# it is what makes a slider's position legible at a glance.
func _build_channel_row(page: VBoxContainer, bus: String) -> void:
	var block := VBoxContainer.new()
	block.add_theme_constant_override("separation", 2)
	page.add_child(block)

	var caption := HBoxContainer.new()
	block.add_child(caption)

	var title := _make_label(_bus_title(bus), 12, SECTION_COLOR)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.add_child(title)

	var readout := _make_label("0", 12, READOUT_COLOR)
	readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	readout.custom_minimum_size = Vector2(READOUT_WIDTH, 0.0)
	caption.add_child(readout)
	readouts[bus] = readout

	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", ROW_SEPARATION)
	block.add_child(controls)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = float(AudioSettings.PERCENT_MAX)
	slider.step = 1.0
	slider.value = 0.0
	SettingsRowChrome.attach_focus_ring(slider)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(SLIDER_MIN_WIDTH, 0.0)
	slider.tooltip_text = "%s\nDrag to set the %s channel." % [_bus_title(bus), bus]
	slider.value_changed.connect(_on_slider_changed.bind(bus))
	controls.add_child(slider)
	sliders[bus] = slider

	var mute := Button.new()
	mute.toggle_mode = true
	mute.icon = UNMUTE_ICON
	mute.expand_icon = true
	mute.custom_minimum_size = MUTE_BUTTON_SIZE
	mute.tooltip_text = "Mute %s" % bus
	SettingsRowChrome.attach_focus_ring(mute)
	var flat := StyleBoxEmpty.new()
	for state: String in BUTTON_STATES:
		mute.add_theme_stylebox_override(state, flat)
	mute.mouse_entered.connect(func() -> void: mute.self_modulate = ICON_HOVER_TINT)
	mute.mouse_exited.connect(func() -> void: mute.self_modulate = Color.WHITE)
	mute.toggled.connect(_on_mute_toggled.bind(bus))
	controls.add_child(mute)
	mute_buttons[bus] = mute


func _build_graphics_tab(tabs: TabContainer) -> void:
	graphics_view = GraphicsTabView.new()
	graphics_view.settings_changed.connect(_on_graphics_changed)
	tabs.add_child(SettingsRowChrome.wrap_scrollable(graphics_view, GraphicsTabView.TAB_TITLE))


func _build_accessibility_tab(tabs: TabContainer) -> void:
	accessibility_view = AccessibilityTabView.new()
	accessibility_view.settings_changed.connect(_on_accessibility_changed)
	tabs.add_child(SettingsRowChrome.wrap_scrollable(accessibility_view, AccessibilityTabView.TAB_TITLE))


func _build_hotkeys_tab(tabs: TabContainer) -> void:
	hotkeys_view = HotkeysTabView.new()
	hotkeys_view.binding_change_requested.connect(_on_hotkey_bound)
	hotkeys_view.quick_cast_change_requested.connect(_on_hotkey_quick_cast_toggled)
	hotkeys_view.quick_cast_all_requested.connect(_on_hotkey_quick_cast_all)
	hotkeys_view.indicator_change_requested.connect(_on_hotkey_indicator_toggled)
	hotkeys_view.switch_on_press_change_requested.connect(_on_hotkey_switch_on_press_toggled)
	tabs.add_child(SettingsRowChrome.wrap_scrollable(hotkeys_view, HotkeysTabView.TAB_TITLE))


func _build_controller_tab(tabs: TabContainer) -> void:
	controller_view = ControllerTabView.new()
	controller_view.controller_enabled_requested.connect(_on_controller_enabled_toggled)
	controller_view.binding_change_requested.connect(_on_controller_bound)
	controller_view.steam_configurator_requested.connect(_on_steam_configurator_requested)
	tabs.add_child(SettingsRowChrome.wrap_scrollable(controller_view, ControllerTabView.TAB_TITLE))


func _build_footer() -> HBoxContainer:
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.add_theme_constant_override("separation", ROW_SEPARATION)

	apply_button = Button.new()
	apply_button.text = APPLY_TEXT
	apply_button.custom_minimum_size = FOOTER_BUTTON_SIZE
	apply_button.tooltip_text = "Apply\nSave every page and close the settings window."
	apply_button.pressed.connect(_on_apply_pressed)
	SettingsRowChrome.attach_focus_ring(apply_button)
	footer.add_child(apply_button)

	cancel_button = Button.new()
	cancel_button.text = CANCEL_TEXT
	cancel_button.custom_minimum_size = FOOTER_BUTTON_SIZE
	cancel_button.tooltip_text = "Cancel\nPut every page back the way it was when this window opened."
	cancel_button.pressed.connect(_on_cancel_pressed)
	SettingsRowChrome.attach_focus_ring(cancel_button)
	footer.add_child(cancel_button)
	return footer


func _set_page_hidden(title: String, hidden: bool) -> void:
	if _tabs == null:
		return
	for index: int in range(_tabs.get_tab_count()):
		if _tabs.get_tab_title(index) == title:
			_tabs.set_tab_hidden(index, hidden)
			return


func _make_tab(tabs: TabContainer, title: String) -> VBoxContainer:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", ROW_SEPARATION)
	tabs.add_child(SettingsRowChrome.wrap_scrollable(page, title))
	return page


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _make_check(text: String, tooltip: String) -> CheckBox:
	var box := CheckBox.new()
	box.text = text
	box.tooltip_text = tooltip
	SettingsRowChrome.attach_focus_ring(box)
	return box


func _bus_title(bus: String) -> String:
	var raw: Variant = AudioSettings.BUS_TITLES.get(bus)
	if raw is String:
		var title: String = raw
		return title
	return bus


func _slider_for(bus: String) -> HSlider:
	var raw: Variant = sliders.get(bus)
	if raw is HSlider:
		var slider: HSlider = raw
		return slider
	return null


func _mute_button_for(bus: String) -> Button:
	var raw: Variant = mute_buttons.get(bus)
	if raw is Button:
		var button: Button = raw
		return button
	return null


func _apply_volumes(snapshot: Dictionary) -> void:
	var raw: Variant = snapshot.get("volumes")
	if not raw is Dictionary:
		return
	var volumes: Dictionary = raw
	for bus: String in AudioSettings.ALL_BUSES:
		if not volumes.has(bus):
			continue
		var percent: int = _percent_of(volumes.get(bus))
		var slider: HSlider = _slider_for(bus)
		if slider != null:
			slider.value = float(percent)
		_apply_readout(bus, percent)


func _apply_mutes(snapshot: Dictionary) -> void:
	var raw: Variant = snapshot.get("mutes")
	if raw is Dictionary:
		var mutes: Dictionary = raw
		for bus: String in AudioSettings.ALL_BUSES:
			if not mutes.has(bus):
				continue
			var muted: bool = _truthy(mutes.get(bus))
			var button: Button = _mute_button_for(bus)
			if button != null:
				button.button_pressed = muted
			_style_mute_button(bus, muted)
	if mute_all_box != null:
		mute_all_box.button_pressed = _truthy(snapshot.get("mute_all"))
	if mute_unfocused_box != null:
		mute_unfocused_box.button_pressed = _truthy(snapshot.get("mute_when_unfocused"))


func _apply_readout(bus: String, percent: int) -> void:
	var raw: Variant = readouts.get(bus)
	if not raw is Label:
		return
	var label: Label = raw
	label.text = str(percent)


func _style_mute_button(bus: String, muted: bool) -> void:
	var button: Button = _mute_button_for(bus)
	if button == null:
		return
	button.icon = MUTE_ICON if muted else UNMUTE_ICON
	button.tooltip_text = "Unmute %s" % bus if muted else "Mute %s" % bus
	var raw: Variant = readouts.get(bus)
	if raw is Label:
		var readout: Label = raw
		readout.add_theme_color_override("font_color", MUTED_COLOR if muted else READOUT_COLOR)


# Marks the mix as changed and repaints the Apply button, so the outline appears
# the moment the player touches a slider and disappears once they have saved.
func _set_dirty(value: bool) -> void:
	if _dirty == value:
		return
	_dirty = value
	_style_apply_button()


# A thin white outline, drawn on top of whatever the theme already gives the
# button, so Apply reads as "there is something to save" without changing shape.
func _style_apply_button() -> void:
	if apply_button == null:
		return
	for state: String in BUTTON_STATES:
		apply_button.remove_theme_stylebox_override(state)
	if not _dirty:
		return
	for state: String in BUTTON_STATES:
		var base: StyleBox = apply_button.get_theme_stylebox(state)
		var box: StyleBoxFlat = base.duplicate() as StyleBoxFlat
		if box == null:
			continue
		box.border_color = APPLY_OUTLINE_COLOR
		box.set_border_width_all(APPLY_OUTLINE_WIDTH)
		apply_button.add_theme_stylebox_override(state, box)


func _percent_of(raw: Variant) -> int:
	var linear: float = 0.0
	if raw is float:
		var float_value: float = raw
		linear = float_value
	elif raw is int:
		var int_value: int = raw
		linear = float(int_value)
	var scaled: float = clampf(linear, 0.0, 1.0) * float(AudioSettings.PERCENT_MAX)
	return clampi(int(roundf(scaled)), 0, AudioSettings.PERCENT_MAX)


func _truthy(raw: Variant) -> bool:
	if raw is bool:
		var bool_value: bool = raw
		return bool_value
	if raw is int:
		var int_value: int = raw
		return int_value != 0
	if raw is float:
		var float_value: float = raw
		return not is_zero_approx(float_value)
	return false
#endregion


#region Signal Handlers
func _on_slider_changed(value: float, bus: String) -> void:
	if _syncing:
		return
	var percent: int = clampi(int(roundf(value)), 0, AudioSettings.PERCENT_MAX)
	_apply_readout(bus, percent)
	_set_dirty(true)
	volume_changed.emit(bus, float(percent) / float(AudioSettings.PERCENT_MAX))


func _on_mute_toggled(pressed: bool, bus: String) -> void:
	if _syncing:
		return
	_style_mute_button(bus, pressed)
	_set_dirty(true)
	bus_mute_toggled.emit(bus, pressed)


func _on_mute_all_toggled(pressed: bool) -> void:
	if _syncing:
		return
	_set_dirty(true)
	mute_all_toggled.emit(pressed)


func _on_mute_unfocused_toggled(pressed: bool) -> void:
	if _syncing:
		return
	_set_dirty(true)
	mute_unfocused_toggled.emit(pressed)


func _on_restore_pressed() -> void:
	_set_dirty(true)
	restore_defaults_requested.emit()


func _on_apply_pressed() -> void:
	accept()


func _on_cancel_pressed() -> void:
	cancel()


func _on_close_pressed() -> void:
	accept()


func _on_hotkey_bound(action_id: String, keycode: Key) -> void:
	_set_dirty(true)
	hotkey_bound.emit(action_id, keycode)


func _on_hotkey_quick_cast_toggled(action_id: String, enabled: bool) -> void:
	_set_dirty(true)
	hotkey_quick_cast_toggled.emit(action_id, enabled)


func _on_hotkey_quick_cast_all(enabled: bool) -> void:
	_set_dirty(true)
	hotkey_quick_cast_all.emit(enabled)


func _on_hotkey_indicator_toggled(enabled: bool) -> void:
	_set_dirty(true)
	hotkey_indicator_toggled.emit(enabled)


func _on_hotkey_switch_on_press_toggled(enabled: bool) -> void:
	_set_dirty(true)
	hotkey_switch_on_press_toggled.emit(enabled)


func _on_controller_enabled_toggled(enabled: bool) -> void:
	_set_dirty(true)
	controller_enabled_toggled.emit(enabled)


func _on_controller_bound(action_id: String, button: JoyButton) -> void:
	_set_dirty(true)
	controller_bound.emit(action_id, button)


func _on_steam_configurator_requested() -> void:
	steam_configurator_requested.emit()


func _on_graphics_changed(snapshot: Dictionary) -> void:
	_set_dirty(true)
	graphics_changed.emit(snapshot)


func _on_accessibility_changed(snapshot: Dictionary) -> void:
	_set_dirty(true)
	accessibility_changed.emit(snapshot)


# Header drag. Godot keeps routing motion to the control that was pressed while a
# button is held, so the drag keeps working even when the cursor leaves the panel.
func _on_header_gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT:
		_dragging = click.pressed
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and _dragging:
		_move_by(motion.relative)
#endregion
