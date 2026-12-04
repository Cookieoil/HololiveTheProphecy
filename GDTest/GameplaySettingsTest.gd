class_name GameplaySettingsTest
extends GdUnitTestSuite
## Locks the gameplay record and the pacing it publishes: Core/Gameplay/GameplaySettings.gd
## and Core/Gameplay/BattleSpeedProfile.gd.
##
## The failure this exists for is quiet. A record that accepted a string for the switch
## would leave the page drawing a state the engine never applies; a scale that compounded
## reduced motion with Fast Mode would land a tween on a fraction of NEAR_INSTANT, so a
## callback it still has to run would never fire; and a scale that reached zero would stop
## every "when the animation finishes" listener in the battle at once. So each of those is
## pinned by value here, and the shipped flag is checked to reach every run.

const SHIPPED_FEATURES: String = "res://Data/json/features.json"
const STORAGE_PATH: String = "user://_gameplay_settings_test.json"
## Something a reduced-motion player watches, long enough that a halved copy is still a
## duration a test can read.
const FULL_SECONDS: float = 0.4


func after_test() -> void:
	BattleSpeedProfile.reset()
	AccessibilityProfile.reset()
	if FileAccess.file_exists(STORAGE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(STORAGE_PATH))


## A fresh record asks for the shipped pacing, and so does the static profile a widget
## reads before anything has applied one.
func test_a_new_record_asks_for_the_shipped_pacing() -> void:
	var record: GameplaySettings = GameplaySettings.new(STORAGE_PATH)
	assert_bool(record.fast_mode).is_false()
	assert_bool(record.is_shipped_pace()).is_true()
	BattleSpeedProfile.apply(record)
	assert_bool(BattleSpeedProfile.fast_mode).is_false()
	assert_float(BattleSpeedProfile.speed_scale()).is_equal(1.0)


## The switch is a boolean or it is the shipped value: a hand-edited file cannot put the
## record into a state the page has no widget for.
func test_only_a_boolean_moves_the_switch() -> void:
	var record: GameplaySettings = GameplaySettings.new(STORAGE_PATH)
	record.apply_dict({"fast_mode": true})
	assert_bool(record.fast_mode).is_true()
	for junk: Variant in ["yes", 1, 1.0, null, []]:
		record.apply_dict({"fast_mode": junk})
		assert_bool(record.fast_mode).override_failure_message(
			"%s was read as a switch state" % str(junk)
		).is_false()
	record.apply_dict({})
	assert_bool(record.fast_mode).is_false()


## Apply writes the switch and the next launch reads it back; a corrupt or unreadable file
## leaves the shipped pacing in place instead of taking the record down with it.
func test_the_switch_round_trips_through_its_file() -> void:
	var record: GameplaySettings = GameplaySettings.new(STORAGE_PATH)
	record.set_fast_mode(true)
	assert_bool(record.save_to_path()).is_true()

	var reloaded: GameplaySettings = GameplaySettings.new(STORAGE_PATH)
	reloaded.load_from_path()
	assert_bool(reloaded.fast_mode).is_true()

	var stored: Variant = JSON.parse_string(FileAccess.get_file_as_string(STORAGE_PATH))
	assert_bool(stored is Dictionary).is_true()
	if stored is Dictionary:
		var payload: Dictionary = stored
		assert_int(_int_of(payload, "schema_version", 0)).is_equal(GameplaySettings.SCHEMA_VERSION)

	var file: FileAccess = FileAccess.open(STORAGE_PATH, FileAccess.WRITE)
	assert_object(file).is_not_null()
	if file == null:
		return
	file.store_string("not json at all")
	file.close()
	var corrupt: GameplaySettings = GameplaySettings.new(STORAGE_PATH)
	corrupt.set_fast_mode(true)
	corrupt.load_from_path()
	assert_bool(corrupt.fast_mode).is_true()

	corrupt.restore_defaults()
	assert_bool(corrupt.fast_mode).is_false()


