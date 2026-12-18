class_name PlaytestFlagsTest
extends GdUnitTestSuite
## Locks the `--flag` grammar a capture is configured with (Tools/PlaytestFlags.gd).
##
## The failure this pins is a quiet one: a runner that ignored an override still plays, still
## passes every step, and then reports on a board the caller did not ask for - the flat backdrop
## instead of the stage, a page that never opened. So a malformed argument has to be named, a
## well-formed one has to reach the dictionary as a bool, and a name no flag declares has to be
## carried through untouched rather than silently switched on. The same quiet failure has a second
## door - a runner that forces a parked feature back on - so a default the kill switch turned off has
## to be dropped, while the command line can still ask for it.


func test_a_value_lands_as_a_bool() -> void:
	var overrides: Dictionary = {}
	var problems: PackedStringArray = PlaytestFlags.apply(
		overrides, PackedStringArray(["--flag", "battle_parallax_stage=true"])
	)
	assert_int(problems.size()).is_equal(0)
	assert_bool(_flag(overrides, "battle_parallax_stage")).is_true()


func test_every_spelled_word_resolves_to_its_bool() -> void:
	var overrides: Dictionary = {}
	PlaytestFlags.apply(overrides, PackedStringArray([
		"--flag", "a_on=yes", "--flag", "b_on=1", "--flag", "c_off=no", "--flag", "d_off=0",
		"--flag", "e_off=OFF",
	]))
	assert_bool(_flag(overrides, "a_on")).is_true()
	assert_bool(_flag(overrides, "b_on")).is_true()
	assert_bool(_flag_missing(overrides, "c_off")).is_false()
	assert_bool(_flag_missing(overrides, "d_off")).is_false()
	assert_bool(_flag_missing(overrides, "e_off")).is_false()


func test_the_later_argument_wins() -> void:
	var overrides: Dictionary = {}
	PlaytestFlags.apply(overrides, PackedStringArray([
		"--flag", "pause_menu=true", "--flag", "pause_menu=false",
	]))
	assert_bool(_flag_missing(overrides, "pause_menu")).is_false()


func test_an_argument_without_a_value_is_refused_by_name() -> void:
	var overrides: Dictionary = {}
	var problems: PackedStringArray = PlaytestFlags.apply(
		overrides, PackedStringArray(["--flag", "battle_parallax_stage"])
	)
	assert_int(problems.size()).is_equal(1)
	assert_bool(problems[0].contains("battle_parallax_stage")).is_true()
	assert_bool(overrides.has("battle_parallax_stage")).is_false()


func test_a_value_that_is_not_a_bool_is_refused() -> void:
	var overrides: Dictionary = {}
	var problems: PackedStringArray = PlaytestFlags.apply(
		overrides, PackedStringArray(["--flag", "battle_parallax_stage=2"])
	)
	assert_int(problems.size()).is_equal(1)
	assert_bool(problems[0].contains("true or false")).is_true()
	assert_bool(overrides.has("battle_parallax_stage")).is_false()


func test_a_name_that_is_not_snake_case_is_refused() -> void:
	for bad: String in PackedStringArray(
		["BattleStage=true", "_stage=true", "battle-stage=true", "=true"]
	):
		var overrides: Dictionary = {}
		var problems: PackedStringArray = PlaytestFlags.apply(
			overrides, PackedStringArray(["--flag", bad])
		)
		assert_int(problems.size()).is_equal(1)
		assert_int(overrides.size()).is_equal(0)


func test_an_unknown_but_well_formed_name_is_still_accepted() -> void:
	var overrides: Dictionary = {}
	var problems: PackedStringArray = PlaytestFlags.apply(
		overrides, PackedStringArray(["--flag", "no_such_flag=true"])
	)
	assert_int(problems.size()).is_equal(0)
	assert_bool(_flag(overrides, "no_such_flag")).is_true()


func test_a_command_line_without_flags_changes_nothing() -> void:
	var overrides: Dictionary = {"pause_menu": true}
	var problems: PackedStringArray = PlaytestFlags.apply(
		overrides, PackedStringArray(["--scenario", "Tools/scenarios/02_card_drag_and_end_turn.txt"])
	)
	assert_int(problems.size()).is_equal(0)
	assert_int(overrides.size()).is_equal(1)
	assert_bool(_flag(overrides, "pause_menu")).is_true()


func test_a_bad_flag_does_not_stop_the_good_one_beside_it() -> void:
	var overrides: Dictionary = {}
	var problems: PackedStringArray = PlaytestFlags.apply(
		overrides, PackedStringArray(["--flag", "broken", "--flag", "pause_menu=true"])
	)
	assert_int(problems.size()).is_equal(1)
	assert_bool(_flag(overrides, "pause_menu")).is_true()


func test_a_parked_flag_is_not_forced_back_on() -> void:
	var kept: Dictionary = PlaytestFlags.defer_to_kill_switch(
		{"battle_parallax_stage": true, "pause_menu": true},
		{"battle_parallax_stage": {"enabled": false}, "pause_menu": {"enabled": true}}
	)
	assert_bool(kept.has("battle_parallax_stage")).is_false()
	assert_bool(_flag(kept, "pause_menu")).is_true()


func test_a_staged_flag_is_still_forced_past_its_canary() -> void:
	var kept: Dictionary = PlaytestFlags.defer_to_kill_switch(
		{"named_rng_streams": true},
		{"named_rng_streams": {"enabled": true, "rollout_percent": 25}}
	)
	assert_bool(_flag(kept, "named_rng_streams")).is_true()


func test_an_explicit_argument_still_reaches_a_parked_flag() -> void:
	var kept: Dictionary = PlaytestFlags.defer_to_kill_switch(
		{"battle_parallax_stage": true},
		{"battle_parallax_stage": {"enabled": false}}
	)
	assert_int(kept.size()).is_equal(0)
	var problems: PackedStringArray = PlaytestFlags.apply(
		kept, PackedStringArray(["--flag", "battle_parallax_stage=true"])
	)
	assert_int(problems.size()).is_equal(0)
	assert_bool(_flag(kept, "battle_parallax_stage")).is_true()


func test_no_registry_keeps_every_override() -> void:
	var kept: Dictionary = PlaytestFlags.defer_to_kill_switch({"pause_menu": true}, {})
	assert_bool(_flag(kept, "pause_menu")).is_true()


func test_a_zero_rollout_counts_as_parked() -> void:
	var kept: Dictionary = PlaytestFlags.defer_to_kill_switch(
		{"pause_menu": true},
		{"pause_menu": {"enabled": true, "rollout_percent": 0}}
	)
	assert_int(kept.size()).is_equal(0)


func test_an_override_that_forces_off_survives_a_parked_switch() -> void:
	var kept: Dictionary = PlaytestFlags.defer_to_kill_switch(
		{"battle_parallax_stage": false},
		{"battle_parallax_stage": {"enabled": false}}
	)
	assert_bool(kept.has("battle_parallax_stage")).is_true()
	assert_bool(_flag(kept, "battle_parallax_stage")).is_false()


func _flag(overrides: Dictionary, flag_name: String) -> bool:
	var raw: Variant = overrides.get(flag_name, false)
	if raw is bool:
		var value: bool = raw
		return value
	return false


func _flag_missing(overrides: Dictionary, flag_name: String) -> bool:
	var raw: Variant = overrides.get(flag_name, true)
	if raw is bool:
		var value: bool = raw
		return value
	return true

