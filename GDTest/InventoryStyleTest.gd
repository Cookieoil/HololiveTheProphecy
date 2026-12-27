class_name InventoryStyleTest
extends GdUnitTestSuite
## Locks the bag window's furniture to its scene and the shared HUD theme: the window panel, the grid
## well and the two heading bands are `HudInventory*` variations on `HudPanelTheme.tres`, and the
## numbers the screen fit reads come from the scene's own nodes.
##
## Nothing here mounts the battle scene - the popup is instantiated on its own - so a variation, an
## inset or a band tone cannot drift back into code silently.

const HUD_THEME: Theme = preload("res://Scenes/HUD/HudPanelTheme.tres")
const POPUP_SCENE_PATH: String = "res://Scenes/HUD/InventoryPopup.tscn"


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
## Every surface the window draws is square, like `PauseMenuOverlay` and the unit frame: the bag
## cannot read as a guest panel beside them.
func test_every_inventory_surface_is_square() -> void:
	var boxes: Array[StyleBox] = [
		HUD_THEME.get_stylebox("panel", "HudInventoryPanel"),
		HUD_THEME.get_stylebox("panel", "HudInventoryWell"),
		HUD_THEME.get_stylebox("panel", "HudInventoryBand"),
	]
	for box: StyleBox in boxes:
		assert_object(box).is_not_null()
		assert_int(_max_radius(box)).is_equal(0)


## The window's own slab still wears the palette token the retired `InventoryChrome.panel_box`
## painted, at the border width the screen fit reserves for the frame.
func test_the_window_panel_matches_the_panel_tokens() -> void:
	var box: StyleBoxFlat = HUD_THEME.get_stylebox(
		"panel", "HudInventoryPanel"
	) as StyleBoxFlat
	assert_object(box).is_not_null()
	if box == null:
		return
	assert_bool(box.bg_color.is_equal_approx(UiPalette.PANEL_BG)).is_true()
	assert_bool(box.border_color.is_equal_approx(UiPalette.PANEL_BORDER)).is_true()
	assert_int(box.border_width_left).is_equal(InventoryScreenFit.BORDER_WIDTH)
	assert_int(box.border_width_right).is_equal(InventoryScreenFit.BORDER_WIDTH)
	assert_int(_max_radius(box)).is_equal(InventoryScreenFit.CORNER_RADIUS)


## The grid well still paints what `InventoryChrome.well_box` painted with the padding the grid
## carries, so its cells keep the size the screen fit measured for them.
func test_the_grid_well_matches_the_chrome_well_factory() -> void:
	var box: StyleBoxFlat = HUD_THEME.get_stylebox("panel", "HudInventoryWell") as StyleBoxFlat
	assert_bool(
		_same_box(
			box,
			InventoryChrome.well_box(
				InventoryScreenFit.GRID_PAD, InventoryScreenFit.CORNER_RADIUS, 1
			)
		)
	).is_true()


## The heading bands keep their fill, their bottom rule and their insets; the band's label keeps the
## 13 px band ink.
func test_the_heading_bands_keep_their_tones() -> void:
	var box: StyleBoxFlat = HUD_THEME.get_stylebox("panel", "HudInventoryBand") as StyleBoxFlat
	assert_object(box).is_not_null()
	if box == null:
		return
	assert_bool(box.bg_color.is_equal_approx(Color(0.13, 0.19, 0.26, 1.0))).is_true()
	assert_bool(box.border_color.is_equal_approx(UiPalette.KEYCAP_BORDER)).is_true()
	assert_int(box.border_width_bottom).is_equal(2)
	assert_int(box.border_width_top).is_equal(0)
	assert_float(box.content_margin_left).is_equal_approx(6.0, 0.01)
	assert_float(box.content_margin_top).is_equal_approx(2.0, 0.01)
	assert_int(HUD_THEME.get_font_size("font_size", "HudInventoryBandLabel")).is_equal(13)
	assert_bool(
		HUD_THEME.get_color("font_color", "HudInventoryBandLabel").is_equal_approx(
			Color(0.74, 0.86, 0.97)
		)
	).is_true()


