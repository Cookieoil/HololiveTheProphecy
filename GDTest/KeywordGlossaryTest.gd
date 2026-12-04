class_name KeywordGlossaryTest
extends GdUnitTestSuite
## Locks the chained keyword extraction down: the cards a skill callout offers, the order
## they are read in, and the depth and count caps that keep a chain from covering the board.
##
## `KeywordGlossary` is a pure `RefCounted`: text and effects in, plain Dictionaries out, so
## every check here runs headless with no scene, no board and no icon art.

#region Helpers
func _block(action: EffectBlock.Action, status_id: String = "") -> EffectBlock:
	var block: EffectBlock = EffectBlock.new()
	block.action_type = action
	block.status_id = status_id
	block.target_mode = EffectBlock.TargetMode.ALL_ENEMIES
	return block


func _skill(description: String, blocks: Array = []) -> SkillData:
	var skill: SkillData = SkillData.new()
	skill.skill_id = "fixture"
	skill.skill_name = "Fixture"
	skill.description = description
	var base: Array[SkillEffect] = []
	for block: EffectBlock in blocks:
		base.append(block)
	skill.base_effects = base
	return skill


func _ids(cards: Array[Dictionary]) -> PackedStringArray:
	var ids: PackedStringArray = PackedStringArray()
	for card: Dictionary in cards:
		ids.append(str(card.get("id", "")))
	return ids


func _int_of(card: Dictionary, key: String) -> int:
	var raw: Variant = card.get(key, 0)
	if raw is int:
		var value: int = raw
		return value
	if raw is float:
		var float_value: float = raw
		return int(float_value)
	return 0


func _bool_of(card: Dictionary, key: String) -> bool:
	var raw: Variant = card.get(key, false)
	if raw is bool:
		var flag: bool = raw
		return flag
	return false
#endregion


#region Prose & structure
## A term the sentence names is the first card, so the player reads what they already see.
func test_a_term_the_description_names_opens_the_chain() -> void:
	var cards: Array[Dictionary] = KeywordGlossary.collect(
		_skill("Inflict 2 Gloom on every enemy."), false
	)
	assert_int(cards.size()).is_greater(0)
	if cards.is_empty():
		return
	assert_str(str(cards[0]["id"])).is_equal("gloom")
	assert_str(str(cards[0]["title"])).is_equal("Gloom")


## An effect explains its own term even when the sentence beside it never says the word.
func test_an_effect_explains_a_term_the_prose_never_names() -> void:
	var cards: Array[Dictionary] = KeywordGlossary.collect(
		_skill("Deal 4 damage.", [_block(EffectBlock.Action.DEAL_TRUE_DAMAGE)]), false
	)
	assert_array(_ids(cards)).contains(["true_damage"])


## A definition that mentions another term chains into it, one depth down.
func test_a_definition_chains_the_terms_it_mentions() -> void:
	var cards: Array[Dictionary] = KeywordGlossary.collect(
		_skill("Deal 4 true damage."), false
	)
	assert_array(_ids(cards)).contains_exactly(["true_damage", "shield"])


func test_a_term_is_only_ever_listed_once() -> void:
	var cards: Array[Dictionary] = KeywordGlossary.collect(
		_skill("Inflict 2 Gloom.", [_block(EffectBlock.Action.APPLY_STATUS, "gloom")]), false
	)
	var gloom_count: int = 0
	for id: String in _ids(cards):
		if id == "gloom":
			gloom_count += 1
	assert_int(gloom_count).is_equal(1)


func test_an_unknown_status_id_is_never_a_card() -> void:
	var cards: Array[Dictionary] = KeywordGlossary.collect(
		_skill("Apply a mystery.", [_block(EffectBlock.Action.APPLY_STATUS, "mystery")]), false
	)
	assert_bool(_ids(cards).has("mystery")).is_false()
#endregion


#region Caps
func test_the_chain_never_follows_deeper_than_its_cap() -> void:
	var cards: Array[Dictionary] = KeywordGlossary.collect(
		_skill("Inflict Gloom, gain Shield and apply a value modifier.", [
			_block(EffectBlock.Action.DEAL_TRUE_DAMAGE),
			_block(EffectBlock.Action.APPLY_MODIFIER),
			_block(EffectBlock.Action.GAIN_SHIELD),
		]), false
	)
	for card: Dictionary in cards:
		assert_int(_int_of(card, "depth")).is_less_equal(KeywordGlossary.MAX_DEPTH)


func test_the_stack_never_grows_past_its_cap() -> void:
	var cards: Array[Dictionary] = KeywordGlossary.collect(
		_skill("Inflict Gloom, gain Shield, apply a value modifier, spend Moxie.", [
			_block(EffectBlock.Action.DEAL_TRUE_DAMAGE),
			_block(EffectBlock.Action.APPLY_MODIFIER),
			_block(EffectBlock.Action.GAIN_SHIELD),
			_block(EffectBlock.Action.HEAL),
		]), false
	)
	assert_int(cards.size()).is_less_equal(KeywordGlossary.MAX_CARDS)
#endregion


#region Shared copy
## A status id the game already defines carries its own number, so the card cannot explain
## a value the rules no longer use.
func test_a_status_card_prints_the_number_the_rules_use() -> void:
	var cards: Array[Dictionary] = KeywordGlossary.collect(
		_skill("Inflict Gloom.", [_block(EffectBlock.Action.APPLY_STATUS, "gloom")]), false
	)
	assert_int(cards.size()).is_greater(0)
	if cards.is_empty():
		return
	var body: String = str(cards[0]["body"])
	assert_str(body).contains(str(Unit.GLOOM_DAMAGE_PER_STACK))
	assert_bool(body.contains("%d")).is_false()
	assert_bool(_bool_of(cards[0], "is_debuff")).is_true()


func test_names_status_matches_the_prose_forms() -> void:
	assert_bool(KeywordGlossary.names_status("Inflict Gloom.", "gloom")).is_true()
	assert_bool(KeywordGlossary.names_status("Glooms linger.", "gloom")).is_true()
	assert_bool(KeywordGlossary.names_status("A gloriously gloomless day.", "gloom")).is_false()
#endregion
