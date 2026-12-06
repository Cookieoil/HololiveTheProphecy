class_name StoneTextTest
extends GdUnitTestSuite
## Locks the wording the inventory panel draws for a socketed item.
##
## The line is generated from the compiled mechanic, so these cases are what keeps it honest: the
## scope stays implicit (`heal 3`, never `heal all allies`), the trigger is a sentence rather than a
## bracket in front of a verb, and a chance or a cap is stated where a player will look for it. The
## numbers are deliberately *not* part of it - `InventoryItemVisuals.stat_row` draws those as
## `+ 4 [icon] damage`, and a line that said them again would be read as a second bonus. The one
## property that ties the copy to the mechanic is
## `test_the_authored_line_is_what_the_mechanic_generates`: the catalogue promises a line, and the
## generator is what has to print it back.

#region Fixtures
# A completed item whose mechanic is a growth: the Guinsoo's shape, a number that climbs.
func _blade() -> ItemDefinition:
	return ItemDefinition.from_data("blade", {
		"display_name": "Blade",
		"description": "After you play a card, permanently gain +1 Damage (up to +8).",
		"tier": ItemDefinition.TIER_FINISHED,
		"shape": ["XX"], "recipe": ["shard"], "stone_slots": 3, "damage_dealt_flat": 4,
		"item_effect": {
			"trigger": StoneEffect.TRIGGER_CARD_PLAYED,
			"action": StoneEffect.ACTION_PERMANENT_STAT,
			"stat": StoneEffect.STAT_PRIMARY,
			"step": 1, "cap": 8,
		},
	})


# A completed item whose mechanic is a reaction: the Bramble shape, a shield when the squad is hit.
func _aegis() -> ItemDefinition:
	return ItemDefinition.from_data("aegis", {
		"display_name": "Aegis",
		"description": "When an ally takes damage, gain 2 Shield.",
		"tier": ItemDefinition.TIER_FINISHED,
		"shape": ["XX", "XX"], "recipe": ["shard"], "stone_slots": 3,
		"shield_flat": 2, "damage_taken_flat": -1,
		"item_effect": {
			"trigger": StoneEffect.TRIGGER_ON_DAMAGE_TAKEN,
			"action": StoneEffect.ACTION_SHIELD,
			"amount": 2, "side": ItemDefinition.SCOPE_ALLIES,
		},
	})


# A completed item that speaks for the other side, so the one clause that has to name its target is
# covered by the same invariant.
func _idol() -> ItemDefinition:
	return ItemDefinition.from_data("idol", {
		"display_name": "Idol",
		"description": "When an ally deals damage, apply 1 Gloom to all enemies.",
		"tier": ItemDefinition.TIER_FINISHED, "scope": ItemDefinition.SCOPE_ENEMIES,
		"shape": ["XX", "XX"], "recipe": ["shard"], "stone_slots": 3, "damage_dealt_flat": -2,
		"item_effect": {
			"trigger": StoneEffect.TRIGGER_ON_DAMAGE_DEALT,
			"action": StoneEffect.ACTION_STATUS,
			"status_id": Unit.STATUS_GLOOM, "amount": 1, "side": ItemDefinition.SCOPE_ENEMIES,
		},
	})


func _stone(blocks: Dictionary) -> ItemDefinition:
	return ItemDefinition.from_data("stone", {
		"display_name": "Stone", "description": "",
		"tier": ItemDefinition.TIER_STONE, "shape": ["X"], "damage_dealt_flat": 1,
		"stone_effect": blocks,
	})


func _damage() -> ItemDefinition:
	return _stone({
		"primary": {"op": StoneEffect.OP_EMPOWER, "scale": 1.5},
		"secondary": {"op": StoneEffect.OP_EMPOWER, "percent": 25},
	})


func _regen() -> ItemDefinition:
	return _stone({
		"primary": {
			"op": StoneEffect.OP_TWIST,
			"action": StoneEffect.ACTION_HEAL, "amount": 3,
		},
		"secondary": {
			"op": StoneEffect.OP_RIDE, "action": StoneEffect.ACTION_HEAL, "amount": 1,
		},
	})


