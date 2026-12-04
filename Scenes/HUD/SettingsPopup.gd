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
## Six pages so far. General opens the window: it renders the language record and the words
## each script draws (Scenes/HUD/GeneralTabView.gd); Sound renders the mixer; Graphics
## renders the display record (Scenes/HUD/GraphicsTabView.gd); Accessibility renders the
## colour-blind and comfort record (Scenes/HUD/AccessibilityTabView.gd); Hotkeys renders
## the keyboard bindings (Scenes/HUD/HotkeysTabView.gd) and asks for a rebind the same
## way, so Cancel puts every new key back too; Controller renders the gamepad bindings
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
## The ring waits for the first key or pad press. Godot focuses nothing when a Control
## becomes visible, so `open_with()` puts the keyboard on the strip itself - but a window
## opened with a mouse should not be greeted by an outline around a tab the pointer already
## points at, so the ring is attached the moment the strip is navigated from a key or a pad
## and never before.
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
## The General page's language selector changed. `locale` is a locale id from
## LanguageSettings.ALL_LOCALES.
signal language_changed(locale: String)
## The General page's Battle Speed gauge moved. `speed` is one of
## GameplaySettings.SPEEDS.
signal battle_speed_changed(speed: float)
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
## Tall enough for the tallest page's fold - the Hotkeys page's card bolts - after the
## interface moved to a face whose line box is taller than the engine's own. It grew from
## 520 for 16 px of headroom rather than by shrinking the page, because a translated page
## needs that room too.
const PANEL_HEIGHT: float = 536.0
## Screen space the panel keeps clear on every edge when the screen is smaller than it is.
const VIEWPORT_MARGIN: float = 16.0
const PADDING: int = 12
## Square corners (0 px): the panel and the hover tooltip slabs are one flat surface.
const CORNER_RADIUS: int = 0
## Accent border width, shared with the debug palette and the hover tooltip slab.
const BORDER_WIDTH: int = 2
const ROW_SEPARATION: int = 8
const FOOTER_BUTTON_SIZE: Vector2 = Vector2(110.0, 30.0)
## The canvas layer a page's dropdown list is drawn on. Above this window (25) so a list is never
## cut off by the page that holds it, and below the result cutscene (30) and the consent gate (35),
## because a list must never cover the two surfaces that own the screen.
const DROPDOWN_LAYER: int = 27
## The thin outline the Apply button wears while the mix has unsaved changes.
const APPLY_OUTLINE_WIDTH: int = 1
const APPLY_OUTLINE_COLOR: Color = Color(1.0, 1.0, 1.0, 0.9)
const BUTTON_STATES: Array[String] = ["normal", "hover", "pressed", "disabled"]

## Palette lifted from the debug palette, so the two panels are provably one chrome.
const PANEL_BG: Color = DebugMenuPopup.PANEL_BG
const PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER
const TITLE_COLOR: Color = DebugMenuPopup.TITLE_COLOR

const TITLE_TEXT: String = "≡ SETTINGS"
const RESTORE_TEXT: String = "Restore Defaults"
const APPLY_TEXT: String = "Apply"
const CANCEL_TEXT: String = "Cancel"
#endregion

#region Public Variables
## The four header/footer buttons.
var apply_button: Button
var cancel_button: Button
var restore_button: Button
var close_button: Button
## The header bar, which doubles as the drag handle: exposed so tooling can move the window
## with a real pointer drag instead of poking its offsets.
var header: HBoxContainer
## The General page, exposed so a test can open the real selector and read the sample
## words back.
var general_view: GeneralTabView
## The Sound page, exposed so a test can drive a real slider, click a real mute button or
## read a readout back.
var sound_view: SoundTabView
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
var _dropdown_layer: CanvasLayer
var _dropdown_host: Control
var _column: VBoxContainer
# True once the player has changed something, so the Apply button wears its
# outline. Cleared when the window opens and when Apply is pressed.
var _dirty: bool = false
# True once the strip has been navigated from a key or a pad, which is the only thing the
# ring above it is there to say.
var _tab_ring: bool = false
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
	_build_dropdown_host()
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
	if _is_navigation_event(event):
		_attach_tab_ring()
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
	if sound_view == null:
		return
	sound_view.refresh(snapshot)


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


