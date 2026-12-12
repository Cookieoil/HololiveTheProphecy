class_name PlaytestActionsTest
extends GdUnitTestSuite
## Locks the playtest action-script parser (Tools/PlaytestActions.gd).
##
## The parser is the gate on the playtest runner's input, so a step it silently drops is a
## green run for a script that never ran. These tests pin the accepted grammar, and - more
## importantly - that every malformed form is refused by name.

const LINE_SCRIPT: String = "click #SettingsButton\nhover #WaveStat\ndrag #Card0 -> #Ally0\nkey F1\nwait 30\nshot open.png\ndump"
const JSON_SCRIPT: String = """
[
  {"action": "click", "target": "#SettingsButton"},
  {"action": "wait", "frames": 20},
  {"action": "assert_blocked", "target": "#EndTurnButton"}
]
"""


func test_the_line_form_parses_every_action() -> void:
	var parsed: Dictionary = PlaytestActions.parse(LINE_SCRIPT)
	assert_bool(PlaytestActions.ok(parsed)).is_true()
	var steps: Array[Dictionary] = PlaytestActions.steps_of(parsed)
	assert_int(steps.size()).is_equal(7)
	assert_str(str(steps[0].get("action"))).is_equal("click")
	assert_str(str(steps[0].get("target"))).is_equal("#SettingsButton")
	assert_str(str(steps[2].get("from"))).is_equal("#Card0")
	assert_str(str(steps[2].get("to"))).is_equal("#Ally0")
	assert_str(str(steps[3].get("key"))).is_equal("F1")
	assert_int(PlaytestActions.int_of(steps[4], "frames")).is_equal(30)
	assert_str(str(steps[5].get("file"))).is_equal("open.png")


func test_the_json_form_parses_and_coerces_numbers() -> void:
	var parsed: Dictionary = PlaytestActions.parse(JSON_SCRIPT)
	assert_bool(PlaytestActions.ok(parsed)).is_true()
	var steps: Array[Dictionary] = PlaytestActions.steps_of(parsed)
	assert_int(steps.size()).is_equal(3)
	assert_int(PlaytestActions.int_of(steps[1], "frames")).is_equal(20)
	assert_str(str(steps[2].get("action"))).is_equal("assert_blocked")


func test_an_empty_script_is_refused() -> void:
	var parsed: Dictionary = PlaytestActions.parse("   \n  ")
	assert_bool(PlaytestActions.ok(parsed)).is_false()
	assert_bool(PlaytestActions.error_of(parsed).contains("empty")).is_true()


func test_an_unknown_action_is_refused_by_name() -> void:
	var parsed: Dictionary = PlaytestActions.parse("teleport #Ally0")
	assert_bool(PlaytestActions.ok(parsed)).is_false()
	assert_bool(PlaytestActions.error_of(parsed).contains("teleport")).is_true()


func test_an_unknown_key_on_a_step_is_refused() -> void:
	var parsed: Dictionary = PlaytestActions.parse('[{"action": "click", "targte": "#A"}]')
	assert_bool(PlaytestActions.ok(parsed)).is_false()
	assert_bool(PlaytestActions.error_of(parsed).contains("targte")).is_true()


func test_the_required_fields_of_each_action_are_enforced() -> void:
	var click: Dictionary = PlaytestActions.parse("click")
	assert_bool(PlaytestActions.ok(click)).is_false()
	var drag: Dictionary = PlaytestActions.parse("drag #Card0 #Ally0")
	assert_bool(PlaytestActions.ok(drag)).is_false()
	assert_bool(PlaytestActions.error_of(drag).contains("->")).is_true()
	var wait: Dictionary = PlaytestActions.parse("wait 0")
	assert_bool(PlaytestActions.ok(wait)).is_false()
	assert_bool(PlaytestActions.error_of(wait).contains("frames")).is_true()
	var shot: Dictionary = PlaytestActions.parse("shot open.jpg")
	assert_bool(PlaytestActions.ok(shot)).is_false()
	assert_bool(PlaytestActions.error_of(shot).contains("png")).is_true()


func test_a_broken_json_script_is_refused() -> void:
	var parsed: Dictionary = PlaytestActions.parse("[{\"action\": \"click\"")
	assert_bool(PlaytestActions.ok(parsed)).is_false()
	assert_bool(PlaytestActions.error_of(parsed).contains("JSON")).is_true()


func test_usage_lists_every_action() -> void:
	var usage: String = PlaytestActions.usage()
	for action: String in PlaytestActions.ACTIONS:
		assert_bool(usage.contains(action)).is_true()


func test_dragging_a_handle_and_clicking_a_tab_parse() -> void:
	var parsed: Dictionary = PlaytestActions.parse(
		"drag_by field:DebugMenuPopup:header 240,-120\ntab DebugMenuPopup:Units"
	)
	assert_bool(PlaytestActions.ok(parsed)).is_true()
	var steps: Array[Dictionary] = PlaytestActions.steps_of(parsed)
	assert_int(steps.size()).is_equal(2)
	assert_str(str(steps[0].get("target"))).is_equal("field:DebugMenuPopup:header")
	assert_bool(
		PlaytestActions.delta_of(steps[0]).is_equal_approx(Vector2(240.0, -120.0))
	).is_true()
	assert_str(str(steps[1].get("target"))).is_equal("DebugMenuPopup:Units")