func _gloom() -> ItemDefinition:
	return _stone({
		"primary": {
			"op": StoneEffect.OP_TWIST,
			"action": StoneEffect.ACTION_STATUS, "status_id": Unit.STATUS_GLOOM,
			"amount": 3, "side": ItemDefinition.SCOPE_ENEMIES,
		},
		"secondary": {
			"op": StoneEffect.OP_RIDE, "action": StoneEffect.ACTION_STATUS,
			"status_id": Unit.STATUS_GLOOM, "amount": 1, "side": ItemDefinition.SCOPE_ENEMIES,
		},
	})


func _luck() -> ItemDefinition:
	return _stone({
		"primary": {"op": StoneEffect.OP_ECHO, "twice_percent": 50, "cap_percent": 50},
		"secondary": {"op": StoneEffect.OP_ECHO, "twice_percent": 25, "cap_percent": 25},
	})


func _row(stones: Array[ItemDefinition]) -> Array[ItemDefinition]:
	var row: Array[ItemDefinition] = []
	row.append_array(stones)
	return row


# One entry of the shipped catalogue as a definition, so a case can read the pair the game actually
# ships rather than a fixture that has drifted away from it.
func _shipped(item_id: String, catalogue: Dictionary) -> ItemDefinition:
	var raw: Variant = catalogue.get(item_id, null)
	if not (raw is Dictionary):
		return null
	var fields: Dictionary = raw
	return ItemDefinition.from_data(item_id, fields)
#endregion

#region Public Methods
func test_an_item_with_no_stones_reads_its_authored_line() -> void:
	assert_str(StoneText.describe(_blade(), _row([]))).is_equal(_blade().description)


## The invariant the whole readout rests on: the line the catalogue promises is the line the mechanic
## actually prints. A hand edit to either half that forgets the other fails here.
func test_the_authored_line_is_what_the_mechanic_generates() -> void:
	assert_str(StoneText.describe_effect(_blade(), _row([]))).is_equal(_blade().description)
	assert_str(StoneText.describe_effect(_aegis(), _row([]))).is_equal(_aegis().description)


## The squad is the implicit subject of every line, so the one payload that lands on the other side
## names it - and a twist in the primary slot swaps the payoff without touching whose it is or when.
func test_an_enemy_scoped_item_names_the_side_its_payload_lands_on() -> void:
	assert_str(StoneText.describe_effect(_idol(), _row([]))).is_equal(_idol().description)
	assert_str(StoneText.describe(_idol(), _row([_gloom()]))).is_equal(
		"When an ally deals damage, apply 3 Gloom to all enemies."
	)


## An empower stone grows the mechanic and the cap it climbs to, because both are what the item is.
func test_an_empower_stone_grows_the_mechanic_and_its_cap() -> void:
	assert_str(StoneText.describe(_blade(), _row([_damage()]))).is_equal(
		"After you play a card, permanently gain +2 Damage (up to +12)."
	)


## A twist keeps the beat and swaps the payoff: the blade still answers a card being played, and what
## it pays is the stone's line rather than the one the catalogue authored.
func test_a_twist_stone_keeps_the_items_beat_and_swaps_its_payoff() -> void:
	assert_str(StoneText.describe(_blade(), _row([_regen()]))).is_equal(
		"After you play a card, heal 3."
	)


## A support stone only ever adds: the line it writes is the item's own beat with one more clause,
## never a second sentence about a different moment of the turn.
func test_a_support_stone_adds_to_the_beat_the_item_already_had() -> void:
	assert_str(StoneText.describe(_blade(), _row([null, _regen()]))).is_equal(
		"After you play a card, permanently gain +1 Damage (up to +8) and heal 1."
	)


## A support slot is additive even with the primary slot standing empty, which is the promise that
## makes an unfilled slot a decision rather than a hole.
func test_a_support_stone_with_an_empty_primary_leaves_the_item_its_own_beat() -> void:
	assert_str(StoneText.describe(_aegis(), _row([null, _gloom()]))).is_equal(
		"When an ally takes damage, gain 2 Shield and apply 1 Gloom to all enemies."
	)


## Two riders that pay the same thing add up instead of repeating: one clause, the summed amount.
func test_two_riders_of_one_kind_add_up() -> void:
	assert_str(StoneText.describe(_idol(), _row([null, _gloom(), _gloom()]))).contains(
		"apply 3 Gloom to all enemies"
	)


