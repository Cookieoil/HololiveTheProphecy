class_name TooltipSettingsTest
extends GdUnitTestSuite
## Locks the TooltipSettings record and the TooltipProfile mirror the hover slab reads.

const PATH: String = "user://_tooltip_settings_test.json"
## A file inside a folder this suite never creates, so the write cannot open.
const UNWRITABLE_PATH: String = "user://_tooltip_settings_missing_dir/record.json"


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

	guarded.apply_dict({"minimal": 0})
	assert_bool(guarded.minimal).is_false()
	guarded.apply_dict({"minimal": 1})
	assert_bool(guarded.minimal).is_true()


func test_a_tie_takes_the_shorter_stop_and_delay_at_clamps_to_the_default() -> void:
	assert_float(TooltipSettings.snap_delay(0.225)).is_equal(0.0)
	assert_float(TooltipSettings.snap_delay(0.65)).is_equal(0.45)
	assert_float(TooltipSettings.snap_delay(0.66)).is_equal(0.85)
	assert_float(TooltipSettings.delay_at(-1)).is_equal(TooltipSettings.DEFAULT_DELAY)
	assert_float(TooltipSettings.delay_at(TooltipSettings.DELAYS.size())).is_equal(
		TooltipSettings.DEFAULT_DELAY
	)
	assert_float(TooltipSettings.delay_at(0)).is_equal(0.0)
	assert_str(TooltipSettings.label_for(0.5)).is_equal("Normal")


func test_save_and_load_round_trip_and_a_missing_folder_refuses_the_write() -> void:
	var settings: TooltipSettings = TooltipSettings.new(PATH)
	settings.set_hover_delay(0.85)
	assert_bool(settings.save_to_path()).is_true()

	var restored: TooltipSettings = TooltipSettings.new(PATH)
	restored.load_from_path()
	assert_float(restored.hover_delay_sec).is_equal(0.85)

	assert_bool(settings.save_to_path(UNWRITABLE_PATH)).is_false()


## The description-strip routing is a toggle the kill switch turns off and reset restores.
func test_the_profile_strip_routing_toggles_and_resets() -> void:
	assert_bool(TooltipProfile.strip_help()).is_true()
	TooltipProfile.set_strip_help(false)
	assert_bool(TooltipProfile.strip_help()).is_false()
	TooltipProfile.reset()
	assert_bool(TooltipProfile.strip_help()).is_true()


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
