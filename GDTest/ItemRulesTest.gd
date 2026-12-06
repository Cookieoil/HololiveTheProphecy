class_name ItemRulesTest
extends GdUnitTestSuite
## Locks every rule the game-data gate enforces on `items.json` and on the bag `config.json`
## declares (Tools/ItemRules.gd): the shape an author draws, the recipe that has to be payable, the
## modifier vocabulary the pipeline actually reads, the line between a fragment and a completed item,
## and the grant a run starts with.

func _entry(overrides: Dictionary = {}) -> Dictionary:
	var entry: Dictionary = {
		"display_name": "Shard",
		"description": "d",
		"tier": "component",
		"shape": ["X"],
		"damage_dealt_flat": 1,
	}
	for key: Variant in overrides:
		entry[key] = overrides[key]
	return entry


func _finished(overrides: Dictionary = {}) -> Dictionary:
	var entry: Dictionary = _entry({
		"display_name": "Blade",
		"tier": ItemDefinition.TIER_FINISHED,
		"recipe": ["shard"],
		"stone_slots": 3,
		"item_effect": {"trigger": "turn_start", "action": "heal", "amount": 2, "side": "allies"},
	})
	for key: Variant in overrides:
		entry[key] = overrides[key]
	return entry


func _stone(blocks: Dictionary) -> Dictionary:
	return _entry({
		"display_name": "Stone",
		"tier": ItemDefinition.TIER_STONE,
		"stone_effect": blocks,
	})


# One finished item beside the fragment its recipe eats, so a case can assert what it meant to
# assert instead of tripping over an unpaid recipe on the way.
func _with_shard(entry: Dictionary) -> Dictionary:
	return {"shard": _entry(), "x": entry}


func _effect(block: Dictionary) -> Dictionary:
	return _with_shard(_finished({"item_effect": block}))


func _errors(definitions: Dictionary, config: Dictionary = {}) -> String:
	return _messages(ItemRules.check(definitions, config), "errors")


func _warnings(definitions: Dictionary, config: Dictionary = {}) -> String:
	return _messages(ItemRules.check(definitions, config), "warnings")


func _messages(report: Dictionary, key: String) -> String:
	var raw: Variant = report.get(key, [])
	if not (raw is Array):
		return ""
	var entries: Array = raw
	var parts: PackedStringArray = PackedStringArray()
	for message: Variant in entries:
		parts.append(str(message))
	return "\n".join(parts)


func test_the_shipped_catalogue_passes() -> void:
	var text: String = FileAccess.get_file_as_string(DataLoader.ITEMS_PATH)
	var parsed: Variant = JSON.parse_string(text)
	assert_bool(parsed is Dictionary).is_true()
	if not (parsed is Dictionary):
		return
	var shipped: Dictionary = parsed
	assert_str(_errors(shipped, {"starting_items": ["whetstone", "banner"]})).is_empty()
	assert_str(_warnings(shipped, {"starting_items": ["whetstone"]})).is_empty()


func test_an_unknown_tier_is_an_error() -> void:
	assert_str(_errors({"x": _entry({"tier": "mythic"})})).contains("unknown tier 'mythic'")


func test_an_unknown_component_is_an_error() -> void:
	var items: Dictionary = {
		"blade": _entry({"tier": "finished", "recipe": ["ghost"]}),
	}
	assert_str(_errors(items)).contains("recipe names unknown item 'ghost'")


func test_a_recipe_that_reaches_itself_is_an_error() -> void:
	var items: Dictionary = {
		"a": _entry({"tier": "finished", "recipe": ["b"]}),
		"b": _entry({"tier": "finished", "recipe": ["a"]}),
	}
	assert_str(_errors(items)).contains("recipe cycle")


func test_a_component_must_not_declare_a_recipe() -> void:
	assert_str(_errors({"x": _entry({"recipe": ["other"]})})).contains(
		"a component must not declare a 'recipe'"
	)


