class_name JsonCoerce
extends RefCounted
## Typed JSON coercion helpers shared by loaders, save serializers and settings records.

#region Public Methods
## Coerces a JSON scalar to int, accepting bool and numeric strings; else `fallback`.
static func to_int(value: Variant, fallback: int = 0) -> int:
	if value is int:
		var int_value: int = value
		return int_value
	if value is float:
		var float_value: float = value
		return int(float_value)
	if value is bool:
		var bool_value: bool = value
		return 1 if bool_value else 0
	if value is String:
		var text: String = value
		if text.is_valid_int():
			return text.to_int()
		if text.is_valid_float():
			return int(text.to_float())
	return fallback


## Coerces int, float or an integer string to int; anything else returns `fallback`.
static func to_int_plain(value: Variant, fallback: int) -> int:
	if value is int:
		var int_value: int = value
		return int_value
	if value is float:
		var float_value: float = value
		return int(float_value)
	if value is String:
		var text: String = value
		if text.is_valid_int():
			return text.to_int()
	return fallback


## Coerces int or float to int; any other type returns `fallback`.
static func to_int_number(value: Variant, fallback: int) -> int:
	if value is int:
		var int_value: int = value
		return int_value
	if value is float:
		var float_value: float = value
		return int(float_value)
	return fallback


## Coerces a bool or non-zero number to bool; other types return `fallback`.
static func to_bool(value: Variant, fallback: bool) -> bool:
	if value is bool:
		var bool_value: bool = value
		return bool_value
	if value is int:
		var int_value: int = value
		return int_value != 0
	if value is float:
		var float_value: float = value
		return not is_zero_approx(float_value)
	return fallback


## Coerces a bool to bool; any non-bool value returns `fallback`.
static func to_bool_strict(value: Variant, fallback: bool) -> bool:
	if value is bool:
		var bool_value: bool = value
		return bool_value
	return fallback
#endregion
