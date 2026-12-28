class_name KitProseFormatterTest
extends GdUnitTestSuite
## Tests for the kit-panel prose: human math glyphs, a grouped formula, the scaling rule as a
## muted sentence-end hint, one signed-delta ink, and a bonus badge that says when a merge
## replaces the base rule instead of adding to it.

#region Helpers
const NUM_INK: String = "#FFD966"

func _plain(bbcode: String) -> String:
	var rx: RegEx = RegEx.new()
	rx.compile("\\[[^\\]]*\\]")
	return rx.sub(bbcode, "", true)


func _skill(id: String, description: String, merged: String, mode: SkillData.MergedMode) -> SkillData:
	var skill: SkillData = SkillData.new()
	skill.skill_id = id
	skill.skill_name = id
	skill.description = description
	skill.merged_description = merged
	skill.merged_mode = mode
	return skill


func _unit_with(skill: SkillData) -> Unit:
	var data: UnitData = UnitData.new()
	data.display_name = "Test Ally"
	data.max_hp = 20
	data.max_moxie = 20
	data.skill_1 = skill
	return Unit.new(data)


func _shipped(skill_id: String) -> SkillData:
	var raw: Variant = DataLoader.db().skills.get(skill_id)
	assert_bool(raw is SkillData).is_true()
	var skill: SkillData = raw
	return skill


func _buff_kit() -> Array[Dictionary]:
	var data: UnitData = UnitData.new()
	data.display_name = "Buff"
	data.max_hp = 18
	data.max_moxie = 20
	data.skill_1 = _shipped("buff_1")
	data.skill_2 = _shipped("buff_2")
	data.ultimate = _shipped("buff_ult")
	return SkillPreviewFormatter.build_unit_kit(Unit.new(data), GameState.new())
#endregion


#region Humanize
func test_div_add_formula_is_grouped_and_glyphed() -> void:
	var out: String = KitProseFormatter.humanize(
		"Give a card in hand +[Value / 2 + 1] Value.", NUM_INK
	)
	assert_str(_plain(out)).is_equal("Give a card in hand +(½ Value + 1) Value.")


func test_highest_card_formula_keeps_its_core_and_moves_the_rule_to_the_sentence_end() -> void:
	var out: String = KitProseFormatter.humanize(
		"Deal [Value + Highest Card in Hand / 2] damage to an enemy.", NUM_INK
	)
	assert_str(_plain(out)).is_equal("Deal Value damage to an enemy (+½ highest card in hand).")


func test_the_scaling_rate_wears_the_same_ink_as_the_number() -> void:
	var out: String = KitProseFormatter.humanize(
		"Deal [Value + Highest Card in Hand / 2] damage to an enemy.", NUM_INK
	)
	assert_str(out).contains("[color=%s](+½ highest card in hand)[/color]" % NUM_INK)


func test_a_flat_highest_card_bonus_states_its_rate() -> void:
	var out: String = KitProseFormatter.humanize(
		"Draw 2 cards. Deal [8 + Highest Card in Hand] True Damage to an enemy.", NUM_INK
	)
	assert_str(_plain(out)).is_equal(
		"Draw 2 cards. Deal 8 True Damage to an enemy (+highest card in hand)."
	)


func test_a_multiplier_reads_as_a_glyph() -> void:
	var out: String = KitProseFormatter.humanize(
		"First, break [Value * 2] Shield on that enemy.", NUM_INK
	)
	assert_str(_plain(out)).is_equal("First, break 2× Value Shield on that enemy.")


func test_a_shield_sum_is_grouped() -> void:
	var out: String = KitProseFormatter.humanize("Deal [Value + Shield] damage to an enemy.", NUM_INK)
	assert_str(_plain(out)).is_equal("Deal (Value + Shield) damage to an enemy.")


func test_a_minus_one_reads_as_a_minus_sign() -> void:
	var out: String = KitProseFormatter.humanize("Deal [Value - 1] damage to 2 enemies.", NUM_INK)
	assert_str(_plain(out)).is_equal("Deal (Value − 1) damage to 2 enemies.")


func test_a_signed_delta_takes_the_number_ink() -> void:
	var out: String = KitProseFormatter.humanize("Your next skill this turn gains +2 Value.", NUM_INK)
	assert_str(out).contains("[color=%s]+2[/color]" % NUM_INK)


func test_a_half_value_formula_is_not_welded_to_its_sign() -> void:
	var out: String = KitProseFormatter.humanize(
		"Reduce its next roll by [Value / 2] (max 5).", NUM_INK
	)
	assert_str(_plain(out)).is_equal("Reduce its next roll by ½ Value (max 5).")
func test_a_resolved_penalty_reads_as_a_minus_sign() -> void:
	var out: String = KitProseFormatter.humanize(
		"Give the highest card in hand -2 Value.", SkillPreviewFormatter.MERGED_INK
	)
	assert_str(_plain(out)).is_equal("Give the highest card in hand −2 Value.")
	assert_str(out).contains("[color=%s]−2[/color]" % SkillPreviewFormatter.MERGED_INK)
