class_name SettingsPopupStyleTest
extends GdUnitTestSuite
## Locks the options window's shell to its scene and the shared HUD theme: the panel, the title,
## the tab strip and the four buttons are `HudSettings*` and `HudOptionsTabs` variations on
## `HudPanelTheme.tres`, and the numbers the window fit and the drag read come from the scene's
## own nodes.
##
## Nothing here mounts the battle scene - the popup is instantiated on its own - so a variation,
## an inset or a button tone cannot drift back into code silently.

const HUD_THEME: Theme = preload("res://Scenes/HUD/HudPanelTheme.tres")
const POPUP_SCENE_PATH: String = "res://Scenes/HUD/SettingsPopup.tscn"
const TAB_STATES: Array[String] = [
	"tab_selected", "tab_unselected", "tab_hovered", "tab_disabled"
]
const PAGE_TITLES: Array[String] = [
	"General", "Sound", "Graphics", "Accessibility", "Hotkeys", "Controller"
]


#region Helpers
func _max_radius(box: StyleBox) -> int:
	var flat: StyleBoxFlat = box as StyleBoxFlat
	if flat == null:
		return 0
	return maxi(
		maxi(flat.corner_radius_top_left, flat.corner_radius_top_right),
		maxi(flat.corner_radius_bottom_left, flat.corner_radius_bottom_right)
	)


func _popup() -> Control:
	var packed: PackedScene = load(POPUP_SCENE_PATH) as PackedScene
	if packed == null:
		return null
	var popup: Control = auto_free(packed.instantiate())
	assert_object(popup).is_not_null()
	return popup


func _child_names(node: Node) -> Array[String]:
	var names: Array[String] = []
	for child: Node in node.get_children():
		names.append(String(child.name))
	return names


func _child_names_of(popup: Control, path: String) -> Array[String]:
	var node: Node = popup.get_node_or_null(path)
	assert_object(node).is_not_null()
	if node == null:
		return []
	return _child_names(node)


func _node(popup: Control, path: String) -> Control:
	var found: Control = popup.get_node_or_null(path) as Control
	assert_object(found).is_not_null()
	return found


func _same_box(a: StyleBoxFlat, b: StyleBoxFlat) -> bool:
	if a == null or b == null:
		return false
	if not a.bg_color.is_equal_approx(b.bg_color):
		return false
	if not a.border_color.is_equal_approx(b.border_color):
		return false
	if a.border_width_left != b.border_width_left or a.border_width_top != b.border_width_top:
		return false
	if a.border_width_right != b.border_width_right or a.border_width_bottom != b.border_width_bottom:
		return false
	if _max_radius(a) != _max_radius(b):
		return false
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		if not is_equal_approx(a.get_content_margin(side), b.get_content_margin(side)):
			return false
	return true
#endregion

#region Theme variations
## Every surface the window draws is square, like the pause menu and the bag window: the
## options window cannot read as a guest panel beside them.
func test_every_settings_surface_is_square() -> void:
	var boxes: Array[StyleBox] = [
		HUD_THEME.get_stylebox("panel", "HudSettingsPanel"),
		HUD_THEME.get_stylebox("panel", "HudOptionsTabs"),
		HUD_THEME.get_stylebox("tab_selected", "HudOptionsTabs"),
		HUD_THEME.get_stylebox("tab_unselected", "HudOptionsTabs"),
		HUD_THEME.get_stylebox("tab_hovered", "HudOptionsTabs"),
		HUD_THEME.get_stylebox("tab_disabled", "HudOptionsTabs"),
	]
	for box: StyleBox in boxes:
		assert_object(box).is_not_null()
		assert_int(_max_radius(box)).is_equal(0)


## The button focus ring the window used to attach in code is the theme's now, box for box; the
## variation carries nothing else, so the engine's own Button boxes still draw behind it.
func test_the_button_focus_box_matches_the_window_focus_ring() -> void:
	var themed: StyleBoxFlat = HUD_THEME.get_stylebox("focus", "HudSettingsButton") as StyleBoxFlat
	assert_object(themed).is_not_null()
	if themed == null:
		return
	assert_bool(_same_box(HotkeysTabView.make_focus_box(), themed)).override_failure_message(
		"the HudSettingsButton focus box drifted from HotkeysTabView.make_focus_box"
	).is_true()
	assert_bool(themed.draw_center).is_false()
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		assert_float(themed.get_expand_margin(side)).is_equal_approx(1.0, 0.001)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		assert_bool(HUD_THEME.has_stylebox(state, "HudSettingsButton")).override_failure_message(
			"HudSettingsButton must not restyle the engine's `%s` button box" % state
		).is_false()