## Off is the identity and on divides by FAST_SCALE, and neither end reaches zero: a tween
## given zero never completes, which would strand every caller waiting on it.
func test_fast_mode_shortens_a_duration_without_reaching_zero() -> void:
	assert_float(BattleSpeedProfile.scale_duration(FULL_SECONDS)).is_equal(FULL_SECONDS)
	assert_float(BattleSpeedProfile.scale_delay(FULL_SECONDS)).is_equal(FULL_SECONDS)
	assert_float(BattleSpeedProfile.scale_duration(0.0)).is_equal(0.0)

	BattleSpeedProfile.set_fast_mode(true)
	assert_float(BattleSpeedProfile.speed_scale()).is_equal(BattleSpeedProfile.FAST_SCALE)
	assert_float(BattleSpeedProfile.scale_duration(FULL_SECONDS)).is_equal(
		FULL_SECONDS / BattleSpeedProfile.FAST_SCALE
	)
	assert_float(BattleSpeedProfile.scale_delay(FULL_SECONDS)).is_equal(
		FULL_SECONDS / BattleSpeedProfile.FAST_SCALE
	)
	assert_float(BattleSpeedProfile.scale_duration(0.0)).is_equal(0.0)
	assert_float(BattleSpeedProfile.scale_duration(FULL_SECONDS)).is_greater(0.0)


## The two preferences compose instead of multiplying: a reduced-motion player gets the
## near-instant duration it asks for whatever Fast Mode says, and a Fast Mode player who
## did not ask for reduced motion gets the halved one.
func test_reduced_motion_outranks_fast_mode() -> void:
	AccessibilityProfile.reduced_motion = false
	BattleSpeedProfile.set_fast_mode(true)
	assert_float(AccessibilityProfile.motion_duration(FULL_SECONDS)).is_equal(
		FULL_SECONDS / BattleSpeedProfile.FAST_SCALE
	)
	assert_float(AccessibilityProfile.motion_delay(FULL_SECONDS)).is_equal(
		FULL_SECONDS / BattleSpeedProfile.FAST_SCALE
	)

	AccessibilityProfile.reduced_motion = true
	assert_float(AccessibilityProfile.motion_duration(FULL_SECONDS)).is_equal(
		AccessibilityProfile.NEAR_INSTANT
	)
	assert_float(AccessibilityProfile.motion_delay(FULL_SECONDS)).is_equal(0.0)


## The switch is a preference the player owns, not an experiment a cohort decides, so it
## ships to every run. Staging it is what hid the checkbox from three players in four - a
## feature nobody can find is a bug wearing an experiment's clothes, which is why the data
## gate now refuses a share the entry does not argue for.
func test_the_shipped_flag_reaches_every_run() -> void:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(SHIPPED_FEATURES))
	assert_bool(raw is Dictionary).is_true()
	if not (raw is Dictionary):
		return
	var normalized: Dictionary = FeatureFlags.normalize(raw)
	assert_that(normalized.get("errors")).is_equal(PackedStringArray())
	var flags: Dictionary = {}
	var raw_flags: Variant = normalized.get("flags")
	if raw_flags is Dictionary:
		flags = raw_flags
	assert_bool(flags.has("fast_mode")).override_failure_message(
		"features.json has no fast_mode flag"
	).is_true()
	if not flags.has("fast_mode"):
		return
	var entry: Dictionary = flags["fast_mode"]
	assert_bool(_bool_of(entry, "enabled")).is_true()
	assert_int(_int_of(entry, "rollout_percent", 0)).is_equal(FeatureFlags.BUCKETS)
	var description: Variant = entry.get("description", "")
	assert_bool(description is String).is_true()
	if description is String:
		var text: String = description
		assert_str(text.strip_edges()).is_not_empty()


# JSON numbers arrive as `float`, and an integer cast of a Variant is a compile error under
# the project's unsafe-call rule, so the two readers are typed out like FeatureFlags' own.
func _int_of(source: Dictionary, key: String, fallback: int) -> int:
	var raw: Variant = source.get(key, fallback)
	if raw is int:
		var value: int = raw
		return value
	if raw is float:
		var number: float = raw
		return int(number)
	return fallback


func _bool_of(source: Dictionary, key: String) -> bool:
	var raw: Variant = source.get(key, false)
	if raw is bool:
		var value: bool = raw
		return value
	return false
