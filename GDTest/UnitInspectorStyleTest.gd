class_name UnitInspectorStyleTest
extends GdUnitTestSuite
## Locks the frame's own geometry down: one square surface across the whole HUD, a skill row
## that starts on the frame's padding, an intent row that steps forward with a stripe instead of
## a border, two named rails that share their columns, and a keyword set as a keyword.
##
## Nothing here mounts the battle scene - these are the theme's own boxes and the two widgets the
## frame is built from - so a radius, an inset or a linked term cannot drift back silently.

const HUD_THEME: Theme = preload("res://Scenes/HUD/HudPanelTheme.tres")
const FRAME_SCENE_PATH: String = "res://Scenes/HUD/UnitInspectorPanel.tscn"


#region Helpers
func _max_radius(box: StyleBox) -> int:
	var flat: StyleBoxFlat = box as StyleBoxFlat
	if flat == null:
		return 0
	return maxi(
		maxi(flat.corner_radius_top_left, flat.corner_radius_top_right),
		maxi(flat.corner_radius_bottom_left, flat.corner_radius_bottom_right)
	)


func _vitals() -> UnitInspectorVitals:
	var vitals: UnitInspectorVitals = UnitInspectorVitals.new()
	auto_free(vitals)
	return vitals


func _row() -> UnitInspectorSkillRow:
	var row: UnitInspectorSkillRow = UnitInspectorSkillRow.new()
	auto_free(row)
	row.setup(UnitInspectorPanel.SLOT_SKILL_1, false, false)
	return row


func _box(style: String, variation: String) -> StyleBoxFlat:
	var box: StyleBoxFlat = HUD_THEME.get_stylebox(style, variation) as StyleBoxFlat
	assert_object(box).is_not_null()
	if box != null:
		assert_int(_max_radius(box)).is_equal(0)
	return box


func _frame() -> Control:
	var packed: PackedScene = load(FRAME_SCENE_PATH) as PackedScene
	if packed == null:
		return null
	var frame: Control = auto_free(packed.instantiate())
	assert_object(frame).is_not_null()
	return frame
#endregion


#region Square geometry
## Every surface the frame draws is square, like `EndTurnButton`, `SettingsRowChrome` and the
## tooltip slab: one geometry across the HUD, so the frame cannot read as a guest panel.
func test_every_inspector_surface_is_square() -> void:
	var surfaces: Array[StyleBox] = [
		HUD_THEME.get_stylebox("panel", "HudInspectorSkillRow"),
		HUD_THEME.get_stylebox("panel", "HudInspectorSkillRowLast"),
		HUD_THEME.get_stylebox("panel", "HudInspectorIntentRow"),
		HUD_THEME.get_stylebox("panel", "HudInspectorIntentRowLast"),
		HUD_THEME.get_stylebox("panel", "HudInspectorPillOdd"),
		HUD_THEME.get_stylebox("panel", "HudInspectorPillEven"),
		HUD_THEME.get_stylebox("panel", "HudInspectorPillUltimate"),
		HUD_THEME.get_stylebox("panel", "HudInspectorPillThisTurn"),
		HUD_THEME.get_stylebox("panel", "HudInspectorChipShield"),
		HUD_THEME.get_stylebox("panel", "HudInspectorChipDebuff"),
	]
	for surface: StyleBox in surfaces:
		assert_object(surface).is_not_null()
		assert_int(_max_radius(surface)).is_equal(0)


## The frame's fixed surfaces now come from `HudPanelTheme.tres`, and every one of them is square
## like the rest of the HUD: the frame cannot read as a guest panel beside `PauseMenuOverlay`.
func test_the_inspector_theme_variations_are_square() -> void:
	var theme: Theme = HUD_THEME
	assert_object(theme).is_not_null()
	if theme == null:
		return
	var boxes: Array[StyleBox] = [
		theme.get_stylebox("panel", "HudInspectorPanel"),
		theme.get_stylebox("panel", "HudInspectorPortrait"),
		theme.get_stylebox("panel", "HudInspectorAccentAlly"),
		theme.get_stylebox("panel", "HudInspectorAccentEnemy"),
		theme.get_stylebox("hover", "HudInspectorCloseButton"),
		theme.get_stylebox("pressed", "HudInspectorCloseButton"),
		theme.get_stylebox("hover_pressed", "HudInspectorCloseButton"),
	]
	for box: StyleBox in boxes:
		assert_object(box).is_not_null()
		assert_int(_max_radius(box)).is_equal(0)