## Pushes a GraphicsSettings, the size of every attached monitor and the index of the primary
## one into the Graphics page without emitting any change signal.
##
## `primary_screen` is the monitor the OS calls primary: the page names it, and picking that
## row records "primary" rather than the number the desktop happens to enumerate it as.
## `embedded` says the game runs inside the editor's embedded window, where the engine refuses
## every window call, and `msaa_supported` says whether the renderer can anti-alias 2D at all.
func refresh_graphics(
	settings: GraphicsSettings, monitors: Array[Vector2i], primary_screen: int = 0,
	embedded: bool = false, msaa_supported: bool = true
) -> void:
	if graphics_view == null:
		return
	graphics_view.refresh(settings, monitors, primary_screen, embedded, msaa_supported)


## Pushes an AccessibilitySettings into the Accessibility page without emitting any
## change signal.
func refresh_accessibility(settings: AccessibilitySettings) -> void:
	if accessibility_view == null:
		return
	accessibility_view.refresh(settings)


## Pushes a LanguageSettings into the General page without emitting any change signal.
func refresh_general(settings: LanguageSettings) -> void:
	if general_view == null:
		return
	general_view.refresh(settings)


## Pushes a GameplaySettings into the General page's Gameplay group without emitting any
## change signal.
func refresh_gameplay(settings: GameplaySettings) -> void:
	if general_view == null:
		return
	general_view.refresh_gameplay(settings)


## Shows or hides the General page's Gameplay group. The page's two halves ship behind
## their own staged flags, so one can be off while the other is on.
func set_gameplay_group_visible(is_visible: bool) -> void:
	if general_view == null:
		return
	general_view.set_gameplay_visible(is_visible)


## Shows or hides the General page's language half.
func set_language_group_visible(is_visible: bool) -> void:
	if general_view == null:
		return
	general_view.set_language_visible(is_visible)


## Hides or shows the Graphics and Accessibility pages. A staged flag that is off for
## this run leaves the options window exactly as it shipped, without the two new pages.
func set_display_pages_visible(is_visible: bool) -> void:
	_set_page_hidden(GraphicsTabView.TAB_TITLE, not is_visible)
	_set_page_hidden(AccessibilityTabView.TAB_TITLE, not is_visible)


## Hides or shows the General page. A staged flag that is off for this run leaves the
## options window reading as it shipped, and the window moves off a hidden page so the
## strip never opens on a tab nobody can see.
func set_general_tab_visible(is_visible: bool) -> void:
	_set_page_hidden(GeneralTabView.TAB_TITLE, not is_visible)
	if is_visible or _tabs == null:
		return
	if _tabs.get_tab_count() == 0 or not _tabs.is_tab_hidden(_tabs.current_tab):
		return
	_tabs.current_tab = _first_visible_tab()


## Shows the window with a snapshot of the current mix. Nothing has been changed
## yet, so the Apply button starts without its outline.
##
## The window is fitted to the screen and to its own content here, so a page whose
## translated labels are longer than the English ones widens the window instead of
## clipping the footer: Apply and Cancel are the only way out of it.
func open_with(snapshot: Dictionary) -> void:
	refresh(snapshot)
	_set_dirty(false)
	_fit_to_viewport()
	visible = true
	opened.emit()
	_focus_and_settle.call_deferred()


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
	var wanted: Vector2 = Vector2(maxf(PANEL_WIDTH, _content_width()), PANEL_HEIGHT)
	var target := Vector2(
		minf(wanted.x, maxf(0.0, screen.x - VIEWPORT_MARGIN * 2.0)),
		minf(wanted.y, maxf(0.0, screen.y - VIEWPORT_MARGIN * 2.0))
	)
	if not target.is_equal_approx(custom_minimum_size):
		custom_minimum_size = target
		_seat_centered()
	_move_by(Vector2.ZERO, target)
	_settle_on_screen.call_deferred()


func _content_width() -> float:
	if _column == null:
		return PANEL_WIDTH
	var inset: float = float((PADDING + BORDER_WIDTH) * 2)
	return _column.get_combined_minimum_size().x + inset


# The page's rows decide the panel's real size, not `_fit_to_viewport()`, so the clamp runs again
# once layout has settled - the only moment that rect is real.
func _settle_on_screen() -> void:
	if not visible or not is_inside_tree():
		return
	_move_by(Vector2.ZERO)


func _focus_and_settle() -> void:
	focus_first_control()
	_settle_on_screen()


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


# Built here, not by the widgets: the pages sit in a ScrollContainer that clips, so a list opened
# near the bottom of the Graphics page would be cut in half. A CanvasLayer is not a Control.
func _build_dropdown_host() -> void:
	_dropdown_layer = CanvasLayer.new()
	_dropdown_layer.name = "SettingsDropdownLayer"
	_dropdown_layer.layer = DROPDOWN_LAYER
	add_child(_dropdown_layer)
	_dropdown_host = Control.new()
	_dropdown_host.name = "SettingsDropdownHost"
	_dropdown_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dropdown_layer.add_child(_dropdown_host)
	_dropdown_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _tabs == null:
		return
	for node: Node in _tabs.find_children("*", "CanvasDropdown", true, false):
		var dropdown: CanvasDropdown = node as CanvasDropdown
		if dropdown != null:
			dropdown.attach_host(_dropdown_host)