## The panel slab wears the palette tokens the retired `_apply_chrome` painted, at the 12 px
## padding the header and the pages sit inside.
func test_the_panel_matches_the_panel_tokens() -> void:
	var box: StyleBoxFlat = HUD_THEME.get_stylebox("panel", "HudSettingsPanel") as StyleBoxFlat
	assert_object(box).is_not_null()
	if box == null:
		return
	assert_bool(box.bg_color.is_equal_approx(UiPalette.PANEL_BG)).is_true()
	assert_bool(box.border_color.is_equal_approx(UiPalette.PANEL_BORDER)).is_true()
	var border: int = SettingsPopup.BORDER_WIDTH
	var padding: float = SettingsPopup.PADDING
	assert_int(box.border_width_left).is_equal(border)
	assert_int(box.border_width_top).is_equal(border)
	assert_int(box.border_width_right).is_equal(border)
	assert_int(box.border_width_bottom).is_equal(border)
	assert_int(_max_radius(box)).is_equal(0)
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		assert_float(box.get_content_margin(side)).is_equal_approx(padding, 0.01)


## The title keeps the ink and the size the retired `_build_header` gave it.
func test_the_title_keeps_its_ink() -> void:
	assert_int(HUD_THEME.get_font_size("font_size", "HudSettingsTitle")).is_equal(13)
	assert_bool(
		HUD_THEME.get_color("font_color", "HudSettingsTitle").is_equal_approx(
			UiPalette.TITLE_COLOR
		)
	).is_true()
#endregion

