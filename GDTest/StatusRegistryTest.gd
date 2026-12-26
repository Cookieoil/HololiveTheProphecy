class_name StatusRegistryTest
extends GdUnitTestSuite
## Locks `Core/StatusRegistry.gd`: the lazy read of `statuses.json`, the typed accessors, the
## `set_defs()`/`reset()` test seam, and the schema rule `validate()` applies.

func after_test() -> void:
	StatusRegistry.reset()


func test_the_shipped_file_names_regeneration_and_gloom() -> void:
	assert_bool(StatusRegistry.has_status("regeneration")).is_true()
	assert_bool(StatusRegistry.has_status("gloom")).is_true()
	assert_bool(StatusRegistry.has_status("brand_new_status")).is_false()


func test_the_typed_accessors_read_the_shipped_values() -> void:
	assert_int(StatusRegistry.get_def_int("regeneration", "tick_amount", 0)).is_equal(3)
	assert_int(StatusRegistry.get_def_int("gloom", "tick_amount", 0)).is_equal(1)
	assert_bool(StatusRegistry.get_def_bool("gloom", "is_debuff", false)).is_true()
	assert_bool(StatusRegistry.get_def_bool("regeneration", "is_debuff", true)).is_false()
	assert_str(StatusRegistry.get_def_string("gloom", "count_mode", "")).is_equal("stacks")
	assert_str(StatusRegistry.get_def_string("regeneration", "count_mode", "")).is_equal("duration")


func test_an_unknown_id_reads_the_fallback() -> void:
	assert_int(StatusRegistry.get_def_int("mystery", "tick_amount", 7)).is_equal(7)
	assert_bool(StatusRegistry.get_def_bool("mystery", "is_debuff", true)).is_true()
	assert_str(StatusRegistry.get_def_string("mystery", "count_mode", "stacks")).is_equal("stacks")
	assert_bool(StatusRegistry.get_def("mystery").is_empty()).is_true()


func test_set_defs_replaces_the_cache_and_reset_drops_it() -> void:
	StatusRegistry.set_defs({"fixture": {"is_debuff": true, "count_mode": "stacks"}})
	assert_bool(StatusRegistry.has_status("fixture")).is_true()
	assert_bool(StatusRegistry.has_status("gloom")).is_false()
	StatusRegistry.reset()
	assert_bool(StatusRegistry.has_status("fixture")).is_false()
	assert_bool(StatusRegistry.has_status("gloom")).is_true()


func test_validate_accepts_the_shipped_file() -> void:
	assert_int(StatusRegistry.validate(StatusRegistry.all_defs()).size()).is_equal(0)


func test_validate_rejects_a_malformed_entry() -> void:
	var problems: PackedStringArray = StatusRegistry.validate({
		"bad": {"is_debuff": "yes", "count_mode": "forever", "tick_kind": "explode"},
	})
	assert_int(problems.size()).is_greater(2)


func test_validate_rejects_a_non_positive_tick_amount() -> void:
	var problems: PackedStringArray = StatusRegistry.validate({
		"bad": {"is_debuff": false, "count_mode": "stacks", "tick_kind": "damage", "tick_amount": 0},
	})
	assert_int(problems.size()).is_equal(1)
