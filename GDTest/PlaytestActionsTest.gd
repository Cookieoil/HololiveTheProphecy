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
