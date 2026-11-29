class_name ColorUtilsTest
extends GdUnitTestSuite
## Locks the colour helper down as a `class_name` static utility rather than an
## autoload: as an autoload every `ColorUtils.colorize(...)` in the codebase was a
## static call on an instance, which the engine flagged 78 times a run.


func test_tags_come_from_the_type_itself() -> void:
	assert_str(ColorUtils.colorize("x", ColorUtils.COLOR_HP)).is_equal("[color=#FFA500]x[/color]")
	assert_str(ColorUtils.stat_value(7)).is_equal("[color=#FFA500]7[/color]")
	assert_str(ColorUtils.stat_value(4, "shield")).is_equal("[color=#00BFFF]4[/color]")
	assert_str(ColorUtils.unit_name("Nerissa", true)).is_equal("[color=#00FF00]Nerissa[/color]")
	assert_str(ColorUtils.unit_name("Boss", false)).is_equal("[color=#FF4444]Boss[/color]")
	assert_str(ColorUtils.card_value(3)).is_equal("[color=#FFFF00]3[/color]")


func test_it_is_not_registered_as_an_autoload() -> void:
	assert_bool(ProjectSettings.has_setting("autoload/ColorUtils")).is_false()


func test_it_is_a_refcounted_helper_not_a_node() -> void:
	assert_bool(ColorUtils.new() is RefCounted).is_true()
