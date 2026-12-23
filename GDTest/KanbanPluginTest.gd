class_name KanbanPluginTest
extends GdUnitTestSuite
## Locks the vendored Kanban board's schema and the scripts this project edited.
##
## Every GDScript gate in `Tools/preflight.ps1` skips `addons/`, so a broken preload or a
## serialization regression there passes the sweep and fails when the editor opens the board.
## These cases load each edited script (a parse error is red here) and pin the contract the
## Python writer shares: sequential `#code`s, duplicate repair, and the sprint/media fields.

const BOARD := preload("res://addons/kanban_tasks/data/board.gd")
const TASK := preload("res://addons/kanban_tasks/data/task.gd")
const STAGE := preload("res://addons/kanban_tasks/data/stage.gd")

const EDITED_SCRIPTS: PackedStringArray = [
	"res://addons/kanban_tasks/plugin.gd",
	"res://addons/kanban_tasks/export_plugin.gd",
	"res://addons/kanban_tasks/view/board/board.gd",
	"res://addons/kanban_tasks/view/task/task.gd",
	"res://addons/kanban_tasks/view/details/details.gd",
	"res://addons/kanban_tasks/view/filter.gd",
	"res://addons/kanban_tasks/view/stage/stage.gd",
	"res://addons/kanban_tasks/view/settings/stages/stages.gd",
]


func _board_json() -> Dictionary:
	return {
		"categories": [{"uuid": "c1", "title": "Task", "color": "569eff"}],
		"stages": [
			{"uuid": "s1", "title": "Backend", "tasks": ["t1", "t2"]},
			{"uuid": "s2", "title": "Shipped", "tasks": [], "is_done": true},
		],
		"tasks": [
			{"uuid": "t1", "title": "first", "description": "", "category": "c1", "steps": []},
			{"uuid": "t2", "title": "second", "description": "", "category": "c1",
				"steps": [{"details": "step", "done": false}], "code": 1},
		],
		"layout": {"columns": [["s1"], ["s2"]]},
	}


func test_every_edited_script_parses_and_resolves_its_preloads() -> void:
	for path in EDITED_SCRIPTS:
		var script: Variant = load(path)
		assert_that(script).override_failure_message(path + " does not parse").is_not_null()


func test_legacy_tasks_get_sequential_codes_and_round_trip() -> void:
	var board: BOARD = BOARD.new()
	board.from_json(_board_json())
	assert_int(board.get_task_count()).is_equal(2)
	var codes: Array[int] = []
	for uuid in board.get_tasks():
		codes.append(board.get_task(uuid).code)
	assert_array(codes).contains_exactly([1, 2])
	assert_int(board.next_code).is_equal(3)

	var json: Dictionary = board.to_json()
	assert_that(json.get("next_code")).is_equal(3)
	var stages: Array = json.get("stages", [])
	var tasks: Array = json.get("tasks", [])
	var stage_value: Variant = stages[0]
	var task_value: Variant = tasks[0]
	assert_bool(stage_value is Dictionary).is_true()
	assert_bool(task_value is Dictionary).is_true()
	if stage_value is Dictionary and task_value is Dictionary:
		var stage_record: Dictionary = stage_value
		var task_record: Dictionary = task_value
		assert_bool(stage_record.has("is_done")).is_true()
		for field: String in ["code", "in_sprint", "appetite_hours", "scopes", "attachments"]:
			assert_bool(task_record.has(field)).override_failure_message(
				field + " is missing").is_true()


func test_cloning_a_task_mints_a_new_code_instead_of_reusing_one() -> void:
	var board: BOARD = BOARD.new()
	board.from_json(_board_json())
	var source: TASK = board.get_task(board.get_tasks()[1])
	var copy: TASK = TASK.new()
	copy.from_json(source.to_json())
	var cloned: String = board.add_task(copy)
	assert_int(board.get_task(cloned).code).is_equal(3)
	assert_int(board.get_task_count()).is_equal(3)
	var seen: Array[int] = []
	for uuid in board.get_tasks():
		seen.append(board.get_task(uuid).code)
	assert_array(seen).contains_exactly([1, 2, 3])


func test_sprint_media_fields_survive_a_round_trip() -> void:
	var task: TASK = TASK.new()
	task.from_json({
		"title": "x", "description": "", "category": "c1", "steps": [],
		"code": 7, "in_sprint": true, "appetite_hours": 4.5,
		"created_at": "2026-12-14T10:00:00",
		"scopes": ["cards", "hud"],
		"attachments": [{"path": "kanban_media/a.png", "kind": "image", "caption": "look"}],
	})
	var again: TASK = TASK.new()
	again.from_json(task.to_json())
	assert_bool(again.in_sprint).is_true()
	assert_int(again.code).is_equal(7)
	assert_float(again.appetite_hours).is_equal_approx(4.5, 0.001)
	assert_str(again.created_at).is_equal("2026-12-14T10:00:00")
	assert_array(again.scopes).contains_exactly(["cards", "hud"])
	assert_int(again.attachments.size()).is_equal(1)
	assert_str(str(again.attachments[0]["path"])).is_equal("kanban_media/a.png")


