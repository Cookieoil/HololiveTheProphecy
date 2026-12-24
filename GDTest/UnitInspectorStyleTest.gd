class_name UnitInspectorStyleTest
extends GdUnitTestSuite
## Locks the frame's own geometry down: one square surface across the whole HUD, a skill row
## that starts on the frame's padding, an intent row that steps forward with a stripe instead of
## a border, two named rails that share their columns, and a keyword set as a keyword.
##
## Nothing here mounts the battle scene - these are the chrome factories and the two widgets the
## frame is built from - so a radius, an inset or a linked term cannot drift back silently.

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
#endregion


#region Square geometry
## Every surface the frame draws is square, like `EndTurnButton`, `HudOptionsChrome` and the
## tooltip slab: one geometry across the HUD, so the frame cannot read as a guest panel.
func test_every_inspector_surface_is_square() -> void:
	var surfaces: Array[StyleBox] = [
		UnitInspectorChrome.panel_box(),
		UnitInspectorChrome.row_box(false, false),
		UnitInspectorChrome.row_box(true, false),
		UnitInspectorChrome.row_box(true, true),
		UnitInspectorChrome.pill_box(UnitInspectorChrome.ALLY_INK),
		UnitInspectorChrome.chip_box(UnitInspectorChrome.SHIELD_INK),
		UnitInspectorChrome.portrait_box(),
		UnitInspectorChrome.accent_bar(true),
		UnitInspectorChrome.glyph_tint(UnitInspectorChrome.SECTION_COLOR, 0.16),
	]
	for surface: StyleBox in surfaces:
		assert_object(surface).is_not_null()
		assert_int(_max_radius(surface)).is_equal(0)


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


#region Row insets
## An ordinary row leaves no inset, so its pill and prose start on the frame's own padding - the
## column the portrait and the status chips already start on.
func test_an_ordinary_row_starts_on_the_frame_padding() -> void:
	var box: StyleBoxFlat = UnitInspectorChrome.row_box(false, false)
	assert_float(box.content_margin_left).is_equal_approx(0.0, 0.01)
	assert_int(box.border_width_left).is_equal(0)


## The row a rolled intent names steps forward instead: a stripe down its left edge and an inset,
## never a box drawn inside the box.
func test_the_intent_row_steps_forward_with_a_stripe() -> void:
	var box: StyleBoxFlat = UnitInspectorChrome.row_box(true, false)
	assert_int(box.border_width_left).is_equal(UnitInspectorChrome.INTENT_STRIPE_WIDTH)
	assert_float(box.content_margin_left).is_equal_approx(
		UnitInspectorChrome.ROW_PAD_X_INTENDED, 0.01
	)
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


## The close glyph is pinned to the frame's own right edge, so it shares the readout column
## instead of floating in the middle of its hit target.
func test_the_close_glyph_is_pinned_to_its_right_edge() -> void:
	var button: Button = Button.new()
	auto_free(button)
	UnitInspectorChrome.style_close_button(button)
	assert_int(button.alignment).is_equal(HORIZONTAL_ALIGNMENT_RIGHT)
	assert_float(button.custom_minimum_size.x).is_equal_approx(
		UnitInspectorChrome.CLOSE_BUTTON_SIZE.x, 0.01
	)
	var hover: StyleBoxFlat = button.get_theme_stylebox("hover") as StyleBoxFlat
	assert_object(hover).is_not_null()
	if hover == null:
		return
	assert_int(_max_radius(hover)).is_equal(0)
	assert_float(hover.content_margin_left).is_equal_approx(0.0, 0.01)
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