## The boxes the frame and its rows wear keep the tokens the retired chrome painted: one surface,
## one accent, one hairline row and one warm intent wash.
func test_the_inspector_boxes_keep_their_tokens() -> void:
	var panel: StyleBoxFlat = _box("panel", "HudInspectorPanel")
	assert_bool(panel.bg_color.is_equal_approx(Color(0.078, 0.072, 0.102, 0.97))).is_true()
	assert_bool(panel.border_color.is_equal_approx(Color(1, 1, 1, 0.13))).is_true()
	assert_int(panel.border_width_left).is_equal(1)
	assert_float(panel.content_margin_left).is_equal_approx(16.0, 0.01)
	assert_bool(panel.shadow_color.is_equal_approx(Color(0, 0, 0, 0.42))).is_true()
	assert_int(panel.shadow_size).is_equal(7)
	assert_bool(panel.shadow_offset.is_equal_approx(Vector2(0.0, 2.0))).is_true()
	var portrait: StyleBoxFlat = _box("panel", "HudInspectorPortrait")
	assert_bool(portrait.bg_color.is_equal_approx(Color(0.05, 0.05, 0.07, 1.0))).is_true()
	assert_int(portrait.border_width_left).is_equal(0)
	var ally: StyleBoxFlat = _box("panel", "HudInspectorAccentAlly")
	assert_bool(ally.bg_color.is_equal_approx(Color(0.43, 0.91, 0.72, 0.85))).is_true()
	var enemy: StyleBoxFlat = _box("panel", "HudInspectorAccentEnemy")
	assert_bool(enemy.bg_color.is_equal_approx(Color(0.98, 0.55, 0.52, 0.85))).is_true()
	var hover: StyleBoxFlat = _box("hover", "HudInspectorCloseButton")
	assert_bool(hover.bg_color.is_equal_approx(Color(0.66, 0.74, 0.88, 0.16))).is_true()
	assert_float(hover.content_margin_left).is_equal_approx(0.0, 0.01)
	var pressed: StyleBoxFlat = _box("pressed", "HudInspectorCloseButton")
	assert_bool(pressed.bg_color.is_equal_approx(Color(0.96, 0.97, 1.0, 0.22))).is_true()
	var row: StyleBoxFlat = _box("panel", "HudInspectorSkillRow")
	assert_bool(row.bg_color.is_equal_approx(Color(0, 0, 0, 0))).is_true()
	assert_bool(row.border_color.is_equal_approx(Color(1, 1, 1, 0.07))).is_true()
	assert_int(row.border_width_bottom).is_equal(1)
	assert_int(row.border_width_top).is_equal(0)
	assert_float(row.content_margin_top).is_equal_approx(7.0, 0.01)
	assert_float(row.content_margin_bottom).is_equal_approx(8.0, 0.01)
	var row_last: StyleBoxFlat = _box("panel", "HudInspectorSkillRowLast")
	assert_int(row_last.border_width_bottom).is_equal(0)
	assert_float(row_last.content_margin_bottom).is_equal_approx(0.0, 0.01)
	var intent: StyleBoxFlat = _box("panel", "HudInspectorIntentRow")
	assert_bool(intent.bg_color.is_equal_approx(Color(1, 0.78, 0.36, 0.09))).is_true()
	assert_bool(intent.border_color.is_equal_approx(Color(1, 0.78, 0.36, 0.55))).is_true()
	assert_int(intent.border_width_left).is_equal(2)
	assert_float(intent.content_margin_left).is_equal_approx(8.0, 0.01)
	assert_float(intent.content_margin_bottom).is_equal_approx(8.0, 0.01)
	var intent_last: StyleBoxFlat = _box("panel", "HudInspectorIntentRowLast")
	assert_int(intent_last.border_width_left).is_equal(2)
	assert_float(intent_last.content_margin_bottom).is_equal_approx(0.0, 0.01)
	var pills: Dictionary[String, Color] = {
		"HudInspectorPillOdd": Color(0.6, 0.8, 1, 0.16),
		"HudInspectorPillEven": Color(1, 0.6, 0.8, 0.16),
		"HudInspectorPillUltimate": Color(0.84, 0.72, 1, 0.16),
		"HudInspectorPillThisTurn": Color(1, 0.78, 0.36, 0.16),
	}
	for pill_variation: String in pills:
		var pill: StyleBoxFlat = _box("panel", pill_variation)
		var pill_ink: Color = pills[pill_variation]
		assert_bool(pill.bg_color.is_equal_approx(pill_ink)).is_true()
		assert_int(pill.border_width_left).is_equal(0)
		assert_float(pill.content_margin_left).is_equal_approx(5.0, 0.01)
		assert_float(pill.content_margin_top).is_equal_approx(1.0, 0.01)
	var chips: Dictionary[String, Color] = {
		"HudInspectorChipShield": Color(0.52, 0.76, 1, 0.14),
		"HudInspectorChipDebuff": Color(0.98, 0.55, 0.52, 0.14),
	}
	for chip_variation: String in chips:
		var chip: StyleBoxFlat = _box("panel", chip_variation)
		var chip_ink: Color = chips[chip_variation]
		assert_bool(chip.bg_color.is_equal_approx(chip_ink)).is_true()
		assert_int(chip.border_width_left).is_equal(0)
		assert_float(chip.content_margin_left).is_equal_approx(6.0, 0.01)
		assert_float(chip.content_margin_top).is_equal_approx(1.0, 0.01)


