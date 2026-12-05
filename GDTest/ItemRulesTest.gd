class_name ItemRulesTest
extends GdUnitTestSuite
## Locks every rule the game-data gate enforces on `items.json` and on the bag `config.json`
## declares (Tools/ItemRules.gd): the shape an author draws, the recipe that has to be payable, the
## modifier vocabulary the pipeline actually reads, and the grant a run starts with.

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
	assert_str(_errors({"x": _entry({"tier": "finished"})})).contains(
		"a finished item needs a non-empty 'recipe'"
	)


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
	assert_str(_errors({"x": entry})).contains("declares no modifier")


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


## Two items with the same name are two items a player cannot tell apart on a card, a stash chip or a
## socket tooltip. The placeholder pass numbers them "item N", and this is what keeps that numbering
## honest while it is in place.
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


# The shipped catalogue, parsed the way `DataLoader` reads it.
func _shipped() -> Dictionary:
	var text: String = FileAccess.get_file_as_string(DataLoader.ITEMS_PATH)
	var parsed: Variant = JSON.parse_string(text)
	assert_bool(parsed is Dictionary).is_true()
	if parsed is Dictionary:
		var shipped: Dictionary = parsed
		return shipped
	return {}