func test_a_finished_item_needs_a_recipe() -> void:
	assert_str(_errors(_with_shard(_finished({"recipe": []})))).contains(
		"a finished item needs a non-empty 'recipe'"
	)


func test_a_finished_item_needs_a_mechanic_of_its_own() -> void:
	var entry: Dictionary = _finished()
	entry.erase("item_effect")
	assert_str(_errors(_with_shard(entry))).contains("a finished item must declare 'item_effect'")


func test_a_fragment_may_not_declare_a_mechanic() -> void:
	var entry: Dictionary = _entry({
		"item_effect": {"trigger": "turn_start", "action": "heal", "amount": 2},
	})
	assert_str(_errors({"x": entry})).contains("only a finished item may declare 'item_effect'")


func test_a_fragment_may_not_offer_a_socket() -> void:
	var entry: Dictionary = _entry({"stone_slots": 1})
	assert_str(_errors({"x": entry})).contains("only a finished item may offer a stone slot")


func test_a_mechanic_key_the_engine_never_reads_is_an_error() -> void:
	assert_str(_errors(_effect({
		"trigger": "turn_start", "action": "heal", "amount": 2, "when": "sometimes",
	}))).contains("unknown key 'when'")


func test_a_mechanic_must_name_its_beat() -> void:
	assert_str(_errors(_effect({"action": "heal", "amount": 2}))).contains("missing 'trigger'")


func test_a_mechanic_must_name_a_beat_the_game_announces() -> void:
	assert_str(_errors(_effect({
		"trigger": "on_sneeze", "action": "heal", "amount": 2,
	}))).contains("unknown trigger 'on_sneeze'")


func test_a_mechanic_that_pays_out_needs_an_amount() -> void:
	assert_str(_errors(_effect({"trigger": "turn_start", "action": "heal"}))).contains(
		"missing 'amount'"
	)


func test_a_mechanic_that_grows_needs_its_step_and_its_ceiling() -> void:
	assert_str(_errors(_effect({
		"trigger": "card_played", "action": "permanent_stat", "step": 1,
	}))).contains("missing 'cap'")
	assert_str(_errors(_effect({
		"trigger": "card_played", "action": "permanent_stat", "cap": 4,
	}))).contains("missing 'step'")


func test_a_mechanic_must_grow_a_number_that_exists() -> void:
	assert_str(_errors(_effect({
		"trigger": "card_played", "action": "permanent_stat", "step": 1, "cap": 4, "stat": "luck",
	}))).contains("unknown stat 'luck'")


func test_a_status_mechanic_must_name_a_shipped_status() -> void:
	assert_str(_errors(_effect({
		"trigger": "on_damage_dealt", "action": "status", "status_id": "doom", "amount": 1,
	}))).contains("unknown status_id 'doom'")


func test_a_mechanic_chance_outside_the_die_is_an_error() -> void:
	assert_str(_errors(_effect({
		"trigger": "turn_start", "action": "heal", "amount": 2, "chance_percent": 150,
	}))).contains("must be between 1 and 100")


func test_a_mechanic_must_pay_a_side_the_game_has() -> void:
	assert_str(_errors(_effect({
		"trigger": "turn_start", "action": "heal", "amount": 2, "side": "both",
	}))).contains("unknown side 'both'")


func test_a_shape_row_may_only_hold_a_cell_or_a_gap() -> void:
	assert_str(_errors({"x": _entry({"shape": ["X?"]})})).contains("shape row 0 holds '?'")


func test_a_shape_that_covers_nothing_is_an_error() -> void:
	assert_str(_errors({"x": _entry({"shape": [".."]})})).contains("covers no cell")


func test_an_unknown_key_is_a_warning_not_a_silent_no_op() -> void:
	assert_str(_warnings({"x": _entry({"damage_dealt_flat_typo": 1})})).contains(
		"unknown key 'damage_dealt_flat_typo'"
	)


