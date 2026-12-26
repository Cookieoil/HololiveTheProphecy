class_name TooltipSettingsTest
extends GdUnitTestSuite
## Locks the TooltipSettings record and the TooltipProfile mirror the hover slab reads.

const PATH: String = "user://_tooltip_settings_test.json"


func after_test() -> void:
	TooltipProfile.reset()


func test_shipped_record_is_the_normal_delay_with_every_hint_on() -> void:
	var settings: TooltipSettings = TooltipSettings.new(PATH)
	assert_float(settings.hover_delay_sec).is_equal(TooltipSettings.DEFAULT_DELAY)
	assert_bool(settings.minimal).is_false()
	assert_bool(settings.is_shipped()).is_true()
	assert_int(settings.delay_index()).is_equal(1)


func test_a_value_between_stops_snaps_to_the_nearer_one() -> void:
	var settings: TooltipSettings = TooltipSettings.new(PATH)
	settings.set_hover_delay(0.5)
	assert_float(settings.hover_delay_sec).is_equal(0.45)
	settings.set_hover_delay(0.9)
	assert_float(settings.hover_delay_sec).is_equal(0.85)
	assert_str(TooltipSettings.label_for(0.0)).is_equal("Instant")
	assert_str(TooltipSettings.label_for(0.85)).is_equal("Relaxed")


func test_a_snapshot_round_trips_and_a_foreign_value_falls_back() -> void:
	var settings: TooltipSettings = TooltipSettings.new(PATH)
	settings.set_hover_delay(0.85)
	settings.set_minimal(true)
	var snapshot: Dictionary = settings.to_dict()

	var restored: TooltipSettings = TooltipSettings.new(PATH)
	restored.apply_dict(snapshot)
	assert_float(restored.hover_delay_sec).is_equal(0.85)
	assert_bool(restored.minimal).is_true()

	var guarded: TooltipSettings = TooltipSettings.new(PATH)
	guarded.apply_dict({"hover_delay_sec": "soon", "minimal": "yes"})
	assert_float(guarded.hover_delay_sec).is_equal(TooltipSettings.DEFAULT_DELAY)
	assert_bool(guarded.minimal).is_false()


func test_the_profile_mirrors_the_record_and_resets() -> void:
	var settings: TooltipSettings = TooltipSettings.new(PATH)
	settings.set_hover_delay(0.0)
	settings.set_minimal(true)
	TooltipProfile.apply(settings)
	assert_float(TooltipProfile.hover_delay_sec).is_equal(0.0)
	assert_bool(TooltipProfile.minimal).is_true()

	TooltipProfile.reset()
	assert_float(TooltipProfile.hover_delay_sec).is_equal(TooltipSettings.DEFAULT_DELAY)
	assert_bool(TooltipProfile.minimal).is_false()