func test_an_echo_stone_states_the_second_chance_and_the_ceiling_it_raises() -> void:
	assert_str(StoneText.describe(_blade(), _row([_luck()]))).is_equal(
		"After you play a card, permanently gain +1 Damage (up to +12) (50% chance to trigger twice)."
	)


## What a proc has banked is a number, so it is drawn where every other number is - the stat row -
## rather than spliced into the sentence that describes the mechanic.
func test_a_line_states_the_mechanic_and_leaves_the_numbers_to_the_stat_row() -> void:
	var line: String = StoneText.describe(_blade(), _row([_damage()]))
	assert_bool(line.contains("Damage.")).is_false()
	assert_str(line).starts_with("After you play a card")


func test_a_stone_says_what_it_does_in_each_role() -> void:
	var luck: String = StoneText.describe_stone(_luck())
	assert_str(luck).contains("Primary: adds 50% chance to trigger twice and raises its cap by 50%.")
	assert_str(luck).contains("Support: adds 25% chance to trigger twice and raises its cap by 25%.")
	var regen: String = StoneText.describe_stone(_regen())
	assert_str(regen).contains("Primary: replaces this item's effect with heal 3.")
	assert_str(regen).contains("Support: also heal 1 when this item triggers.")


## An empower promotes itself differently in each role, because the two roles grow different depths - a
## line that promised "numbers" from the primary slot would be promising less than it delivers, and the
## other way round it would be promising an effect the support slot never touches.
func test_an_empower_promises_the_depth_its_role_grows() -> void:
	var damage: String = StoneText.describe_stone(_damage())
	assert_str(damage).contains("Primary: makes this item 50% stronger, its numbers and its effect.")
	assert_str(damage).contains("Support: makes this item's numbers 25% bigger.")


## A socket hover answers "what will this item read like", so it is the item's whole line with that
## stone already in the slot - not a sentence about the stone on its own.
func test_a_socket_hover_previews_the_item_with_that_stone_in_it() -> void:
	assert_str(StoneText.describe_socket(_blade(), _regen(), true, StoneEffect.SLOT_PRIMARY)).is_equal(
		"After you play a card, heal 3."
	)


## Every completed item the game ships promises a line in `items.json`, and the generator has to print
## that line back. A mechanic edit that forgets the copy - or copy that promises a mechanic the item
## does not have - fails here rather than reaching a player.
func test_every_shipped_completed_item_keeps_its_promise() -> void:
	var text: String = FileAccess.get_file_as_string(DataLoader.ITEMS_PATH)
	var parsed: Variant = JSON.parse_string(text)
	assert_bool(parsed is Dictionary).is_true()
	if not (parsed is Dictionary):
		return
	var shipped: Dictionary = parsed
	var empty: Array[ItemDefinition] = []
	for raw_id: Variant in shipped:
		var entry: Variant = shipped[raw_id]
		if not (entry is Dictionary):
			continue
		var fields: Dictionary = entry
		var definition: ItemDefinition = ItemDefinition.from_data(str(raw_id), fields)
		if not definition.has_item_effect():
			continue
		assert_str(StoneText.describe_effect(definition, empty)).override_failure_message(
			"shipped item %s promises a line its mechanic does not generate" % str(raw_id)
		).is_equal(definition.description)


## The pair a player actually reaches for: a regen stone in the warblade's primary slot keeps the
## blade's beat and pays the stone's line, because the beat belongs to the item and only the payoff
## changes hands.
func test_a_shipped_stone_swaps_the_payoff_without_moving_the_beat() -> void:
	var text: String = FileAccess.get_file_as_string(DataLoader.ITEMS_PATH)
	var parsed: Variant = JSON.parse_string(text)
	assert_bool(parsed is Dictionary).is_true()
	if not (parsed is Dictionary):
		return
	var catalogue: Dictionary = parsed
	var blade: ItemDefinition = _shipped("warblade", catalogue)
	var regen: ItemDefinition = _shipped("regen_stone", catalogue)
	assert_object(blade).is_not_null()
	assert_object(regen).is_not_null()
	if blade == null or regen == null:
		return
	var line: String = StoneText.describe(blade, _row([regen]))
	assert_str(line).starts_with("After you play a card")
	assert_bool(line.contains("Regeneration")).is_true()
	assert_bool(line.contains("Moxie")).is_false()
#endregion
