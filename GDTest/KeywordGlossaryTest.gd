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


func _skill(
	description: String,
	blocks: Array = [],
	merged_description: String = "",
	merged_blocks: Array = [],
	merged_mode: SkillData.MergedMode = SkillData.MergedMode.AND_BASE_FIRST
) -> SkillData:
	var skill: SkillData = SkillData.new()
	skill.skill_id = "fixture"
	skill.skill_name = "Fixture"
	skill.description = description
	skill.merged_description = merged_description
	skill.merged_mode = merged_mode
	var base: Array[SkillEffect] = []
	for block: EffectBlock in blocks:
		base.append(block)
	skill.base_effects = base
	var merged: Array[SkillEffect] = []
	for block: EffectBlock in merged_blocks:
		merged.append(block)
	skill.merged_effects = merged
	return skill


func _card(cards: Array[Dictionary], id: String) -> Dictionary:
	for card: Dictionary in cards:
		if str(card.get("id", "")) == id:
			return card
	return {}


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


#region Effect coverage
## A strip explains Shield even when the sentence next to it never says the word.
func test_a_strip_effect_explains_shield() -> void:
	var cards: Array[Dictionary] = KeywordGlossary.collect(
		_skill("Strip a target.", [_block(EffectBlock.Action.REDUCE_SHIELD)]), false
	)
	assert_bool(_ids(cards).has("shield")).is_true()


## A shield-slam reads the caster's own guard, so the value source alone is the mention.
func test_a_caster_shield_value_source_explains_shield() -> void:
	var block: EffectBlock = _block(EffectBlock.Action.DEAL_DAMAGE)
	block.value_source = EffectBlock.ValueSource.CASTER_SHIELD
	var cards: Array[Dictionary] = KeywordGlossary.collect(
		_skill("Hit with your own guard.", [block]), false
	)
	assert_bool(_ids(cards).has("shield")).is_true()


## A modifier effect explains how value modifiers add up, without the word in the prose.
func test_a_modifier_effect_explains_the_value_modifier() -> void:
	var cards: Array[Dictionary] = KeywordGlossary.collect(
		_skill("Weaken the target.", [_block(EffectBlock.Action.APPLY_MODIFIER)]), false
	)
	assert_bool(_ids(cards).has("value_modifier")).is_true()


## Regeneration prints the number the rules use, so a heal retune cannot leave it stale.
func test_a_regeneration_status_prints_its_own_round_heal() -> void:
	var cards: Array[Dictionary] = KeywordGlossary.collect(
		_skill("Mend a wound.", [_block(EffectBlock.Action.APPLY_STATUS, "regeneration")]), false
	)
	assert_array(_ids(cards)).contains(["regeneration"])
	var card: Dictionary = _card(cards, "regeneration")
	assert_bool(card.is_empty()).is_false()
	if card.is_empty():
		return
	assert_str(str(card.get("body", ""))).contains(str(Unit.REGENERATION_HEAL_PER_TICK))
	assert_bool(_bool_of(card, "is_debuff")).is_false()


## A skill that names no term and does nothing glossary-shaped chains into nothing, so the
## stack stays shut instead of opening an empty slab.
func test_a_skill_with_no_keyword_chains_nothing() -> void:
	var cards: Array[Dictionary] = KeywordGlossary.collect(
		_skill("Restore 3 HP.", [_block(EffectBlock.Action.HEAL)]), false
	)
	assert_int(cards.size()).is_equal(0)


func test_a_missing_skill_collects_nothing() -> void:
	assert_int(KeywordGlossary.collect(null, false).size()).is_equal(0)
	assert_int(KeywordGlossary.collect(null, true).size()).is_equal(0)
#endregion


#region Merged halves
## Only the half that fires seeds the chain: an unmerged play never explains the merged prose.
func test_the_merged_description_seeds_the_chain_only_when_merged() -> void:
	var skill: SkillData = _skill(
		"Deal 4 damage.", [], "Merged: Apply 2 Gloom.", [], SkillData.MergedMode.OR
	)
	assert_bool(_ids(KeywordGlossary.collect(skill, false)).has("gloom")).is_false()
	assert_bool(_ids(KeywordGlossary.collect(skill, true)).has("gloom")).is_true()


## Merged effects add their own terms on top of the base ones, in resolution order.
func test_merged_effects_add_their_terms_to_the_chain() -> void:
	var skill: SkillData = _skill(
		"Deal 4 damage.",
		[],
		"Merged: Burn through.",
		[_block(EffectBlock.Action.DEAL_TRUE_DAMAGE)],
		SkillData.MergedMode.AND_BASE_FIRST
	)
	assert_bool(_ids(KeywordGlossary.collect(skill, false)).has("true_damage")).is_false()
	assert_bool(_ids(KeywordGlossary.collect(skill, true)).has("true_damage")).is_true()


## The chain is read in the order the effects resolve, so a merged combo explains the strip
## before the hit it unlocks.
func test_the_chain_reads_a_merged_combo_in_resolution_order() -> void:
	var hit: EffectBlock = _block(EffectBlock.Action.DEAL_TRUE_DAMAGE)
	var skill: SkillData = _skill(
		"Deal 4 damage.",
		[_block(EffectBlock.Action.REDUCE_SHIELD)],
		"Merged: Burn through.",
		[hit],
		SkillData.MergedMode.AND_BASE_FIRST
	)
	assert_array(_ids(KeywordGlossary.collect(skill, true))).contains_exactly([
		"shield", "true_damage"
	])
#endregion


#region Shipped data
## Every skill the game ships chains into cards the interface can draw: no unknown term,
## no raw `%d` left behind, no duplicate, and never more than the caps allow. A shipped
## table that grows a term the glossary does not know fails here, not on the board.
func test_every_shipped_skill_chains_drawable_cards() -> void:
	var db: GameDatabase = DataLoader.db()
	assert_object(db).is_not_null()
	if db == null:
		return
	assert_int(db.skills.size()).is_greater(0)

	for raw_skill: Variant in db.skills.values():
		if not (raw_skill is SkillData):
			continue
		var skill: SkillData = raw_skill
		_assert_drawable(KeywordGlossary.collect(skill, false))
		_assert_drawable(KeywordGlossary.collect(skill, true))


func _assert_drawable(cards: Array[Dictionary]) -> void:
	assert_int(cards.size()).is_less_equal(KeywordGlossary.MAX_CARDS)
	var seen: Dictionary[String, bool] = {}
	for card: Dictionary in cards:
		var id: String = str(card.get("id", ""))
		# Every card has to be a term the glossary knows, or nothing can explain it.
		assert_bool(KeywordGlossary.KEYWORDS.has(id)).is_true()
		assert_bool(seen.has(id)).is_false()
		seen[id] = true
		assert_str(str(card.get("title", ""))).is_not_empty()
		var body: String = str(card.get("body", ""))
		assert_str(body).is_not_empty()
		assert_bool(body.contains("%d")).is_false()
		assert_int(_int_of(card, "depth")).is_less_equal(KeywordGlossary.MAX_DEPTH)
#endregion