## The close glyph is the frame's bare hit target, never the bordered `HudButton` slab: no fill at
## rest, no focus ring, a 14 px glyph in the section ink and a white one under the pointer.
func test_the_close_variation_is_a_bare_glyph() -> void:
	var theme: Theme = HUD_THEME
	assert_object(theme).is_not_null()
	if theme == null:
		return
	assert_bool(
		theme.get_stylebox("normal", "HudInspectorCloseButton") is StyleBoxEmpty
	).is_true()
	assert_bool(
		theme.get_stylebox("focus", "HudInspectorCloseButton") is StyleBoxEmpty
	).is_true()
	assert_int(theme.get_font_size("font_size", "HudInspectorCloseButton")).is_equal(14)
	var idle: Color = theme.get_color("font_color", "HudInspectorCloseButton")
	assert_bool(idle.is_equal_approx(UnitInspectorPanel.SECTION_COLOR)).is_true()
	assert_bool(
		theme.get_color("font_hover_color", "HudInspectorCloseButton").is_equal_approx(Color.WHITE)
	).is_true()
	assert_int(theme.get_font_size("font_size", "HudInspectorTitle")).is_equal(
		UnitInspectorPanel.TITLE_FONT_SIZE
	)
	var title: Color = theme.get_color("font_color", "HudInspectorTitle")
	assert_bool(title.is_equal_approx(UnitInspectorPanel.TITLE_COLOR)).is_true()


## A chained glossary card wears the same square material as the frame that opened it, and marks
## its term with a stripe down one edge instead of a rim on all four.
func test_a_glossary_card_is_square_and_marks_its_term_with_a_stripe() -> void:
	var stack: KeywordTooltipStack = KeywordTooltipStack.new()
	auto_free(stack)
	var card: Dictionary = {"accent": KeywordGlossary.KEYWORDS["shield"]["accent"]}
	var box: StyleBoxFlat = stack._card_style(card)
	assert_int(_max_radius(box)).is_equal(0)
	assert_int(box.border_width_left).is_equal(KeywordTooltipStack.STRIPE_WIDTH)
	assert_int(box.border_width_top).is_equal(0)
	assert_int(box.border_width_right).is_equal(0)
	assert_int(box.border_width_bottom).is_equal(0)
#endregion


#region Frame scene
## Every node the script binds is a `unique_name_in_owner` node of
## `Scenes/HUD/UnitInspectorPanel.tscn`, so a `%Name` cannot drift back into code.
func test_the_frame_scene_carries_every_bound_node() -> void:
	var frame: Control = _frame()
	assert_object(frame).is_not_null()
	if frame == null:
		return
	var bound: Array[String] = [
		"Panel",
		"Panel/Column",
		"TopAccent",
		"Panel/Column/Header/PortraitFrame",
		"Panel/Column/Header/PortraitFrame/Portrait",
		"Panel/Column/Header/Titles/TitleRow/UnitName",
		"Panel/Column/Header/Titles/TitleRow/CloseButton",
		"Panel/Column/Header/Titles/Vitals",
		"Panel/Column/StatusMargin",
		"Panel/Column/StatusMargin/StatusChips",
		"Panel/Column/Skills",
	]
	for path: String in bound:
		var node: Node = frame.get_node_or_null(path)
		assert_object(node).is_not_null()
		if node == null:
			continue
		assert_bool(node.unique_name_in_owner).is_true()
	assert_bool(frame.get_node("Panel/Column/Header/Titles/Vitals") is UnitInspectorVitals).is_true()
	var roots: Array[String] = []
	for child: Node in frame.get_children():
		roots.append(String(child.name))
	assert_array(roots).contains_exactly(["Panel", "TopAccent"])
	var column: VBoxContainer = frame.get_node("Panel/Column") as VBoxContainer
	var sections: Array[String] = []
	for child: Node in column.get_children():
		sections.append(String(child.name))
	assert_array(sections).contains_exactly(["Header", "StatusMargin", "Skills"])