#region Scene furniture
## The window's fixed tree is the scene: the panel holds the header, the tab strip and the footer,
## the strip's six pages are named for their tabs, and the dropdown layer hangs off the window.
func test_the_scene_owns_the_window_shell() -> void:
	var popup: Control = _popup()
	if popup == null:
		return
	assert_bool(popup is SettingsPopup).is_true()
	assert_object(popup.theme).is_not_null()
	assert_bool(popup.visible).is_false()
	assert_int(popup.mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
	var half_width: float = SettingsPopup.PANEL_WIDTH * 0.5
	var half_height: float = SettingsPopup.PANEL_HEIGHT * 0.5
	var shipped_size := Vector2(half_width * 2.0, half_height * 2.0)
	assert_bool(popup.custom_minimum_size.is_equal_approx(shipped_size)).is_true()
	assert_float(popup.anchor_left).is_equal_approx(0.5, 0.001)
	assert_float(popup.anchor_top).is_equal_approx(0.5, 0.001)
	assert_float(popup.offset_left).is_equal_approx(-half_width, 0.001)
	assert_float(popup.offset_bottom).is_equal_approx(half_height, 0.001)
	assert_array(_child_names(popup)).contains_exactly(["Column", "DropdownLayer"])
	assert_array(_child_names_of(popup, "Column")).contains_exactly(["Header", "Tabs", "Footer"])
	assert_array(_child_names_of(popup, "Column/Header")).contains_exactly(
		["TitleLabel", "RestoreButton", "CloseButton"]
	)
	assert_array(_child_names_of(popup, "Column/Tabs")).contains_exactly(PAGE_TITLES)
	assert_array(_child_names_of(popup, "Column/Footer")).contains_exactly(
		["ApplyButton", "CancelButton"]
	)
	assert_array(_child_names_of(popup, "DropdownLayer")).contains_exactly(["DropdownHost"])


## Every node the script binds is a `%Name` in the scene, so a rename cannot silently leave the
## window holding a null handle.
func test_every_bound_node_is_a_unique_name() -> void:
	var popup: Control = _popup()
	if popup == null:
		return
	var paths: Array[String] = [
		"Column",
		"Column/Header",
		"Column/Header/TitleLabel",
		"Column/Header/RestoreButton",
		"Column/Header/CloseButton",
		"Column/Tabs",
		"Column/Footer/ApplyButton",
		"Column/Footer/CancelButton",
		"DropdownLayer/DropdownHost",
	]
	for title: String in PAGE_TITLES:
		paths.append("Column/Tabs/" + title)
	for path: String in paths:
		var node: Node = popup.get_node_or_null(path)
		assert_object(node).is_not_null()
		if node == null:
			continue
		assert_bool(node.unique_name_in_owner).override_failure_message(
			"`%s` must be a unique name for the script to bind it" % path
		).is_true()


## The scene wears the shared theme on its panel, its title, its tab strip and its four buttons.
func test_the_scene_wears_the_settings_variations() -> void:
	var popup: Control = _popup()
	if popup == null:
		return
	var variations: Dictionary = {
		".": &"HudSettingsPanel",
		"Column/Header/TitleLabel": &"HudSettingsTitle",
		"Column/Tabs": &"HudOptionsTabs",
		"Column/Header/RestoreButton": &"HudSettingsButton",
		"Column/Header/CloseButton": &"HudSettingsButton",
		"Column/Footer/ApplyButton": &"HudSettingsButton",
		"Column/Footer/CancelButton": &"HudSettingsButton",
	}
	for path: String in variations:
		var control: Control = popup if path == "." else _node(popup, path)
		assert_bool(control.theme_type_variation == variations[path]).override_failure_message(
			"`%s` wears `%s`, wanted `%s`" % [path, control.theme_type_variation, variations[path]]
		).is_true()
#endregion

#region Scene numbers
## The numbers the window fit, the tab navigation and the drag read off the scene are the ones
## the retired builders wrote: the separations, the scroll flags, the button sizes and the
## dropdown band.
func test_the_scene_carries_the_window_numbers() -> void:
	var popup: Control = _popup()
	if popup == null:
		return
	var column: String = "Column"
	var tabs_path: String = column + "/Tabs"
	var header_path: String = column + "/Header"
	var footer_path: String = column + "/Footer"
	assert_int(_node(popup, column).get_theme_constant("separation")).is_equal(8)
	assert_int(_node(popup, header_path).get_theme_constant("separation")).is_equal(8)
	assert_int(_node(popup, footer_path).get_theme_constant("separation")).is_equal(8)
	var footer: BoxContainer = _node(popup, footer_path) as BoxContainer
	if footer == null:
		return
	assert_int(footer.alignment).is_equal(BoxContainer.ALIGNMENT_END)
	var tabs: TabContainer = _node(popup, tabs_path) as TabContainer
	if tabs == null:
		return
	assert_int(tabs.size_flags_vertical).is_equal(Control.SIZE_EXPAND_FILL)
	assert_bool(tabs.get_theme_stylebox("tab_focus") is StyleBoxEmpty).is_true()
	for title: String in PAGE_TITLES:
		var page: ScrollContainer = _node(popup, tabs_path + "/" + title) as ScrollContainer
		if page == null:
			return
		assert_int(page.horizontal_scroll_mode).is_equal(ScrollContainer.SCROLL_MODE_DISABLED)
		assert_bool(page.follow_focus).is_true()
		assert_int(page.size_flags_horizontal).is_equal(Control.SIZE_EXPAND_FILL)
		assert_int(page.size_flags_vertical).is_equal(Control.SIZE_EXPAND_FILL)
	var header: Control = _node(popup, header_path)
	assert_int(header.mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
	assert_int(header.mouse_default_cursor_shape).is_equal(Control.CURSOR_MOVE)
	assert_str(header.tooltip_text).is_equal("Drag to move the settings window")
	var title_label: Label = _node(popup, header_path + "/TitleLabel") as Label
	if title_label == null:
		return
	assert_str(title_label.text).is_equal("≡ SETTINGS")
	assert_int(title_label.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
	assert_int(title_label.size_flags_horizontal).is_equal(Control.SIZE_EXPAND_FILL)
	var buttons: Array = [
		[header_path + "/RestoreButton", "Restore Defaults", Vector2(0.0, 24.0)],
		[header_path + "/CloseButton", "X", Vector2(28.0, 24.0)],
		[footer_path + "/ApplyButton", "Apply", Vector2(110.0, 30.0)],
		[footer_path + "/CancelButton", "Cancel", Vector2(110.0, 30.0)],
	]
	for entry: Array in buttons:
		var button: Button = _node(popup, str(entry[0])) as Button
		if button == null:
			return
		var wanted_size: Vector2 = entry[2]
		assert_str(button.text).is_equal(str(entry[1]))
		assert_bool(button.custom_minimum_size.is_equal_approx(wanted_size)).is_true()
		assert_bool(button.tooltip_text.contains("\n")).is_true()
	var layer: CanvasLayer = popup.get_node_or_null("DropdownLayer") as CanvasLayer
	assert_object(layer).is_not_null()
	if layer == null:
		return
	assert_int(layer.layer).is_equal(UiLayers.SETTINGS_DROPDOWN)
	var host: Control = _node(popup, "DropdownLayer/DropdownHost")
	assert_int(host.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
	assert_float(host.anchor_right).is_equal_approx(1.0, 0.001)
	assert_float(host.anchor_bottom).is_equal_approx(1.0, 0.001)
#endregion