func _tab_strip() -> TabBar:
	if _tabs == null:
		return null
	return _tabs.get_tab_bar()


# A pointer already shows where the next press lands; the ring only adds to a key or a pad.
func _is_navigation_event(event: InputEvent) -> bool:
	var key: InputEventKey = event as InputEventKey
	if key != null:
		return key.pressed and not key.echo
	return event is InputEventJoypadButton or event is InputEventJoypadMotion


func _attach_tab_ring() -> void:
	if _tab_ring:
		return
	_tab_ring = true
	_tabs.add_theme_stylebox_override("tab_focus", HotkeysTabView.make_focus_box())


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


func _first_visible_tab() -> int:
	for index: int in range(_tabs.get_tab_count()):
		if not _tabs.is_tab_hidden(index):
			return index
	return 0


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
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", ROW_SEPARATION)
	add_child(_column)

	_column.add_child(_build_header())

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_column.add_child(_tabs)
	HudOptionsChrome.style_tabs(_tabs)
	# Never the engine's own focus box: it boxes the tab the window opens on, before the
	# player has chosen anything.
	_tabs.add_theme_stylebox_override("tab_focus", StyleBoxEmpty.new())
	var strip: TabBar = _tab_strip()
	if strip != null:
		strip.focus_mode = Control.FOCUS_ALL
	_build_general_tab(_tabs)
	_build_sound_tab(_tabs)
	_build_graphics_tab(_tabs)
	_build_accessibility_tab(_tabs)
	_build_hotkeys_tab(_tabs)
	_build_controller_tab(_tabs)

	_column.add_child(_build_footer())


func _build_header() -> HBoxContainer:
	header = HBoxContainer.new()
	header.add_theme_constant_override("separation", ROW_SEPARATION)
	# The header doubles as the drag handle: it slides the whole window, so a
	# player can push it clear of whatever they are looking at.
	header.mouse_filter = Control.MOUSE_FILTER_STOP
	header.mouse_default_cursor_shape = Control.CURSOR_MOVE
	header.tooltip_text = "Drag to move the settings window"
	header.gui_input.connect(_on_header_gui_input)

	var title := Label.new()
	title.text = TITLE_TEXT
	title.add_theme_font_size_override("font_size", 13)
	title.add_theme_color_override("font_color", TITLE_COLOR)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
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


func _build_general_tab(tabs: TabContainer) -> void:
	general_view = GeneralTabView.new()
	general_view.language_changed.connect(_on_language_changed)
	general_view.battle_speed_changed.connect(_on_battle_speed_changed)
	tabs.add_child(SettingsRowChrome.wrap_scrollable(general_view, GeneralTabView.TAB_TITLE))


func _build_sound_tab(tabs: TabContainer) -> void:
	sound_view = SoundTabView.new()
	sound_view.volume_changed.connect(_on_sound_volume_changed)
	sound_view.bus_mute_toggled.connect(_on_sound_mute_toggled)
	sound_view.mute_all_toggled.connect(_on_sound_mute_all_toggled)
	sound_view.mute_unfocused_toggled.connect(_on_sound_mute_unfocused_toggled)
	tabs.add_child(SettingsRowChrome.wrap_scrollable(sound_view, SoundTabView.TAB_TITLE))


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


func _set_dirty(value: bool) -> void:
	if _dirty == value:
		return
	_dirty = value
	_style_apply_button()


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
func _on_sound_volume_changed(bus: String, linear: float) -> void:
	_set_dirty(true)
	volume_changed.emit(bus, linear)


func _on_sound_mute_toggled(bus: String, muted: bool) -> void:
	_set_dirty(true)
	bus_mute_toggled.emit(bus, muted)


func _on_sound_mute_all_toggled(muted: bool) -> void:
	_set_dirty(true)
	mute_all_toggled.emit(muted)


func _on_sound_mute_unfocused_toggled(muted: bool) -> void:
	_set_dirty(true)
	mute_unfocused_toggled.emit(muted)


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


func _on_language_changed(locale: String) -> void:
	_set_dirty(true)
	language_changed.emit(locale)


func _on_battle_speed_changed(speed: float) -> void:
	_set_dirty(true)
	battle_speed_changed.emit(speed)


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