## The scene wears the shared theme on every fixed surface, so a node that loses its variation or
## its portrait size fails here instead of drifting silently.
func test_the_frame_scene_wears_the_shared_theme() -> void:
	var frame: Control = _frame()
	assert_object(frame).is_not_null()
	if frame == null:
		return
	assert_object(frame.theme).is_not_null()
	assert_bool(frame.visible).is_false()
	assert_int(frame.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
	var panel: PanelContainer = frame.get_node("Panel") as PanelContainer
	assert_bool(panel.theme_type_variation == &"HudInspectorPanel").is_true()
	var accent: Panel = frame.get_node("TopAccent") as Panel
	assert_bool(accent.theme_type_variation == &"HudInspectorAccentAlly").is_true()
	var portrait_frame: PanelContainer = frame.get_node(
		"Panel/Column/Header/PortraitFrame"
	) as PanelContainer
	assert_bool(portrait_frame.theme_type_variation == &"HudInspectorPortrait").is_true()
	assert_bool(
		portrait_frame.custom_minimum_size.is_equal_approx(
			Vector2(UnitInspectorPanel.PORTRAIT_SIZE, UnitInspectorPanel.PORTRAIT_SIZE)
		)
	).is_true()
	var portrait: TextureRect = frame.get_node(
		"Panel/Column/Header/PortraitFrame/Portrait"
	) as TextureRect
	assert_int(portrait.expand_mode).is_equal(TextureRect.EXPAND_IGNORE_SIZE)
	assert_int(portrait.stretch_mode).is_equal(TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	assert_int(portrait.texture_filter).is_equal(CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS)
	var name_label: Label = frame.get_node(
		"Panel/Column/Header/Titles/TitleRow/UnitName"
	) as Label
	assert_bool(name_label.theme_type_variation == &"HudInspectorTitle").is_true()
	assert_int(name_label.vertical_alignment).is_equal(VERTICAL_ALIGNMENT_CENTER)
	var close: Button = frame.get_node(
		"Panel/Column/Header/Titles/TitleRow/CloseButton"
	) as Button
	assert_bool(close.theme_type_variation == &"HudInspectorCloseButton").is_true()
	assert_str(close.text).is_empty()
	assert_int(close.focus_mode).is_equal(Control.FOCUS_ALL)
	assert_int(close.alignment).is_equal(HORIZONTAL_ALIGNMENT_CENTER)
	assert_int(close.size_flags_horizontal).is_equal(Control.SIZE_SHRINK_END)
	assert_int(close.size_flags_vertical).is_equal(Control.SIZE_SHRINK_CENTER)
	assert_float(close.custom_minimum_size.x).is_equal_approx(20.0, 0.01)
#endregion


#region Row insets
## An ordinary row leaves no inset, so its pill and prose start on the frame's own padding - the
## column the portrait and the status chips already start on.
func test_an_ordinary_row_starts_on_the_frame_padding() -> void:
	var box: StyleBoxFlat = _box("panel", "HudInspectorSkillRow")
	assert_float(box.content_margin_left).is_equal_approx(0.0, 0.01)
	assert_int(box.border_width_left).is_equal(0)


## The row a rolled intent names steps forward instead: a stripe down its left edge and an inset,
## never a box drawn inside the box.
func test_the_intent_row_steps_forward_with_a_stripe() -> void:
	var box: StyleBoxFlat = _box("panel", "HudInspectorIntentRow")
	assert_int(box.border_width_left).is_equal(2)
	assert_float(box.content_margin_left).is_equal_approx(8.0, 0.01)
	assert_int(box.border_width_top).is_equal(0)
	assert_int(box.border_width_right).is_equal(0)
#endregion


#region Vitals columns
## Both captions start on one left edge - the unit name's - so `HP` cannot float away from the
## column the other vitals start on.
func test_both_rails_are_named_from_one_left_edge() -> void:
	var vitals: UnitInspectorVitals = _vitals()
	assert_int(vitals.captions.size()).is_equal(2)
	for caption: Label in vitals.captions:
		assert_int(caption.horizontal_alignment).is_equal(HORIZONTAL_ALIGNMENT_LEFT)
		assert_float(caption.custom_minimum_size.x).is_equal_approx(
			UnitInspectorVitals.CAPTION_WIDTH, 0.01
		)


## Both rails begin on the same pixel column: the caption opens each row at one width, and both
## rows keep the same gap between the word and the rail.
func test_the_two_rails_share_one_left_column() -> void:
	var vitals: UnitInspectorVitals = _vitals()
	var hp_row: HBoxContainer = vitals.get_node("HpRow")
	var moxie_row: HBoxContainer = vitals.get_node("MoxieRow")
	assert_int(hp_row.get_child_count()).is_greater(0)
	assert_int(moxie_row.get_child_count()).is_greater(0)
	if hp_row.get_child_count() == 0 or moxie_row.get_child_count() == 0:
		return
	assert_object(hp_row.get_child(0)).is_same(vitals.captions[0])
	assert_object(moxie_row.get_child(0)).is_same(vitals.captions[1])
	assert_int(hp_row.get_theme_constant("separation")).is_equal(
		moxie_row.get_theme_constant("separation")
	)


## Both readouts claim one slot and end on its right edge - the column the close glyph sits on -
## so `0/20` never drifts away from the rail it belongs to.
func test_both_readouts_claim_one_right_slot() -> void:
	var vitals: UnitInspectorVitals = _vitals()
	var slot: HBoxContainer = vitals.get_node("HpRow/ShieldSlot") as HBoxContainer
	assert_object(slot).is_not_null()
	if slot == null:
		return
	assert_float(slot.custom_minimum_size.x).is_equal_approx(UnitInspectorVitals.SLOT_WIDTH, 0.01)
	assert_int(slot.alignment).is_equal(BoxContainer.ALIGNMENT_END)
	assert_int(vitals.moxie_value.horizontal_alignment).is_equal(HORIZONTAL_ALIGNMENT_RIGHT)
	assert_float(vitals.moxie_value.custom_minimum_size.x).is_equal_approx(
		UnitInspectorVitals.SLOT_WIDTH, 0.01
	)


## The close glyph is drawn at the hit box centre as a geometric mark, never a font glyph
## whose sidebearings shift it left or whose line height stretches the box past 20x20.
func test_the_close_glyph_centers_inside_its_hit_box() -> void:
	var frame: Control = _frame()
	assert_object(frame).is_not_null()
	if frame == null:
		return
	var button: Button = frame.get_node(
		"Panel/Column/Header/Titles/TitleRow/CloseButton"
	) as Button
	assert_object(button).is_not_null()
	if button == null:
		return
	assert_str(button.text).is_empty()
	assert_int(button.alignment).is_equal(HORIZONTAL_ALIGNMENT_CENTER)
	assert_int(button.size_flags_horizontal).is_equal(Control.SIZE_SHRINK_END)
	assert_int(button.size_flags_vertical).is_equal(Control.SIZE_SHRINK_CENTER)
	assert_bool(button.custom_minimum_size.is_equal_approx(Vector2(20.0, 20.0))).is_true()
	assert_float(UnitInspectorPanel.CLOSE_GLYPH_HALF_EXTENT * 2.0).is_less(20.0)
	var hover: StyleBoxFlat = _box("hover", "HudInspectorCloseButton")
	assert_int(_max_radius(hover)).is_equal(0)
	assert_float(hover.content_margin_left).is_equal_approx(0.0, 0.01)
	assert_float(hover.content_margin_right).is_equal_approx(0.0, 0.01)
	assert_float(hover.content_margin_top).is_equal_approx(0.0, 0.01)
	assert_float(hover.content_margin_bottom).is_equal_approx(0.0, 0.01)
#endregion


#region Keywords
## A skill's prose draws its terms as bold keywords, not as browser-style underlined links.
func test_a_skill_row_draws_its_terms_as_keywords() -> void:
	var row: UnitInspectorSkillRow = _row()
	row.add_body(KeywordGlossary.linkify("Gain Shield."), 200.0, Color.WHITE)
	assert_object(row.body).is_not_null()
	if row.body == null:
		return
	assert_bool(row.body.meta_underlined).is_false()
	assert_str(row.body.text).contains("[b]")
	assert_bool(row.body.text.contains("[u]")).is_false()
#endregion