func test_a_multiplier_of_zero_is_an_error() -> void:
	assert_str(_errors({"x": _entry({"damage_dealt_multiplier": 0})})).contains(
		"must be greater than 0"
	)


func test_an_item_that_changes_nothing_is_an_error() -> void:
	var entry: Dictionary = _entry()
	entry.erase("damage_dealt_flat")
	assert_str(_errors({"x": entry})).contains("declares nothing")


## A fragment's line is its stat row, so its prose may be empty - but an item that has a mechanic has
## to describe it, because that sentence is the only place the mechanic is written down.
func test_a_mechanic_needs_the_line_that_describes_it() -> void:
	assert_str(_errors({"x": _entry({"description": ""})})).is_empty()
	assert_str(_errors(_with_shard(_finished({"description": ""})))).contains(
		"needs a 'description'"
	)


func test_a_grant_naming_no_item_is_an_error() -> void:
	var config: Dictionary = {"starting_items": ["ghost"]}
	assert_str(_errors({"x": _entry()}, config)).contains("unknown item 'ghost'")


func test_a_bag_size_outside_the_drawable_range_is_an_error() -> void:
	var config: Dictionary = {"inventory_width": 40}
	assert_str(_errors({"x": _entry()}, config)).contains("'inventory_width' must be between 1 and")


## Every number the inventory ships is additive. A multiplier on an item scales the stat instead of
## adding to it, and the window has no way to say "x1.10" that reads as the plain bonus beside it - so
## an item that declares one is a stat a player will misread.
func test_no_shipped_item_scales_a_stat() -> void:
	var shipped: Dictionary = _shipped()
	var scaling: PackedStringArray = PackedStringArray()
	for raw_id: Variant in shipped:
		var entry: Variant = shipped[raw_id]
		if not (entry is Dictionary):
			continue
		var fields: Dictionary = entry
		for raw_key: Variant in fields:
			if str(raw_key).ends_with(ModifierKeys.KEY_MULTIPLIER):
				scaling.append("%s.%s" % [str(raw_id), str(raw_key)])
	assert_int(scaling.size()).override_failure_message(
		"these items scale instead of adding: %s" % ", ".join(scaling)
	).is_equal(0)


## Two items with the same name are two items a player cannot tell apart on a card or a stash chip.
## The placeholder pass numbers them "item N", and this is what keeps that numbering honest while it
## is in place.
func test_every_shipped_item_has_its_own_name() -> void:
	var shipped: Dictionary = _shipped()
	var seen: Dictionary = {}
	for raw_id: Variant in shipped:
		var entry: Variant = shipped[raw_id]
		if not (entry is Dictionary):
			continue
		var fields: Dictionary = entry
		seen[str(fields.get("display_name", ""))] = str(raw_id)
	assert_int(seen.size()).override_failure_message(
		"two shipped items share a display_name"
	).is_equal(shipped.size())


## The shipped catalogue has to use the full socket row: a finished item that offers fewer slots than
## `MAX_STONE_SLOTS` cannot be built into a three-stone combination, and the whole point of the row is
## that a player can stack a primary twist with two supports.
func test_every_shipped_finished_item_offers_the_full_socket_row() -> void:
	var shipped: Dictionary = _shipped()
	for raw_id: Variant in shipped:
		var entry: Variant = shipped[raw_id]
		if not (entry is Dictionary):
			continue
		var fields: Dictionary = entry
		if str(fields.get("tier", "")) != ItemDefinition.TIER_FINISHED:
			continue
		assert_int(ModifierKeys.count(fields.get("stone_slots", 0))).override_failure_message(
			"shipped finished item %s does not offer the full socket row" % str(raw_id)
		).is_equal(ItemDefinition.MAX_STONE_SLOTS)


