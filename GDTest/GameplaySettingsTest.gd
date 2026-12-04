class_name GameplaySettingsTest
extends GdUnitTestSuite
## Locks the gameplay record and the pace it publishes: Core/Gameplay/GameplaySettings.gd
## and Core/Gameplay/BattleSpeedProfile.gd.
##
## The failure this exists for is quiet. A record that took any number for the speed would
## leave the gauge with no stop lit while the battle played at a pace nobody chose; a scale
## that compounded reduced motion with Battle Speed would land a tween on a fraction of
## NEAR_INSTANT, so a callback it still has to run would never fire; and a scale that reached
## zero would stop every "when the animation finishes" listener in the battle at once. So each
## of those is pinned by value here, every stop's label is read back, and the shipped flag is
## checked to reach every run.

const SHIPPED_FEATURES: String = "res://Data/json/features.json"
const STORAGE_PATH: String = "user://_gameplay_settings_test.json"
## Something a player watches, long enough that the shortened copies are still durations a
## test can tell apart.
const FULL_SECONDS: float = 0.4


func after_test() -> void:
	BattleSpeedProfile.reset()
	AccessibilityProfile.reset()
	if FileAccess.file_exists(STORAGE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(STORAGE_PATH))


## A fresh record asks for the shipped pace, and so does the static profile a widget reads
## before anything has applied one.
func test_a_new_record_asks_for_the_shipped_pace() -> void:
	var record: GameplaySettings = GameplaySettings.new(STORAGE_PATH)
	assert_float(record.battle_speed).is_equal(GameplaySettings.DEFAULT_SPEED)
	assert_bool(record.is_shipped_pace()).is_true()
	assert_int(record.speed_index()).is_equal(0)
	BattleSpeedProfile.apply(record)
	assert_float(BattleSpeedProfile.speed).is_equal(GameplaySettings.DEFAULT_SPEED)
	assert_float(BattleSpeedProfile.speed_scale()).is_equal(1.0)


## The gauge lands on a shipped stop or it lands on none: every stop is reachable, a number
## between two of them snaps to the nearer one, and a number off the scale reads as the
## shipped pace instead of inventing a speed the page cannot draw.
func test_the_gauge_only_lands_on_a_shipped_stop() -> void:
	var record: GameplaySettings = GameplaySettings.new(STORAGE_PATH)
	for index: int in range(GameplaySettings.SPEEDS.size()):
		var stop: float = GameplaySettings.speed_at(index)
		record.set_battle_speed(stop)
		assert_float(record.battle_speed).is_equal(stop)
		assert_int(record.speed_index()).is_equal(index)
	assert_float(GameplaySettings.snap(1.1)).is_equal(1.0)
	assert_float(GameplaySettings.snap(1.2)).is_equal(1.25)
	assert_float(GameplaySettings.snap(9.0)).is_equal(2.0)
	assert_float(GameplaySettings.snap(0.0)).is_equal(GameplaySettings.DEFAULT_SPEED)
	assert_float(GameplaySettings.snap(-3.0)).is_equal(GameplaySettings.DEFAULT_SPEED)
	assert_float(GameplaySettings.speed_at(-1)).is_equal(GameplaySettings.DEFAULT_SPEED)
	assert_float(GameplaySettings.speed_at(99)).is_equal(GameplaySettings.DEFAULT_SPEED)


## The label a player reads and the pace the battle plays come from the same number, so a
## stop cannot be drawn as one thing and played as another.
func test_every_stop_writes_its_own_label() -> void:
	var expected: Array[String] = ["1×", "1.25×", "1.5×", "1.75×", "2×"]
	for index: int in range(GameplaySettings.SPEEDS.size()):
		assert_str(GameplaySettings.label_for(GameplaySettings.SPEEDS[index])).is_equal(
			expected[index]
		)
	assert_str(GameplaySettings.label_for(1.37)).is_equal("1.25×")
	assert_str(GameplaySettings.label_for(0.0)).is_equal("1×")


