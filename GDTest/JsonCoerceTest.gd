class_name JsonCoerceTest
extends GdUnitTestSuite
## Pins the JSON coercion contract shared by loaders, serializers and settings records.

#region Coercion
func test_to_int_reads_ints_floats_bools_and_numeric_strings() -> void:
	assert_int(JsonCoerce.to_int(7)).is_equal(7)
	assert_int(JsonCoerce.to_int(7.9)).is_equal(7)
	assert_int(JsonCoerce.to_int(true)).is_equal(1)
	assert_int(JsonCoerce.to_int(false)).is_equal(0)
	assert_int(JsonCoerce.to_int("12")).is_equal(12)
	assert_int(JsonCoerce.to_int("3.7")).is_equal(3)


func test_to_int_falls_back_on_unreadable_values() -> void:
	assert_int(JsonCoerce.to_int("nope", -1)).is_equal(-1)
	assert_int(JsonCoerce.to_int(null, 5)).is_equal(5)


func test_plain_and_number_coercion_reject_the_other_shapes() -> void:
	assert_int(JsonCoerce.to_int_plain("12", -1)).is_equal(12)
	assert_int(JsonCoerce.to_int_plain("3.7", -1)).is_equal(-1)
	assert_int(JsonCoerce.to_int_plain(true, -1)).is_equal(-1)
	assert_int(JsonCoerce.to_int_number(4.9, -1)).is_equal(4)
	assert_int(JsonCoerce.to_int_number("4", -1)).is_equal(-1)


func test_to_bool_handles_numbers_and_only_strict_handles_bools() -> void:
	assert_bool(JsonCoerce.to_bool(0, true)).is_false()
	assert_bool(JsonCoerce.to_bool(0.0, true)).is_false()
	assert_bool(JsonCoerce.to_bool(2, false)).is_true()
	assert_bool(JsonCoerce.to_bool(0.000001, true)).is_false()
	assert_bool(JsonCoerce.to_bool("true", false)).is_false()
	assert_bool(JsonCoerce.to_bool_strict(true, false)).is_true()
	assert_bool(JsonCoerce.to_bool_strict(1, false)).is_false()
#endregion
