class_name StoneTextTest
extends GdUnitTestSuite
## Locks the wording the inventory panel draws for a socketed item.
##
## The line is generated from the compiled effect, so these cases are what keeps it honest: the scope
## stays implicit (`all allies` never `each ally`), the trigger is a sentence rather than a bracket in
## front of a verb, and a chance or a cap is stated where a player will look for it.

#region Fixtures
func _blade() -> ItemDefinition:
	return ItemDefinition.from_data("blade", {
		"display_name": "Blade", "description": "+6 Damage.", "tier": ItemDefinition.TIER_FINISHED,
		"shape": ["XX"], "recipe": ["shard"], "stone_slots": 3, "damage_dealt_flat": 6,
	})


func _stone(blocks: Dictionary) -> ItemDefinition:
	return ItemDefinition.from_data("stone", {
		"display_name": "Stone", "description": "Placed, it adds 1 Damage.",
		"tier": ItemDefinition.TIER_STONE, "shape": ["X"], "damage_dealt_flat": 1,
		"stone_effect": blocks,
	})


func _amplify() -> ItemDefinition:
	return _stone({"primary": {"op": StoneEffect.OP_AMPLIFY, "scale": 1.5}})


func _regen() -> ItemDefinition:
	return _stone({"primary": {
		"op": StoneEffect.OP_CONVERT, "to": StoneEffect.ACTION_HEAL, "side": "allies",
		"power_multiplier": 1, "trigger": StoneEffect.TRIGGER_TURN_START,
	}})


func _gloom() -> ItemDefinition:
	return _stone({"primary": {
		"op": StoneEffect.OP_CONVERT, "to": StoneEffect.ACTION_STATUS,
		"status_id": Unit.STATUS_GLOOM, "side": "enemies", "power_multiplier": 0.5,
	}})


func _luck() -> ItemDefinition:
	return _stone({"primary": {
		"op": StoneEffect.OP_ESCALATE, "trigger": StoneEffect.TRIGGER_ON_DAMAGE_TAKEN,
		"chance_percent": 15, "step": 2, "cap_scale": 2, "stat": StoneEffect.STAT_PRIMARY,
	}})


func _row(stones: Array[ItemDefinition]) -> Array[ItemDefinition]:
	var row: Array[ItemDefinition] = []
	row.append_array(stones)
	return row
#endregion

#region Public Methods
func test_an_item_with_no_stones_reads_its_authored_line() -> void:
	assert_str(StoneText.describe(_blade(), _row([]))).is_equal("+6 Damage.")


func test_an_amplify_stone_reads_as_a_bigger_number() -> void:
	assert_str(StoneText.describe(_blade(), _row([_amplify()]))).is_equal("+9 Damage.")


func test_a_convert_stone_reads_as_a_round_start_line() -> void:
	assert_str(StoneText.describe(_blade(), _row([_regen()]))).is_equal(
		"+6 Damage. Heal all allies for 6 at round start."
	)


func test_a_status_convert_reads_against_the_side_it_names() -> void:
	assert_str(StoneText.describe(_blade(), _row([_gloom()]))).is_equal(
		"+6 Damage. Apply 3 Gloom to all enemies at round start."
	)


## A proc states its chance, its step and its cap on the same line, because a number the item will
## keep growing is meaningless without the ceiling it grows to.
func test_a_growth_proc_states_its_chance_and_its_cap() -> void:
	assert_str(StoneText.describe(_blade(), _row([_luck()]))).is_equal(
		"+6 Damage. When an ally takes damage, permanently gain +2 Damage (up to +12) (15% chance)."
	)


func test_an_echo_stone_states_the_second_chance_it_adds() -> void:
	var echo: ItemDefinition = _stone({
		"secondary": {"op": StoneEffect.OP_ECHO, "chance_percent": 35, "proc_chance": 10,
			"cap_percent": 50},
	})
	var line: String = StoneText.describe(_blade(), _row([_luck(), echo]))
	assert_str(line).contains("(35% chance to trigger twice)")
	assert_str(line).contains("(25% chance)")


## A permanent number a proc banked is part of what the item does now, so the line grows with it.
func test_a_banked_number_shows_in_the_line() -> void:
	var bank: Dictionary = {"stat:damage_dealt_flat": 4}
	var line: String = StoneText.describe(_blade(), _row([_amplify()]), bank)
	assert_str(line).starts_with("+13 Damage.")


func test_a_stone_says_what_it_does_in_each_role() -> void:
	var words: String = StoneText.describe_stone(_luck())
	assert_str(words).contains("Primary:")
	assert_str(StoneText.describe_stone(_regen())).contains("Primary: re-expresses")
#endregion