## A hand-edited file is read conservatively: only a shipped stop survives, and a file written
## while the option was a switch still plays the pace that switch meant.
func test_a_hand_edited_file_cannot_leave_the_gauge_unlit() -> void:
	var record: GameplaySettings = GameplaySettings.new(STORAGE_PATH)
	record.apply_dict({"battle_speed": 1.5})
	assert_float(record.battle_speed).is_equal(1.5)
	for junk: Variant in [1.4, 0.0, -2.0, 9.0, "2.0", null, [], true]:
		record.apply_dict({"battle_speed": junk})
		assert_float(record.battle_speed).override_failure_message(
			"%s was read as a speed" % str(junk)
		).is_equal(GameplaySettings.DEFAULT_SPEED)
	record.apply_dict({"fast_mode": true})
	assert_float(record.battle_speed).is_equal(2.0)
	record.apply_dict({"fast_mode": false})
	assert_float(record.battle_speed).is_equal(GameplaySettings.DEFAULT_SPEED)
	record.apply_dict({})
	assert_float(record.battle_speed).is_equal(GameplaySettings.DEFAULT_SPEED)


## Apply writes the speed and the next launch reads it back; a corrupt or unreadable file
## leaves the shipped pace in place instead of taking the record down with it.
func test_the_speed_round_trips_through_its_file() -> void:
	var record: GameplaySettings = GameplaySettings.new(STORAGE_PATH)
	record.set_battle_speed(1.75)
	assert_bool(record.save_to_path()).is_true()

	var reloaded: GameplaySettings = GameplaySettings.new(STORAGE_PATH)
	reloaded.load_from_path()
	assert_float(reloaded.battle_speed).is_equal(1.75)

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
	corrupt.set_battle_speed(2.0)
	corrupt.load_from_path()
	assert_float(corrupt.battle_speed).is_equal(2.0)

	corrupt.restore_defaults()
	assert_float(corrupt.battle_speed).is_equal(GameplaySettings.DEFAULT_SPEED)


## The shipped pace is the identity and every stop above it divides, and none of them reaches
## zero: a tween given zero never completes, which would strand every caller waiting on it.
func test_every_stop_shortens_a_duration_without_reaching_zero() -> void:
	assert_float(BattleSpeedProfile.scale_duration(FULL_SECONDS)).is_equal(FULL_SECONDS)
	assert_float(BattleSpeedProfile.scale_delay(FULL_SECONDS)).is_equal(FULL_SECONDS)
	assert_float(BattleSpeedProfile.scale_duration(0.0)).is_equal(0.0)

	for stop: float in GameplaySettings.SPEEDS:
		BattleSpeedProfile.set_speed(stop)
		assert_float(BattleSpeedProfile.speed_scale()).is_equal(stop)
		assert_float(BattleSpeedProfile.scale_duration(FULL_SECONDS)).is_equal(FULL_SECONDS / stop)
		assert_float(BattleSpeedProfile.scale_delay(FULL_SECONDS)).is_equal(FULL_SECONDS / stop)
		assert_float(BattleSpeedProfile.scale_duration(0.0)).is_equal(0.0)
		assert_float(BattleSpeedProfile.scale_duration(FULL_SECONDS)).is_greater(0.0)

	BattleSpeedProfile.speed = 0.25
	assert_float(BattleSpeedProfile.speed_scale()).is_equal(GameplaySettings.DEFAULT_SPEED)
	assert_float(BattleSpeedProfile.scale_duration(FULL_SECONDS)).is_equal(FULL_SECONDS)


## The two preferences compose instead of multiplying: a reduced-motion player gets the
## near-instant duration it asks for whatever the gauge says, and a player who raised the
## speed without asking for reduced motion gets the shortened one.
func test_reduced_motion_outranks_battle_speed() -> void:
	AccessibilityProfile.reduced_motion = false
	BattleSpeedProfile.set_speed(1.5)
	assert_float(AccessibilityProfile.motion_duration(FULL_SECONDS)).is_equal(FULL_SECONDS / 1.5)
	assert_float(AccessibilityProfile.motion_delay(FULL_SECONDS)).is_equal(FULL_SECONDS / 1.5)

	AccessibilityProfile.reduced_motion = true
	assert_float(AccessibilityProfile.motion_duration(FULL_SECONDS)).is_equal(
		AccessibilityProfile.NEAR_INSTANT
	)
	assert_float(AccessibilityProfile.motion_delay(FULL_SECONDS)).is_equal(0.0)


## The gauge is a preference the player owns, not an experiment a cohort decides, so it ships
## to every run. Staging it is what hid the control from three players in four - a feature
## nobody can find is a bug wearing an experiment's clothes, which is why the data gate now
## refuses a share the entry does not argue for.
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
	assert_bool(flags.has("battle_speed")).override_failure_message(
		"features.json has no battle_speed flag"
	).is_true()
	if not flags.has("battle_speed"):
		return
	var entry: Dictionary = flags["battle_speed"]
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