#endregion


#region Bonus label
func test_strip_bonus_label_drops_the_authored_rule_label() -> void:
	var out: String = KitProseFormatter.strip_bonus_label(
		"Merged (Instead): Give 2 cards in hand and your next skill +[Value / 2 + 2] Value."
	)
	assert_str(out).is_equal("Give 2 cards in hand and your next skill +[Value / 2 + 2] Value.")


func test_strip_bonus_label_keeps_prose_that_carries_no_label() -> void:
	assert_str(KitProseFormatter.strip_bonus_label("Gain 2 Shield.")).is_equal("Gain 2 Shield.")
#endregion


#region Kit entry
func test_a_replacing_merge_says_instead() -> void:
	var skill: SkillData = _skill(
		"buff_2",
		"Give a card in hand +[Value / 2 + 1] Value.",
		"Merged (Instead): Give 2 cards in hand and your next skill +[Value / 2 + 2] Value.",
		SkillData.MergedMode.OR
	)
	var kit: Array[Dictionary] = SkillPreviewFormatter.build_unit_kit(
		_unit_with(skill), GameState.new()
	)
	assert_str(str(kit[0].get("bonus_kind", ""))).is_equal("merged_instead")
	assert_str(str(kit[0].get("bonus_label", ""))).is_equal("Merged (Instead)")


func test_an_adding_merge_says_merged() -> void:
	var skill: SkillData = _skill(
		"buff_1",
		"Deal [Value] damage to an enemy.",
		"Merged: First, break [Value * 2] Shield on that enemy.",
		SkillData.MergedMode.AND_MERGED_FIRST
	)
	var kit: Array[Dictionary] = SkillPreviewFormatter.build_unit_kit(
		_unit_with(skill), GameState.new()
	)
	assert_str(str(kit[0].get("bonus_kind", ""))).is_equal("merged")
	assert_str(str(kit[0].get("bonus_label", ""))).is_equal("Merged")


func test_the_bonus_line_is_label_free_and_readable_on_its_own() -> void:
	var skill: SkillData = _skill(
		"buff_1",
		"Deal [Value] damage to an enemy.",
		"Merged: First, break [Value * 2] Shield on that enemy.",
		SkillData.MergedMode.AND_MERGED_FIRST
	)
	var kit: Array[Dictionary] = SkillPreviewFormatter.build_unit_kit(
		_unit_with(skill), GameState.new()
	)
	var bonus: String = str(kit[0].get("bonus_body", ""))
	assert_str(_plain(bonus)).is_equal("First, break 2× Value Shield on that enemy.")
	assert_str(bonus).not_contains("Merged")
	assert_str(bonus).contains(SkillPreviewFormatter.MERGED_INK)


func test_no_code_operator_survives_the_kit_prose() -> void:
	var descriptions: PackedStringArray = [
		"Deal [Value + Highest Card in Hand / 2] damage to an enemy.",
		"Give a card in hand +[Value / 2 + 1] Value.",
		"Deal [Value - 1] damage to 2 enemies.",
		"Deal [Value + Shield] damage to an enemy.",
		"Gain [Value / 2 + 1] Shield. Deal [Value / 2] damage to an ally.",
	]
	for description: String in descriptions:
		var out: String = _plain(KitProseFormatter.humanize(description, NUM_INK))
		assert_str(out).not_contains("[")
		assert_str(out).not_contains("*")
		assert_str(out).not_contains(" / ")
#endregion


#region Shipped Buff kit
func test_the_shipped_buff_skill_1_reads_as_one_core_number_and_its_rate() -> void:
	var kit: Array[Dictionary] = _buff_kit()
	assert_str(_plain(str(kit[0].get("base_body", "")))).is_equal(
		"Deal Value damage to an enemy (+½ highest card in hand)."
	)
	assert_str(str(kit[0].get("base_body", ""))).contains(
		"[color=%s](+½ highest card in hand)[/color]" % NUM_INK
	)
	assert_str(_plain(str(kit[0].get("bonus_body", "")))).is_equal(
		"First, break 2× Value Shield on that enemy."
	)


func test_the_shipped_buff_skill_2_groups_its_formula_behind_its_sign() -> void:
	var kit: Array[Dictionary] = _buff_kit()
	assert_str(_plain(str(kit[1].get("base_body", "")))).is_equal(
		"Give a card in hand +(½ Value + 1) Value. Your next skill this turn gains +2 Value."
	)
	assert_str(str(kit[1].get("bonus_label", ""))).is_equal("Merged (Instead)")
	assert_str(_plain(str(kit[1].get("bonus_body", "")))).is_equal(
		"Give 2 cards in hand and your next skill +(½ Value + 2) Value."
	)


func test_the_shipped_buff_ultimate_states_its_fixed_numbers_once() -> void:
	var kit: Array[Dictionary] = _buff_kit()
	assert_str(_plain(str(kit[2].get("base_body", "")))).is_equal(
		"Draw 2 cards. Give the 3 highest cards in hand +3 Value. "
		+ "Your next skill this turn gains +4 Value."
	)
#endregion