## A completed item is bought for its mechanic, so the shipped catalogue has to give every one of
## them a mechanic. This is the rule that stops a "finished" item from being a bigger component.
func test_every_shipped_finished_item_has_a_mechanic() -> void:
	var shipped: Dictionary = _shipped()
	var missing: PackedStringArray = PackedStringArray()
	for raw_id: Variant in shipped:
		var entry: Variant = shipped[raw_id]
		if not (entry is Dictionary):
			continue
		var fields: Dictionary = entry
		if str(fields.get("tier", "")) != ItemDefinition.TIER_FINISHED:
			continue
		var definition: ItemDefinition = ItemDefinition.from_data(str(raw_id), fields)
		if not definition.has_item_effect():
			missing.append(str(raw_id))
	assert_int(missing.size()).override_failure_message(
		"shipped finished items without a mechanic: %s" % ", ".join(missing)
	).is_equal(0)


## A stone names a trigger only when it rewrites the mechanic - a `twist` in the primary slot - and
## every other block rides the beat its host already reacts to, which is what keeps a socket reading
## as a change to the item rather than as a second item in the same slot.
func test_no_shipped_stone_owners_a_trigger_outside_a_twist() -> void:
	var shipped: Dictionary = _shipped()
	var owning: PackedStringArray = PackedStringArray()
	for raw_id: Variant in shipped:
		var entry: Variant = shipped[raw_id]
		if not (entry is Dictionary):
			continue
		var fields: Dictionary = entry
		var raw: Variant = fields.get(ItemDefinition.KEY_STONE_EFFECT, null)
		if not (raw is Dictionary):
			continue
		var blocks: Dictionary = raw
		for raw_role: Variant in blocks:
			var block: Variant = blocks[raw_role]
			if not (block is Dictionary):
				continue
			var rider: Dictionary = block
			if not rider.has(StoneEffect.KEY_TRIGGER):
				continue
			var op: String = str(rider.get(StoneEffect.KEY_OP, "")).strip_edges().to_lower()
			if op == StoneEffect.OP_TWIST and str(raw_role) == ItemDefinition.KEY_STONE_PRIMARY:
				continue
			owning.append("%s.%s" % [str(raw_id), str(raw_role)])
	assert_int(owning.size()).override_failure_message(
		"shipped stones that name a trigger outside a primary twist: %s" % ", ".join(owning)
	).is_equal(0)


func test_a_stone_block_must_name_a_known_operator() -> void:
	var items: Dictionary = {"x": _stone({"primary": {"op": "transmogrify"}})}
	assert_str(_errors(items)).contains("unknown operator 'transmogrify'")


## The roles differ in kind: only the primary slot writes the mechanic, so a support block that
## named a `twist` is refused - a socket that rewrote the beat from a support slot would undo the
## twist above it.
func test_a_support_slot_may_not_rewrite_the_mechanic() -> void:
	var items: Dictionary = {"x": _stone({"secondary": {
		"op": StoneEffect.OP_TWIST, "trigger": StoneEffect.TRIGGER_TURN_START,
		"action": StoneEffect.ACTION_HEAL, "amount": 2,
	}})}
	assert_str(_errors(items)).contains("the support slot takes")


## ...and the primary slot is the one that writes it, so a block that only adds (`ride`) is refused
## there: a twist that twists nothing is a slot a player paid for and did not get.
func test_a_primary_slot_may_not_only_add_to_the_mechanic() -> void:
	var items: Dictionary = {"x": _stone({"primary": {
		"op": StoneEffect.OP_RIDE, "action": StoneEffect.ACTION_HEAL, "amount": 2,
	}})}
	assert_str(_errors(items)).contains("the primary slot takes")


## A twist replaces the mechanic, so it has to say when it now fires; every other operator rides the
## trigger its item already has and must not name one.
func test_only_a_twist_block_names_a_trigger() -> void:
	var missing: Dictionary = {"x": _stone({"primary": {
		"op": StoneEffect.OP_TWIST, "action": StoneEffect.ACTION_HEAL, "amount": 2,
	}})}
	assert_str(_errors(missing)).contains("missing 'trigger'")
	var borrowed: Dictionary = {"x": _stone({"primary": {
		"op": StoneEffect.OP_EMPOWER, "scale": 1.5, "trigger": StoneEffect.TRIGGER_TURN_START,
	}})}
	assert_str(_errors(borrowed)).contains("only a 'twist' block names a 'trigger'")