## The three header labels keep the ink and the sizes `InventoryItemVisuals.label` gave them.
func test_the_header_labels_keep_their_ink() -> void:
	assert_int(HUD_THEME.get_font_size("font_size", "HudInventoryTitle")).is_equal(14)
	assert_bool(
		HUD_THEME.get_color("font_color", "HudInventoryTitle").is_equal_approx(
			UiPalette.TITLE_COLOR
		)
	).is_true()
	assert_int(HUD_THEME.get_font_size("font_size", "HudInventoryHint")).is_equal(12)
	assert_int(HUD_THEME.get_font_size("font_size", "HudInventoryCells")).is_equal(10)
	for variation: String in ["HudInventoryHint", "HudInventoryCells"]:
		assert_bool(
			HUD_THEME.get_color("font_color", variation).is_equal_approx(
				UiPalette.SECTION_COLOR
			)
		).is_true()
#endregion


#region Scene furniture
## The window's fixed tree is the scene: the backdrop behind the centred panel, the held piece on
## top of both, and the header and body columns the script reads back through `%Name`.
func test_the_scene_owns_the_window_furniture() -> void:
	var popup: Control = _popup()
	if popup == null:
		return
	assert_object(popup.theme).is_not_null()
	assert_bool(popup.visible).is_false()
	assert_int(popup.mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
	assert_float(popup.anchor_right).is_equal_approx(1.0, 0.001)
	assert_float(popup.anchor_bottom).is_equal_approx(1.0, 0.001)
	assert_array(_child_names(popup)).contains_exactly(["Backdrop", "Center", "HeldPreview"])
	assert_int(_node(popup, "Center").mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
	assert_array(_child_names_of(popup, "Center")).contains_exactly(["Panel"])
	assert_array(_child_names_of(popup, "Center/Panel/Margin/Column")).contains_exactly(
		["Header", "Body"]
	)
	assert_array(_child_names_of(popup, "Center/Panel/Margin/Column/Header")).contains_exactly(
		["Titles", "CloseButton"]
	)
	var titles: String = "Center/Panel/Margin/Column/Header/Titles"
	assert_array(_child_names_of(popup, titles)).contains_exactly(["TitleRow", "Hint"])
	assert_array(_child_names_of(popup, titles + "/TitleRow")).contains_exactly(["Title", "Cells"])
	assert_array(_child_names_of(popup, "Center/Panel/Margin/Column/Body")).contains_exactly(
		["MainColumn", "Scrim", "Sidebar"]
	)


## Every node the script binds is a `%Name` in the scene, so a rename cannot silently leave the
## window holding a null handle.
func test_every_bound_node_is_a_unique_name() -> void:
	var popup: Control = _popup()
	if popup == null:
		return
	var body: String = "Center/Panel/Margin/Column/Body"
	var top: String = body + "/MainColumn/TopRow"
	var bag: String = top + "/BagColumn"
	for path: String in [
		"Backdrop",
		"Center/Panel",
		body,
		body + "/MainColumn",
		bag,
		bag + "/GridBand",
		bag + "/GridBand/GridBandRow/GridBandLabel",
		bag + "/GridBand/GridBandRow/RotateButton",
		bag + "/GridWell/GridCentre/Grid",
		body + "/Scrim",
		body + "/Sidebar",
		top + "/DetailColumn/DetailBand/DetailBandRow/DetailBandLabel",
		top + "/DetailColumn/Inspector",
		top + "/DetailColumn/StashWell",
		"Center/Panel/Margin/Column/Header/CloseButton",
		"Center/Panel/Margin/Column/Header/Titles/Hint",
		"Center/Panel/Margin/Column/Header/Titles/TitleRow/Cells",
		"Center/Panel/Margin/Column/Header/Titles/TitleRow/Title",
		"HeldPreview",
	]:
		var node: Node = popup.get_node_or_null(path)
		assert_object(node).is_not_null()
		if node == null:
			continue
		assert_bool(node.unique_name_in_owner).is_true()


## The scene wears the shared theme on its fixed surfaces and its three labels.
func test_the_scene_wears_the_inventory_variations() -> void:
	var popup: Control = _popup()
	if popup == null:
		return
	var bag: String = "Center/Panel/Margin/Column/Body/MainColumn/TopRow/BagColumn"
	var detail: String = "Center/Panel/Margin/Column/Body/MainColumn/TopRow/DetailColumn"
	var head: String = "Center/Panel/Margin/Column/Header/Titles"
	var variations: Dictionary = {
		"Center/Panel": &"HudInventoryPanel",
		bag + "/GridWell": &"HudInventoryWell",
		bag + "/GridBand": &"HudInventoryBand",
		bag + "/GridBand/GridBandRow/GridBandLabel": &"HudInventoryBandLabel",
		detail + "/DetailBand": &"HudInventoryBand",
		detail + "/DetailBand/DetailBandRow/DetailBandLabel": &"HudInventoryBandLabel",
		head + "/TitleRow/Title": &"HudInventoryTitle",
		head + "/TitleRow/Cells": &"HudInventoryCells",
		head + "/Hint": &"HudInventoryHint",
	}
	for path: String in variations:
		assert_bool(_node(popup, path).theme_type_variation == variations[path]).is_true()
#endregion


#region Screen fit
## The numbers the screen fit and the pointer handlers read off the scene are the ones the retired
## builders wrote: the window's padding, the row and column separations, the rail inset, the column
## floors and the flags the grid well and the top row keep.
func test_the_scene_carries_the_screen_fit_numbers() -> void:
	var popup: Control = _popup()
	if popup == null:
		return
	var body: String = "Center/Panel/Margin/Column/Body"
	var top: String = body + "/MainColumn/TopRow"
	var bag: String = top + "/BagColumn"
	var margin: Control = _node(popup, "Center/Panel/Margin")
	var column: Control = _node(popup, "Center/Panel/Margin/Column")
	var main: Control = _node(popup, body + "/MainColumn")
	var sidebar: Control = _node(popup, body + "/Sidebar")
	var bag_column: Control = _node(popup, bag)
	var top_row: Control = _node(popup, top)
	var well: Control = _node(popup, bag + "/GridWell")
	for side: String in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		assert_int(margin.get_theme_constant(side)).is_equal(InventoryScreenFit.PADDING)
	assert_int(column.get_theme_constant("separation")).is_equal(InventoryScreenFit.ROW_SEPARATION)
	assert_int(main.get_theme_constant("separation")).is_equal(InventoryScreenFit.ROW_SEPARATION)
	assert_int(top_row.get_theme_constant("separation")).is_equal(
		InventoryScreenFit.COLUMN_SEPARATION
	)
	assert_int(bag_column.get_theme_constant("separation")).is_equal(
		InventoryScreenFit.ROW_SEPARATION
	)
	assert_float(bag_column.custom_minimum_size.x).is_equal_approx(
		InventoryScreenFit.BAG_COLUMN_WIDTH, 0.01
	)
	assert_float(main.offset_left).is_equal_approx(
		InventorySidebar.RAIL_WIDTH + float(InventoryScreenFit.COLUMN_SEPARATION), 0.01
	)
	assert_float(main.anchor_right).is_equal_approx(1.0, 0.001)
	assert_float(main.anchor_bottom).is_equal_approx(1.0, 0.001)
	assert_float(sidebar.offset_right).is_equal_approx(InventorySidebar.RAIL_WIDTH, 0.01)
	assert_float(sidebar.anchor_bottom).is_equal_approx(1.0, 0.001)
	assert_int(well.size_flags_horizontal).is_equal(Control.SIZE_SHRINK_CENTER)
	assert_int(well.size_flags_vertical).is_equal(Control.SIZE_EXPAND_FILL)
	assert_int(top_row.size_flags_vertical).is_equal(Control.SIZE_EXPAND_FILL)


## The backdrop and the drawer scrim keep the alphas that dim what lies behind the window, and the
## header's hint keeps the one clipped line the screen fit reserves for it.
func test_the_dimming_and_header_copy_keep_their_scene_values() -> void:
	var popup: Control = _popup()
	if popup == null:
		return
	var backdrop: ColorRect = _node(popup, "Backdrop") as ColorRect
	var scrim: ColorRect = _node(popup, "Center/Panel/Margin/Column/Body/Scrim") as ColorRect
	var hint: Label = _node(popup, "Center/Panel/Margin/Column/Header/Titles/Hint") as Label
	var close: Button = _node(popup, "Center/Panel/Margin/Column/Header/CloseButton") as Button
	if backdrop == null or scrim == null or hint == null or close == null:
		return
	assert_float(backdrop.color.a).is_equal_approx(0.55, 0.01)
	assert_int(backdrop.mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
	assert_float(scrim.color.a).is_equal_approx(0.45, 0.01)
	assert_int(scrim.mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
	assert_bool(scrim.visible).is_false()
	assert_bool(hint.clip_text).is_true()
	assert_int(hint.text_overrun_behavior).is_equal(TextServer.OVERRUN_TRIM_ELLIPSIS)
	assert_int(hint.autowrap_mode).is_equal(TextServer.AUTOWRAP_OFF)
	assert_bool(close.custom_minimum_size.is_equal_approx(Vector2(28.0, 24.0))).is_true()
	assert_str(close.text).is_equal("X")
#endregion

