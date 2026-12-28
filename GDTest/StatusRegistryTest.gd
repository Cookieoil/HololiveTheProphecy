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


## A fractional amount is a data error, not the floor the tick loop would silently apply.
func test_validate_rejects_a_fractional_tick_amount() -> void:
	var problems: PackedStringArray = StatusRegistry.validate({
		"bad": {"is_debuff": false, "count_mode": "stacks", "tick_kind": "damage", "tick_amount": 2.5},
	})
	assert_int(problems.size()).is_equal(1)
	assert_str(problems[0]).contains("tick_amount")


## A misspelled key would otherwise be ignored, and the status would silently tick nothing.
func test_validate_rejects_an_unknown_key() -> void:
	var problems: PackedStringArray = StatusRegistry.validate({
		"bad": {
			"is_debuff": true, "count_mode": "stacks",
			"tick_kind": "damage", "tick_amount": 1, "tick_scaled": "per_stack",
		},
	})
	assert_int(problems.size()).is_equal(1)
	assert_str(problems[0]).contains("tick_scaled")


## `Unit` looks a status up by its lowered, trimmed id, so any other spelling would validate
## and then never match the status the data declared.
func test_validate_rejects_an_id_that_is_not_normalized() -> void:
	var problems: PackedStringArray = StatusRegistry.validate({
		" Gloom ": {"is_debuff": true, "count_mode": "stacks", "tick_kind": "damage", "tick_amount": 1},
	})
	assert_int(problems.size()).is_equal(1)
	assert_str(problems[0]).contains("lowercase")


func test_validate_rejects_tick_fields_without_a_tick_kind() -> void:
	var problems: PackedStringArray = StatusRegistry.validate({
		"bad": {"is_debuff": true, "count_mode": "stacks", "tick_amount": 2},
	})
	assert_int(problems.size()).is_equal(1)
	assert_str(problems[0]).contains("tick_amount")


func test_validate_allows_the_modifier_keys_a_status_may_declare() -> void:
	var def: Dictionary = {
		"is_debuff": true, "count_mode": "stacks", "tick_kind": "damage", "tick_amount": 1,
	}
	def[ModifierKeys.stage_key(ModifierKeys.PREFIX_DAMAGE_TAKEN, ModifierKeys.KEY_MULTIPLIER)] = 1.5
	def[ModifierKeys.KEY_SCALE_PER_STACK] = true

	var problems: PackedStringArray = StatusRegistry.validate({"fine": def})

	assert_str("\n".join(problems)).is_equal("")


## A read that cannot happen must not leave an empty table cached as the truth: the next
## lookup has to retry the file, and the failure is pushed as an error naming the path.
func test_a_failed_read_does_not_cache_an_empty_table() -> void:
	StatusRegistry.reset()

	var loaded: bool = StatusRegistry.load_from("res://Data/json/no_such_statuses.json")

	assert_bool(loaded).is_false()
	assert_bool(StatusRegistry.has_status("gloom")).is_true()


## A file that parses to an empty object is not a usable table either: the read reports and
## leaves the cache unloaded, the same way `DataLoader._build_statuses()` refuses it.
func test_an_empty_statuses_object_is_not_cached_as_a_table() -> void:
	StatusRegistry.reset()
	var empty_path: String = "user://empty_statuses.json"
	var writer: FileAccess = FileAccess.open(empty_path, FileAccess.WRITE)
	assert_object(writer).is_not_null()
	if writer == null:
		return
	writer.store_string("{}")
	writer.close()

	var loaded: bool = StatusRegistry.load_from(empty_path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(empty_path))

	assert_bool(loaded).is_false()
	assert_bool(StatusRegistry.has_status("gloom")).is_true()


## `all_defs()` hands the cached dictionary out, so a reset must drop it rather than empty it:
## a caller that kept the result keeps its snapshot instead of losing every definition.
func test_reset_drops_the_dictionary_instead_of_emptying_a_shared_one() -> void:
	var held: Dictionary = StatusRegistry.all_defs()
	var count: int = held.size()
	assert_int(count).is_greater(0)

	StatusRegistry.reset()

	assert_int(held.size()).is_equal(count)


## `DataLoader` seeds the registry from the same parsed dictionary it stores on the database, so
## a reload cannot leave combat ticking values the database no longer carries.
func test_a_data_reload_seeds_the_registry_from_the_database() -> void:
	StatusRegistry.set_defs({"fixture": {"is_debuff": false, "count_mode": "stacks"}})
	DataLoader.reload()

	var database: GameDatabase = DataLoader.load_database()

	assert_bool(StatusRegistry.has_status("fixture")).is_false()
	assert_int(StatusRegistry.get_def_int("regeneration", "tick_amount", 0)).is_equal(3)
	assert_int(StatusRegistry.get_def_int("gloom", "tick_amount", 0)).is_equal(1)
	assert_str(StatusRegistry.get_def_string("gloom", "tick_kind", "")).is_equal("damage")
	assert_int(StatusRegistry.all_defs().size()).is_equal(database.statuses.size())
	assert_int(StatusRegistry.all_defs().size()).is_equal(2)