func test_the_new_actions_require_their_fields() -> void:
	var no_delta: Dictionary = PlaytestActions.parse("drag_by field:DebugMenuPopup:header")
	assert_bool(PlaytestActions.ok(no_delta)).is_false()
	assert_bool(PlaytestActions.error_of(no_delta).contains("delta")).is_true()

	var no_popup: Dictionary = PlaytestActions.parse("tab Units")
	assert_bool(PlaytestActions.ok(no_popup)).is_false()
	assert_bool(PlaytestActions.error_of(no_popup).contains("Units")).is_true()


func test_scrubbing_a_slider_parses_a_normalised_value() -> void:
	var parsed: Dictionary = PlaytestActions.parse("scrub slider:Music 0.75")
	assert_bool(PlaytestActions.ok(parsed)).is_true()
	var steps: Array[Dictionary] = PlaytestActions.steps_of(parsed)
	assert_int(steps.size()).is_equal(1)
	assert_str(str(steps[0].get("target"))).is_equal("slider:Music")
	assert_float(PlaytestActions.ratio_of(steps[0])).is_between(0.74, 0.76)


func test_a_scrub_without_a_usable_value_is_refused() -> void:
	var missing: Dictionary = PlaytestActions.parse("scrub slider:Music")
	assert_bool(PlaytestActions.ok(missing)).is_false()
	assert_bool(PlaytestActions.error_of(missing).contains("value")).is_true()

	var unreadable: Dictionary = PlaytestActions.parse("scrub slider:Music loud")
	assert_bool(PlaytestActions.ok(unreadable)).is_false()
	assert_bool(PlaytestActions.error_of(unreadable).contains("value")).is_true()

	# Zero is a real instruction - scrub to the left end - not a missing value.
	var zero: Dictionary = PlaytestActions.parse("scrub slider:Music 0")
	assert_bool(PlaytestActions.ok(zero)).is_true()
	assert_float(PlaytestActions.ratio_of(PlaytestActions.steps_of(zero)[0])).is_equal(0.0)


func test_a_record_step_parses_its_shorthands() -> void:
	var parsed: Dictionary = PlaytestActions.parse("record end_turn 90 stride=2 watch=enemy:0,card:1")
	assert_bool(PlaytestActions.ok(parsed)).is_true()
	var step: Dictionary = PlaytestActions.steps_of(parsed)[0]
	assert_str(PlaytestActions.record_name_of(step)).is_equal("end_turn")
	assert_int(PlaytestActions.int_of(step, "frames")).is_equal(90)
	assert_int(PlaytestActions.record_stride_of(step)).is_equal(2)
	var watched: PackedStringArray = PlaytestActions.watch_of(step)
	assert_int(watched.size()).is_equal(2)
	assert_str(watched[0]).is_equal("enemy:0")
	assert_str(watched[1]).is_equal("card:1")


func test_a_record_step_defaults_its_stride_and_takes_a_json_watch_list() -> void:
	var line: Dictionary = PlaytestActions.parse("record draw 60")
	assert_bool(PlaytestActions.ok(line)).is_true()
	assert_int(PlaytestActions.record_stride_of(PlaytestActions.steps_of(line)[0])).is_equal(3)

	var json: Dictionary = PlaytestActions.parse(
		'[{"action": "record", "name": "deal", "frames": 45, "stride": 1, "watch": ["card:0"]}]'
	)
	assert_bool(PlaytestActions.ok(json)).is_true()
	var step: Dictionary = PlaytestActions.steps_of(json)[0]
	assert_int(PlaytestActions.record_stride_of(step)).is_equal(1)
	assert_int(PlaytestActions.watch_of(step).size()).is_equal(1)


func test_a_record_step_that_could_write_outside_the_capture_is_refused() -> void:
	var escaped: Dictionary = PlaytestActions.parse("record ../escape 60")
	assert_bool(PlaytestActions.ok(escaped)).is_false()
	assert_bool(PlaytestActions.error_of(escaped).contains("letters")).is_true()

	var spaced: Dictionary = PlaytestActions.parse("record my folder 60")
	assert_bool(PlaytestActions.ok(spaced)).is_false()

	var no_frames: Dictionary = PlaytestActions.parse("record draw")
	assert_bool(PlaytestActions.ok(no_frames)).is_false()
	assert_bool(PlaytestActions.error_of(no_frames).contains("frames")).is_true()

	var zero_stride: Dictionary = PlaytestActions.parse("record draw 60 stride=0")
	assert_bool(PlaytestActions.ok(zero_stride)).is_false()
	assert_bool(PlaytestActions.error_of(zero_stride).contains("stride")).is_true()

	var unknown_key: Dictionary = PlaytestActions.parse("record draw 60 colour=red")
	assert_bool(PlaytestActions.ok(unknown_key)).is_false()
	assert_bool(PlaytestActions.error_of(unknown_key).contains("colour")).is_true()

