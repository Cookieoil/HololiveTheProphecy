class_name HudTabsStyleTest
extends GdUnitTestSuite
## Locks both tab strips to `HudPanelTheme.tres`: the options window's 10 px `HudOptionsTabs` and
## the tester palette's compact 5 px `HudCompactTabs`, which chains off it. Neither surface styles
## a tab in code, so a local box override cannot creep back into a strip.
##
## The debug palette is mounted on its own rather than inside the battle: it hangs off a
## CanvasLayer, so it has to carry the theme itself, and that is half of what is asserted here.

const HUD_THEME: Theme = preload("res://Scenes/HUD/HudPanelTheme.tres")
const TAB_STATES: Array[String] = [
	"tab_selected", "tab_unselected", "tab_hovered", "tab_disabled"
]
## The strip's tones, pinned so a theme edit that retunes the tab chrome reads as a deliberate
## change to this suite instead of a silent repaint of every tabbed window.
const PAGE_BG: Color = Color(0.086, 0.09, 0.102, 1.0)
const PAGE_RULE: Color = Color(0.22, 0.27, 0.34, 1.0)
const TAB_IDLE_BG: Color = Color(0.03, 0.035, 0.05, 1.0)
const TAB_HOVER_BG: Color = Color(0.07, 0.09, 0.13, 1.0)
const TAB_DISABLED_BG: Color = Color(0.05, 0.055, 0.07, 1.0)


#region Helpers
func _max_radius(box: StyleBox) -> int:
	var flat: StyleBoxFlat = box as StyleBoxFlat
	if flat == null:
		return 0
	return maxi(
		maxi(flat.corner_radius_top_left, flat.corner_radius_top_right),
		maxi(flat.corner_radius_bottom_left, flat.corner_radius_bottom_right)
	)


func _find_tab_container(root: Node) -> TabContainer:
	for child: Node in root.get_children():
		var tabs: TabContainer = child as TabContainer
		if tabs != null:
			return tabs
		var found: TabContainer = _find_tab_container(child)
		if found != null:
			return found
	return null


func _assert_tab_boxes(variation: String, padding: float) -> void:
	var fills: Dictionary = {
		"tab_selected": PAGE_BG,
		"tab_unselected": TAB_IDLE_BG,
		"tab_hovered": TAB_HOVER_BG,
		"tab_disabled": TAB_DISABLED_BG,
	}
	for state: String in TAB_STATES:
		var box: StyleBoxFlat = HUD_THEME.get_stylebox(state, variation) as StyleBoxFlat
		assert_bool(box != null).override_failure_message(
			"`%s` has no `%s` box" % [variation, state]
		).is_true()
		if box == null:
			continue
		assert_that(box.bg_color).is_equal(fills[state])
		var accent: Color = Color(0.0, 0.0, 0.0, 0.0)
		if state == "tab_selected":
			accent = UiPalette.KEYCAP_ACTIVE_BORDER
		assert_that(box.border_color).is_equal(accent)
		assert_int(box.border_width_top).is_equal(2)
		assert_int(_max_radius(box)).is_equal(0)
		assert_float(box.get_content_margin(SIDE_LEFT)).is_equal_approx(padding, 0.01)
		assert_float(box.get_content_margin(SIDE_RIGHT)).is_equal_approx(padding, 0.01)
		assert_float(box.get_content_margin(SIDE_TOP)).is_equal_approx(3.0, 0.01)
		assert_float(box.get_content_margin(SIDE_BOTTOM)).is_equal_approx(3.0, 0.01)
#endregion


#region Theme variations
## The options strip is the flat chrome three windows share: no side margin, a square page slab
## with its 1 px top rule, and four tab boxes of one 10 px / 3 px geometry so the line under the
## strip does not look like it moved as the player clicks through the tabs.
func test_the_options_strip_matches_the_tab_tokens() -> void:
	assert_int(HUD_THEME.get_constant("side_margin", "HudOptionsTabs")).is_equal(0)
	var page: StyleBoxFlat = HUD_THEME.get_stylebox("panel", "HudOptionsTabs") as StyleBoxFlat
	assert_object(page).is_not_null()
	if page == null:
		return
	assert_that(page.bg_color).is_equal(PAGE_BG)
	assert_that(page.border_color).is_equal(PAGE_RULE)
	assert_int(page.border_width_top).is_equal(1)
	assert_int(_max_radius(page)).is_equal(0)
	_assert_tab_boxes("HudOptionsTabs", 10.0)


## Five headers have to fit the tester palette's 336 px, so the compact strip keeps the options
## page slab and tones and only trades 12 px text and 5 px tabs for them.
func test_the_compact_strip_chains_off_the_options_strip() -> void:
	assert_str(str(HUD_THEME.get_type_variation_base("HudCompactTabs"))).is_equal("HudOptionsTabs")
	assert_int(HUD_THEME.get_font_size("font_size", "HudCompactTabs")).is_equal(12)
	assert_bool(HUD_THEME.has_stylebox("panel", "HudCompactTabs")).is_false()
	_assert_tab_boxes("HudCompactTabs", 5.0)
#endregion


#region Live strips
func test_the_debug_palette_strip_wears_the_compact_variation() -> void:
	var popup: DebugMenuPopup = DebugMenuPopup.new()
	add_child(popup)
	auto_free(popup)
	var tabs: TabContainer = _find_tab_container(popup)
	assert_object(tabs).is_not_null()
	if tabs == null:
		return
	assert_object(popup.theme).is_not_null()
	assert_bool(tabs.theme_type_variation == &"HudCompactTabs").is_true()
	assert_int(tabs.get_theme_constant("side_margin")).is_equal(0)
	assert_int(tabs.get_theme_font_size("font_size")).is_equal(12)
	assert_bool(tabs.has_theme_font_size_override("font_size")).is_false()
	for state: String in TAB_STATES:
		assert_bool(tabs.has_theme_stylebox_override(state)).override_failure_message(
			"the strip must take its `%s` box from the theme" % state
		).is_false()
		var box: StyleBoxFlat = tabs.get_theme_stylebox(state) as StyleBoxFlat
		assert_bool(box != null).is_true()
		if box == null:
			continue
		assert_float(box.get_content_margin(SIDE_LEFT)).is_equal_approx(5.0, 0.01)
#endregion