func test_a_done_column_is_data_not_a_title_match() -> void:
	var stage: STAGE = STAGE.new()
	stage.from_json({"title": "Shipped", "tasks": [], "is_done": true})
	assert_bool(stage.is_done).is_true()
	var legacy: STAGE = STAGE.new()
	legacy.from_json({"title": "Done", "tasks": []})
	assert_bool(legacy.is_done).is_false()


func test_a_repaired_code_never_reuses_a_deleted_task_number() -> void:
	var board: BOARD = BOARD.new()
	board.from_json({
		"categories": [{"uuid": "c1", "title": "Task", "color": "569eff"}],
		"stages": [{"uuid": "s1", "title": "Backend", "tasks": ["t1", "t2", "t3"]}],
		"tasks": [
			{"uuid": "t1", "title": "first", "description": "", "category": "c1", "steps": [], "code": 1},
			{"uuid": "t2", "title": "second", "description": "", "category": "c1", "steps": [], "code": 21},
			{"uuid": "t3", "title": "legacy", "description": "", "category": "c1", "steps": []},
		],
		"layout": {"columns": [["s1"]]},
		"next_code": 23,
	})
	var codes: Array[int] = []
	for uuid in board.get_tasks():
		codes.append(board.get_task(uuid).code)
	assert_array(codes).contains_exactly([1, 21, 23])
	assert_int(board.next_code).is_equal(24)


func test_a_new_task_is_stamped_in_utc() -> void:
	var task: TASK = TASK.new("fresh")
	assert_bool(task.created_at.ends_with("+00:00")).is_true()


func test_a_media_path_is_resolved_inside_the_media_folder_only() -> void:
	var script: GDScript = load("res://addons/kanban_tasks/view/details/details.gd") as GDScript
	assert_that(script).is_not_null()
	if script == null:
		return
	var details: Object = script.new()
	assert_str(str(details.call("__safe_media_path", "kanban_media/a.png"))).is_equal("res://kanban_media/a.png")
	assert_str(str(details.call("__safe_media_path", "kanban_media/../secret.txt"))).is_equal("")
	assert_str(str(details.call("__safe_media_path", "../secret.txt"))).is_equal("")
	assert_str(str(details.call("__safe_media_path", "kanban_media/"))).is_equal("")
	assert_str(str(details.call("__safe_media_path", "kanban_media/sub\\a.png"))).is_equal("")
	details.free()


func test_a_long_media_list_scrolls_instead_of_growing_the_dialog() -> void:
	var script: GDScript = load("res://addons/kanban_tasks/view/details/details.gd") as GDScript
	assert_that(script).is_not_null()
	if script == null:
		return
	var details: Node = script.new()
	assert_that(details).is_not_null()
	if details == null:
		return
	var content := VBoxContainer.new()
	content.name = "VBoxContainer"
	details.add_child(content)
	details.call("__build_task_tools")
	var scroll := details.find_child("MediaScroll", true, false) as ScrollContainer
	var media := details.find_child("MediaList", true, false) as VBoxContainer
	assert_that(scroll).override_failure_message(
		"the media list has no ScrollContainer, so 34 images grow the dialog").is_not_null()
	assert_that(media).is_not_null()
	if scroll == null or media == null:
		details.free()
		return
	assert_bool(scroll.get_child_count() > 0 and scroll.get_child(0) == media).is_true()
	assert_int(scroll.horizontal_scroll_mode).is_equal(ScrollContainer.SCROLL_MODE_DISABLED)

	var task: TASK = TASK.new()
	details.call("__refresh_media", task)
	assert_int(media.get_child_count()).is_equal(1)
	assert_float(scroll.custom_minimum_size.y).is_less_equal(32.0)

	var attachments: Array[Dictionary] = []
	for index in 30:
		attachments.append({"path": "kanban_media/missing_%d.png" % index, "kind": "image", "caption": ""})
	task.attachments = attachments
	details.call("__refresh_media", task)
	assert_int(media.get_child_count()).is_equal(30)
	assert_float(scroll.custom_minimum_size.y).is_less_equal(200.0)
	details.free()


