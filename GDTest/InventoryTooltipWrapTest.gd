class_name InventoryTooltipWrapTest
extends GdUnitTestSuite
## Locks the hover card's effect wrap: a translated line with no spaces to break on still stays
## inside the card, so a wide glyph or a long token splits at the column edge instead of
## stretching the slab.


func test_a_long_wide_glyph_effect_splits_at_the_column_edge() -> void:
	assert_str(_effect_text("あ".repeat(30))).is_equal(
		"あ".repeat(21) + "\n" + "あ".repeat(9)
	)


func test_a_long_unbroken_ascii_token_splits_at_the_column_edge() -> void:
	assert_str(_effect_text("x".repeat(100))).is_equal(
		"x".repeat(42) + "\n" + "x".repeat(42) + "\n" + "x".repeat(16)
	)


func test_a_labelled_effect_still_wraps_between_words() -> void:
	var text: String = _effect_text("one two three four five six seven eight nine ten")
	assert_str(text).is_equal("one two three four five six seven eight\nnine ten")


func _effect_text(description: String) -> String:
	var definition: ItemDefinition = ItemDefinition.new()
	definition.item_id = "wrap_probe"
	definition.display_name = "Wrap probe"
	definition.description = description
	var stones: Array[ItemDefinition] = []
	var card: Control = InventoryTooltipBuilder.build({}, definition, stones, {})
	var effect: Label = card.find_child("ItemTooltipEffect", true, false) as Label
	assert_object(effect).is_not_null()
	var text: String = effect.text if effect != null else ""
	card.free()
	return text
