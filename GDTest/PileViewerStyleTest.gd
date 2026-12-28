class_name PileViewerStyleTest
extends GdUnitTestSuite
## Locks the pile viewer's furniture to its scene and the shared HUD theme: the window panel, the
## three labels and the tab strip are `HudPileViewer*` and `HudOptionsTabs` variations on
## `HudPanelTheme.tres`, and the numbers the grid fit reads come from the scene's own nodes.
##
## Nothing here mounts the battle scene - the popup is instantiated on its own - so a variation, an
## inset or a tab tone cannot drift back into code silently.

const HUD_THEME: Theme = preload("res://Scenes/HUD/HudPanelTheme.tres")
const POPUP_SCENE_PATH: String = "res://Scenes/HUD/PileViewerPopup.tscn"
const TAB_STATES: Array[String] = [
	"tab_selected", "tab_unselected", "tab_hovered", "tab_disabled"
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
## Every surface the viewer draws is square, like `PauseMenuOverlay` and the bag window: the
## viewer cannot read as a guest panel beside them.
func test_every_pile_viewer_surface_is_square() -> void:
	var boxes: Array[StyleBox] = [
		HUD_THEME.get_stylebox("panel", "HudPileViewerPanel"),
		HUD_THEME.get_stylebox("panel", "HudOptionsTabs"),
		HUD_THEME.get_stylebox("tab_selected", "HudOptionsTabs"),
		HUD_THEME.get_stylebox("tab_unselected", "HudOptionsTabs"),
		HUD_THEME.get_stylebox("tab_hovered", "HudOptionsTabs"),
		HUD_THEME.get_stylebox("tab_disabled", "HudOptionsTabs"),
	]
	for box: StyleBox in boxes:
		assert_object(box).is_not_null()
		assert_int(_max_radius(box)).is_equal(0)


## The strip the theme carries is the one the options helper painted: the same five boxes and the
## same side margin, so a surface that moves off the helper keeps its pixels.
func test_the_tabs_variation_matches_the_options_chrome_helper() -> void:
	var helper: TabContainer = auto_free(TabContainer.new())
	HudOptionsChrome.style_tabs(helper, HudOptionsChrome.TAB_PADDING)
	assert_int(HUD_THEME.get_constant("side_margin", "HudOptionsTabs")).is_equal(0)
	assert_int(helper.get_theme_constant("side_margin")).is_equal(
		HUD_THEME.get_constant("side_margin", "HudOptionsTabs")
	)
	var states: Array[String] = ["panel"]
	states.append_array(TAB_STATES)
	for state: String in states:
		var painted: StyleBoxFlat = helper.get_theme_stylebox(state) as StyleBoxFlat
		var themed: StyleBoxFlat = HUD_THEME.get_stylebox(state, "HudOptionsTabs") as StyleBoxFlat
		assert_object(themed).is_not_null()
		assert_bool(_same_box(painted, themed)).override_failure_message(
			"the HudOptionsTabs `%s` box drifted from HudOptionsChrome.style_tabs" % state
		).is_true()


## The window slab still wears the palette tokens the retired `_panel_box` painted, at the border
## width and the 14 px padding the header and the grid sit inside.
func test_the_window_panel_matches_the_panel_tokens() -> void:
	var box: StyleBoxFlat = HUD_THEME.get_stylebox("panel", "HudPileViewerPanel") as StyleBoxFlat
	assert_object(box).is_not_null()
	if box == null:
		return
	assert_bool(box.bg_color.is_equal_approx(UiPalette.PANEL_BG)).is_true()
	assert_bool(box.border_color.is_equal_approx(UiPalette.PANEL_BORDER)).is_true()
	assert_int(box.border_width_left).is_equal(2)
	assert_int(box.border_width_right).is_equal(2)
	assert_int(_max_radius(box)).is_equal(PileViewerPopup.CORNER_RADIUS)
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		assert_float(box.get_content_margin(side)).is_equal_approx(14.0, 0.01)


## The three header labels keep the ink and the sizes the retired `_make_label` calls gave them.
func test_the_labels_keep_their_ink() -> void:
	assert_int(HUD_THEME.get_font_size("font_size", "HudPileViewerTitle")).is_equal(14)
	assert_bool(
		HUD_THEME.get_color("font_color", "HudPileViewerTitle").is_equal_approx(
			UiPalette.TITLE_COLOR
		)
	).is_true()
	assert_int(HUD_THEME.get_font_size("font_size", "HudPileViewerHint")).is_equal(12)
	assert_bool(
		HUD_THEME.get_color("font_color", "HudPileViewerHint").is_equal_approx(
			UiPalette.SECTION_COLOR
		)
	).is_true()
	assert_int(HUD_THEME.get_font_size("font_size", "HudPileViewerSummary")).is_equal(12)
	assert_bool(
		HUD_THEME.get_color("font_color", "HudPileViewerSummary").is_equal_approx(
			UiPalette.READOUT_COLOR
		)
	).is_true()
#endregion


#region Scene furniture
## The viewer's fixed tree is the scene: the backdrop behind the centred panel, the header and
## footer rows around the tab strip, and each page holding its own sort bar, scroll well and
## empty-state label.
func test_the_scene_owns_the_viewer_furniture() -> void:
	var popup: Control = _popup()
	if popup == null:
		return
	assert_object(popup.theme).is_not_null()
	assert_bool(popup.visible).is_false()
	assert_int(popup.mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
	assert_float(popup.anchor_right).is_equal_approx(1.0, 0.001)
	assert_float(popup.anchor_bottom).is_equal_approx(1.0, 0.001)
	assert_array(_child_names(popup)).contains_exactly(["Backdrop", "Center"])
	assert_int(_node(popup, "Center").mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
	assert_array(_child_names_of(popup, "Center")).contains_exactly(["Panel"])
	assert_array(_child_names_of(popup, "Center/Panel/Column")).contains_exactly(
		["Header", "HintLabel", "PileTabs", "SummaryLabel"]
	)
	assert_array(_child_names_of(popup, "Center/Panel/Column/Header")).contains_exactly(
		["TitleLabel", "CloseButton"]
	)
	assert_array(_child_names_of(popup, "Center/Panel/Column/PileTabs")).contains_exactly(
		["DeckPage", "DiscardPage"]
	)
	for page: String in ["DeckPage", "DiscardPage"]:
		var page_path: String = "Center/Panel/Column/PileTabs/" + page
		var stem: String = "Deck" if page == "DeckPage" else "Discard"
		var children: Array[String] = _child_names_of(popup, page_path)
		assert_array(children).contains_exactly(
			[stem + "SortBar", stem + "Scroll", stem + "Empty"]
		)
		var centre: String = page_path + "/" + stem + "Scroll/Pad/Centre"
		assert_array(_child_names_of(popup, centre)).contains_exactly([stem + "Grid"])


## Every node the script binds is a `%Name` in the scene, so a rename cannot silently leave the
## viewer holding a null handle.
func test_every_bound_node_is_a_unique_name() -> void:
	var popup: Control = _popup()
	if popup == null:
		return
	var column: String = "Center/Panel/Column/"
	var tabs: String = column + "PileTabs/"
	for path: String in [
		"Backdrop",
		"Center/Panel",
		column + "Header/TitleLabel",
		column + "Header/CloseButton",
		column + "HintLabel",
		column + "PileTabs",
		column + "SummaryLabel",
		tabs + "DeckPage/DeckSortBar",
		tabs + "DeckPage/DeckScroll",
		tabs + "DeckPage/DeckScroll/Pad/Centre/DeckGrid",
		tabs + "DeckPage/DeckEmpty",
		tabs + "DiscardPage/DiscardSortBar",
		tabs + "DiscardPage/DiscardScroll",
		tabs + "DiscardPage/DiscardScroll/Pad/Centre/DiscardGrid",
		tabs + "DiscardPage/DiscardEmpty",
	]:
		var node: Node = popup.get_node_or_null(path)
		assert_object(node).is_not_null()
		if node == null:
			continue
		assert_bool(node.unique_name_in_owner).is_true()


## The scene wears the shared theme on its panel, its three labels and its tab strip.
func test_the_scene_wears_the_pile_viewer_variations() -> void:
	var popup: Control = _popup()
	if popup == null:
		return
	var column: String = "Center/Panel/Column/"
	var tabs: String = column + "PileTabs/"
	var variations: Dictionary = {
		"Center/Panel": &"HudPileViewerPanel",
		column + "Header/TitleLabel": &"HudPileViewerTitle",
		column + "HintLabel": &"HudPileViewerHint",
		column + "PileTabs": &"HudOptionsTabs",
		column + "SummaryLabel": &"HudPileViewerSummary",
		tabs + "DeckPage/DeckEmpty": &"HudPileViewerHint",
		tabs + "DiscardPage/DiscardEmpty": &"HudPileViewerHint",
	}
	for path: String in variations:
		assert_bool(_node(popup, path).theme_type_variation == variations[path]).is_true()
#endregion


#region Grid fit
## The numbers the grid fit and the pointer handlers read off the scene are the ones the retired
## builders wrote: the separations, the grid metrics, the scroll and empty-state flags, and the
## close button's own size.
func test_the_scene_carries_the_viewer_numbers() -> void:
	var popup: Control = _popup()
	if popup == null:
		return
	var column: String = "Center/Panel/Column"
	var tabs: String = column + "/PileTabs"
	var reach: int = PileViewerPopup.GRID_HOVER_PADDING
	assert_int(_node(popup, column).get_theme_constant("separation")).is_equal(8)
	assert_int(_node(popup, column + "/Header").get_theme_constant("separation")).is_equal(8)
	var tab_strip: TabContainer = _node(popup, tabs) as TabContainer
	if tab_strip == null:
		return
	assert_int(tab_strip.get_theme_font_size("font_size")).is_equal(12)
	for stem: String in ["Deck", "Discard"]:
		var page: String = tabs + "/" + stem + "Page"
		assert_int(_node(popup, page).get_theme_constant("separation")).is_equal(8)
		var bar: Control = _node(popup, page + "/" + stem + "SortBar")
		assert_int(bar.get_theme_constant("separation")).is_equal(6)
		var scroll: ScrollContainer = _node(popup, page + "/" + stem + "Scroll") as ScrollContainer
		if scroll == null:
			return
		assert_int(scroll.horizontal_scroll_mode).is_equal(ScrollContainer.SCROLL_MODE_DISABLED)
		assert_int(scroll.size_flags_vertical).is_equal(Control.SIZE_EXPAND_FILL)
		var pad: Control = _node(popup, page + "/" + stem + "Scroll/Pad")
		for side: String in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
			assert_int(pad.get_theme_constant(side)).is_equal(reach)
		var centre: BoxContainer = _node(
			popup, page + "/" + stem + "Scroll/Pad/Centre"
		) as BoxContainer
		if centre == null:
			return
		assert_int(centre.alignment).is_equal(BoxContainer.ALIGNMENT_CENTER)
		var grid: GridContainer = _node(
			popup, page + "/" + stem + "Scroll/Pad/Centre/" + stem + "Grid"
		) as GridContainer
		if grid == null:
			return
		assert_int(grid.columns).is_equal(6)
		assert_int(grid.get_theme_constant("h_separation")).is_equal(reach)
		assert_int(grid.get_theme_constant("v_separation")).is_equal(reach)
		assert_int(grid.mouse_filter).is_equal(Control.MOUSE_FILTER_PASS)
		var empty: Label = _node(popup, page + "/" + stem + "Empty") as Label
		if empty == null:
			return
		assert_bool(empty.visible).is_false()
		assert_int(empty.horizontal_alignment).is_equal(HORIZONTAL_ALIGNMENT_CENTER)
		assert_int(empty.vertical_alignment).is_equal(VERTICAL_ALIGNMENT_CENTER)
		assert_int(empty.size_flags_horizontal).is_equal(Control.SIZE_EXPAND_FILL)
		assert_int(empty.size_flags_vertical).is_equal(Control.SIZE_EXPAND_FILL)
	var backdrop: ColorRect = _node(popup, "Backdrop") as ColorRect
	if backdrop == null:
		return
	assert_float(backdrop.color.a).is_equal_approx(0.55, 0.01)
	assert_int(backdrop.mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
	var close: Button = _node(popup, column + "/Header/CloseButton") as Button
	if close == null:
		return
	assert_bool(close.custom_minimum_size.is_equal_approx(Vector2(28.0, 24.0))).is_true()
	assert_str(close.text).is_equal("X")
	assert_int(close.focus_mode).is_equal(Control.FOCUS_ALL)
	var hint: Label = _node(popup, column + "/HintLabel") as Label
	if hint == null:
		return
	assert_int(hint.autowrap_mode).is_equal(TextServer.AUTOWRAP_WORD_SMART)
#endregion