func test_the_sprint_bar_names_when_the_card_was_measured() -> void:
	var script: GDScript = load("res://addons/kanban_tasks/view/board/board.gd") as GDScript
	assert_that(script).is_not_null()
	if script == null:
		return
	var board: Node = script.new()
	var same_day := str(board.call("__freshness_stamp", {"generated": "2026-12-21T17:56-07:00"}, "2026-12-21"))
	assert_bool(same_day.ends_with("as of 17:56")).override_failure_message(
		"a card measured today must say when, got '%s'" % same_day).is_true()
	var older := str(board.call("__freshness_stamp", {"generated": "2026-12-20T17:56-07:00"}, "2026-12-21"))
	assert_str(older).override_failure_message(
		"a card measured yesterday must show its date, not just a clock").is_equal("  as of 12-20 17:56")
	assert_str(str(board.call("__freshness_stamp", {}, "2026-12-21"))).is_equal("")
	assert_str(str(board.call("__freshness_stamp", {"generated": "12-21"}, "2026-12-21"))).is_equal("")
	board.free()


func test_the_sprint_refresh_never_spawns_outside_the_editor() -> void:
	var script: GDScript = load("res://addons/kanban_tasks/view/board/board.gd") as GDScript
	assert_that(script).is_not_null()
	if script == null:
		return
	var board: Node = script.new()
	assert_that(board.get("__refresh_pid")).is_equal(-1)
	if not Engine.is_editor_hint():
		board.call("request_sprint_refresh", true)
		assert_that(board.get("__refresh_pid")).is_equal(-1)
	board.free()


func test_the_goal_row_is_editable_and_its_commands_are_hyphen_safe() -> void:
	var script: GDScript = load("res://addons/kanban_tasks/view/board/board.gd") as GDScript
	assert_that(script).is_not_null()
	if script == null:
		return
	var board: Node = script.new()
	board.call("__build_sprint_bar")
	var edit: LineEdit = board.get("__goal_edit")
	var done: CheckBox = board.get("__goal_done")
	assert_that(edit).override_failure_message(
		"the sprint bar must carry an editable goal field").is_not_null()
	assert_that(done).override_failure_message(
		"the sprint bar must carry a Won toggle").is_not_null()
	if edit == null or done == null:
		board.free()
		return
	board.call("__apply_goal", "land it", true)
	assert_str(edit.text).is_equal("land it")
	assert_bool(done.button_pressed).is_true()
	board.call("__apply_goal", "", false)
	assert_bool(done.disabled).override_failure_message(
		"an empty goal has nothing to call won").is_true()
	var set_args: PackedStringArray = board.call("__goal_command_args", "set", "- fix drag")
	assert_bool(set_args.has("--set-day=- fix drag")).override_failure_message(
		"a goal opening with a dash must ride the = form, or argparse reads it as a flag").is_true()
	var done_args: PackedStringArray = board.call("__goal_command_args", "done", "land it")
	assert_bool(done_args.has("--day-done")).is_true()
	var undone_args: PackedStringArray = board.call("__goal_command_args", "undone", "land it")
	assert_bool(undone_args.has("--day-undone")).override_failure_message(
		"unchecking Won needs its own mode, or the toggle is one-way").is_true()
	board.free()


func test_a_goal_edit_never_spawns_outside_the_editor() -> void:
	var script: GDScript = load("res://addons/kanban_tasks/view/board/board.gd") as GDScript
	assert_that(script).is_not_null()
	if script == null:
		return
	var board: Node = script.new()
	board.call("__build_sprint_bar")
	board.set("__current_goal", "land it")
	if not Engine.is_editor_hint():
		board.call("__run_tracker", board.call("__goal_command_args", "done", "land it"))
		assert_that(board.get("__refresh_pid")).is_equal(-1)
		var pending: Array = board.get("__pending_tracker")
		assert_int(pending.size()).override_failure_message(
			"a headless run must not queue a Python process it can never start").is_equal(0)
	board.free()


func test_a_media_thumbnail_is_cached_and_downscaled() -> void:
	var script: GDScript = load("res://addons/kanban_tasks/view/details/details.gd") as GDScript
	assert_that(script).is_not_null()
	if script == null:
		return
	var details: Node = script.new()
	var absolute := ProjectSettings.globalize_path("user://kanban_thumb_test.png")
	var image := Image.create(320, 160, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.2, 0.4, 0.8, 1.0))
	assert_int(image.save_png(absolute)).override_failure_message(
		"cannot write the scratch PNG").is_equal(OK)
	var first: Variant = details.call("__thumbnail", absolute)
	assert_bool(first is Texture2D).override_failure_message(
		"a real PNG must decode to a texture").is_true()
	var again: Variant = details.call("__thumbnail", absolute)
	assert_bool(again is Texture2D and again == first).override_failure_message(
		"a second refresh must reuse the cached texture").is_true()
	if first is Texture2D:
		var texture: Texture2D = first
		assert_int(texture.get_width()).is_equal(96)
		assert_int(texture.get_height()).is_equal(48)
	assert_bool(details.call("__thumbnail", absolute + ".missing") == null).is_true()
	DirAccess.remove_absolute(absolute)
	details.free()