## A twist may lift the item's own numbers along with its mechanic, but "bigger" has to mean bigger.
func test_a_twist_scale_must_grow_the_item() -> void:
	var items: Dictionary = {"x": _stone({"primary": {
		"op": StoneEffect.OP_TWIST, "trigger": StoneEffect.TRIGGER_TURN_START,
		"action": StoneEffect.ACTION_HEAL, "amount": 2, "scale": 1.0,
	}})}
	assert_str(_errors(items)).contains("must be greater than 1")


func test_an_empower_block_is_sized_by_the_key_its_role_uses() -> void:
	var primary: Dictionary = {"x": _stone({"primary": {
		"op": StoneEffect.OP_EMPOWER, "percent": 25,
	}})}
	assert_str(_errors(primary)).contains("is sized by 'scale', not 'percent'")
	var support: Dictionary = {"x": _stone({"secondary": {
		"op": StoneEffect.OP_EMPOWER, "percent": 0,
	}})}
	assert_str(_errors(support)).contains("must be greater than 0")


func test_an_empower_block_must_state_its_size() -> void:
	var items: Dictionary = {"x": _stone({"secondary": {"op": StoneEffect.OP_EMPOWER}})}
	assert_str(_errors(items)).contains("has to name 'percent'")


func test_a_ride_block_must_name_a_known_payload() -> void:
	var items: Dictionary = {"x": _stone({"secondary": {
		"op": StoneEffect.OP_RIDE, "action": "teleport", "amount": 1,
	}})}
	assert_str(_errors(items)).contains("unknown 'action' 'teleport'")


func test_a_ride_block_must_name_its_amount() -> void:
	var items: Dictionary = {"x": _stone({"secondary": {
		"op": StoneEffect.OP_RIDE, "action": StoneEffect.ACTION_HEAL,
	}})}
	assert_str(_errors(items)).contains("missing 'amount'")


func test_a_ride_status_must_name_a_shipped_status() -> void:
	var items: Dictionary = {"x": _stone({"secondary": {
		"op": StoneEffect.OP_RIDE, "action": StoneEffect.ACTION_STATUS, "status_id": "doom", "amount": 1,
	}})}
	assert_str(_errors(items)).contains("unknown status_id 'doom'")


func test_an_echo_block_must_name_the_chance_it_adds() -> void:
	var items: Dictionary = {"x": _stone({"primary": {"op": StoneEffect.OP_ECHO, "cap_percent": 50}})}
	assert_str(_errors(items)).contains("has to name 'twice_percent'")


func test_an_echo_block_must_add_at_least_one_percent() -> void:
	var items: Dictionary = {"x": _stone({"primary": {
		"op": StoneEffect.OP_ECHO, "twice_percent": 0,
	}})}
	assert_str(_errors(items)).contains("must be at least 1")


func test_only_a_stone_may_declare_an_operator_block() -> void:
	var entry: Dictionary = _entry({
		"stone_effect": {"primary": {"op": StoneEffect.OP_EMPOWER, "scale": 1.5}},
	})
	assert_str(_errors({"x": entry})).contains("only a stone may declare 'stone_effect'")


# The shipped catalogue, parsed the way `DataLoader` reads it.
func _shipped() -> Dictionary:
	var text: String = FileAccess.get_file_as_string(DataLoader.ITEMS_PATH)
	var parsed: Variant = JSON.parse_string(text)
	assert_bool(parsed is Dictionary).is_true()
	if parsed is Dictionary:
		var shipped: Dictionary = parsed
		return shipped
	return {}