func test_a_renamed_done_column_still_closes_and_a_task_round_trips_its_stamp() -> void:
	var legacy: STAGE = STAGE.new()
	legacy.from_json({"title": " Done ", "tasks": []})
	assert_bool(legacy.is_done_stage()).override_failure_message(
		"a `Done` column closes tasks even with is_done false, like Tools/kanban_board.py").is_true()
	var shipped: STAGE = STAGE.new()
	shipped.from_json({"title": "Shipped", "tasks": [], "is_done": true})
	assert_bool(shipped.is_done_stage()).is_true()
	var open_stage: STAGE = STAGE.new()
	open_stage.from_json({"title": "Backend", "tasks": []})
	assert_bool(open_stage.is_done_stage()).is_false()
	var task: TASK = TASK.new()
	task.from_json({
		"title": "x", "description": "", "category": "c1", "steps": [],
		"completed_at": "2026-12-21T10:00:00+00:00",
	})
	assert_str(task.completed_at).is_equal("2026-12-21T10:00:00+00:00")
	assert_str(str(task.to_json().get("completed_at"))).is_equal("2026-12-21T10:00:00+00:00")


func test_a_task_closed_today_is_stamped_then_archived_after_thirty_days() -> void:
	var board: BOARD = BOARD.new()
	board.from_json(_board_json())
	var now: int = 1798000000
	board.get_stage("s1").tasks = ["t1"]
	board.get_stage("s2").tasks = ["t2"]

	var counts: Dictionary = board.prune_completed_tasks(30, now)
	assert_that(counts.get("stamped")).override_failure_message(
		"a task already in the Done column must get a grace period, not a delete").is_equal(1)
	assert_that(counts.get("archived")).is_equal(0)
	var stamp: String = board.get_task("t2").completed_at
	assert_bool(stamp.ends_with("+00:00")).override_failure_message(
		"the stamp must be UTC with an offset, got '%s'" % stamp).is_true()

	var young: Dictionary = board.prune_completed_tasks(30, now + 29 * 86400)
	assert_that(young.get("archived")).override_failure_message("29 days is not 30").is_equal(0)
	var old: Dictionary = board.prune_completed_tasks(30, now + 31 * 86400)
	assert_that(old.get("archived")).is_equal(1)
	assert_bool("t2" in board.get_tasks()).override_failure_message(
		"the archived task must leave the board").is_false()
	assert_bool("t2" in board.get_stage("s2").tasks).override_failure_message(
		"the archived task must leave its column").is_false()
	assert_int(board.next_code).is_equal(3)


func test_a_task_that_never_closed_is_never_archived() -> void:
	var board: BOARD = BOARD.new()
	board.from_json(_board_json())
	board.get_task("t1").completed_at = "2026-01-01T00:00:00+00:00"
	var counts: Dictionary = board.prune_completed_tasks(30, 1798000000)
	assert_that(counts.get("cleared")).is_equal(1)
	assert_that(counts.get("archived")).is_equal(0)
	assert_str(board.get_task("t1").completed_at).is_empty()
	assert_int(board.get_task_count()).is_equal(2)


func test_the_shared_stamp_rule_starts_the_clock_on_entering_done() -> void:
	var board: BOARD = BOARD.new()
	board.from_json(_board_json())
	board.stamp_completed_at("t1", "s2")
	assert_str(board.get_task("t1").completed_at).is_not_empty()
	var first: String = board.get_task("t1").completed_at
	board.stamp_completed_at("t1", "s2")
	assert_str(board.get_task("t1").completed_at).override_failure_message(
		"re-entering the same column must not restart the 30 days").is_equal(first)
	board.stamp_completed_at("t1", "s1")
	assert_str(board.get_task("t1").completed_at).override_failure_message(
		"moving out of Done must clear the stamp").is_empty()


func test_a_board_with_no_done_column_archives_nothing() -> void:
	var board: BOARD = BOARD.new()
	board.from_json({
		"categories": [{"uuid": "c1", "title": "Task", "color": "569eff"}],
		"stages": [{"uuid": "s1", "title": "Backlog", "tasks": ["t1"]}],
		"tasks": [{"uuid": "t1", "title": "x", "description": "", "category": "c1",
			"steps": [], "completed_at": "2026-01-01T00:00:00+00:00"}],
		"layout": {"columns": [["s1"]]},
	})
	var counts: Dictionary = board.prune_completed_tasks(30, 1798000000)
	assert_that(counts.get("archived")).is_equal(0)
	assert_that(counts.get("cleared")).is_equal(1)
	assert_int(board.get_task_count()).is_equal(1)
