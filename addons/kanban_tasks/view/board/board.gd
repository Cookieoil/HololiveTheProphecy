@tool
extends VBoxContainer

## The visual representation of a kanban board.


const __Singletons := preload("../../plugin_singleton/singletons.gd")
const __Shortcuts := preload("../shortcuts.gd")
const __EditContext := preload("../edit_context.gd")
const __BoardData := preload("../../data/board.gd")
const __StageScript := preload("../stage/stage.gd")
const __StageScene := preload("../stage/stage.tscn")
const __Filter := preload("../filter.gd")
const __SettingsScript := preload("../settings/settings.gd")

signal show_documentation()

const SUMMARY_PATH: String = "res://reports/sprint_summary.json"
const TRACKER_PATH: String = "res://Tools/sprint_tracker.py"
const AUTO_REFRESH_COOLDOWN_MSEC: int = 30000
const REFRESH_POLL_SECONDS: float = 0.25
const REFRESH_TIMEOUT_MSEC: int = 15000
const PYTHON_CANDIDATES: PackedStringArray = [
	"res://.venv/Scripts/pythonw.exe",
	"res://.venv/Scripts/python.exe",
	"res://.venv/bin/python",
]

var board_data: __BoardData

var __sprint_label: Label
var __goal_edit: LineEdit
var __goal_done: CheckBox
var __sprint_filter: CheckButton
var __refresh_timer: Timer
var __refresh_pid: int = -1
var __refresh_started_msec: int = 0
var __auto_refresh_msec: int = 0
var __summary_mtime: int = 0
var __current_goal: String = ""
var __pending_tracker: Array[PackedStringArray] = []

@onready var search_bar: LineEdit = %SearchBar
@onready var button_advanced_search: Button = %AdvancedSearch
@onready var button_show_categories: Button = %ShowCategories
@onready var button_show_descriptions: Button = %ShowDescriptions
@onready var button_show_steps: Button = %ShowSteps
@onready var button_documentation: Button = %Documentation
@onready var button_settings: Button = %Settings
@onready var column_holder: HBoxContainer = %ColumnHolder
@onready var settings: __SettingsScript = %SettingsView


func _ready():
	__build_sprint_bar()
	__refresh_timer = Timer.new()
	__refresh_timer.wait_time = REFRESH_POLL_SECONDS
	__refresh_timer.timeout.connect(__poll_refresh)
	add_child(__refresh_timer)
	request_sprint_refresh()
	update()
	board_data.layout.changed.connect(update)

	settings.board_data = board_data

	search_bar.text_changed.connect(__on_filter_changed)
	search_bar.text_submitted.connect(__on_search_bar_entered)
	button_advanced_search.toggled.connect(__on_filter_changed)

	button_show_categories.toggled.connect(__on_show_categories_toggled)
	button_show_descriptions.toggled.connect(__on_show_descriptions_toggled)
	button_show_steps.toggled.connect(__on_show_steps_toggled)

	notification(NOTIFICATION_THEME_CHANGED)

	await get_tree().create_timer(0.0).timeout
	var ctx: __EditContext = __Singletons.instance_of(__EditContext, self)

	ctx.settings.changed.connect(update)

	ctx.filter_changed.connect(__on_filter_changed_external)

	button_documentation.pressed.connect(func(): show_documentation.emit())
	button_documentation.visible = Engine.is_editor_hint()

	button_settings.pressed.connect(settings.popup_centered_ratio_no_fullscreen)


func _shortcut_input(event: InputEvent) -> void:
	if not __Shortcuts.should_handle_shortcut(self):
		return
	var shortcuts: __Shortcuts = __Singletons.instance_of(__Shortcuts, self)
	var ctx: __EditContext = __Singletons.instance_of(__EditContext, self)
	if not event.is_echo() and event.is_pressed():
		if shortcuts.search.matches_event(event):
			search_bar.grab_focus()
			get_viewport().set_input_as_handled()
		elif shortcuts.undo.matches_event(event):
			ctx.undo_redo.undo()
			get_viewport().set_input_as_handled()
		elif shortcuts.redo.matches_event(event):
			ctx.undo_redo.redo()
			get_viewport().set_input_as_handled()


func _notification(what):
	if what == NOTIFICATION_THEME_CHANGED and not is_part_of_edited_scene():
		if is_instance_valid(search_bar):
			search_bar.right_icon = get_theme_icon(&"Search", &"EditorIcons")
		if is_instance_valid(button_settings):
			button_settings.icon = get_theme_icon(&"Tools", &"EditorIcons")
		if is_instance_valid(button_documentation):
			button_documentation.icon = get_theme_icon(&"Help", &"EditorIcons")
		if is_instance_valid(button_advanced_search):
			button_advanced_search.icon = get_theme_icon(&"Zoom", &"EditorIcons")
		if is_instance_valid(button_show_categories):
			button_show_categories.icon = get_theme_icon(&"Rectangle", &"EditorIcons")
		if is_instance_valid(button_show_descriptions):
			button_show_descriptions.icon = get_theme_icon(&"Script", &"EditorIcons")
		if is_instance_valid(button_show_steps):
			button_show_steps.icon = get_theme_icon(&"FileList", &"EditorIcons")
		if is_instance_valid(settings):
			settings.on_theme_changed()


func update() -> void:
	for column in column_holder.get_children():
		column.queue_free()

	for column_data in board_data.layout.columns:
		var column_scroll = ScrollContainer.new()
		column_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		column_scroll.set_v_size_flags(Control.SIZE_EXPAND_FILL)
		column_scroll.set_h_size_flags(Control.SIZE_EXPAND_FILL)
		var column = VBoxContainer.new()
		column.set_v_size_flags(Control.SIZE_EXPAND_FILL)
		column.set_h_size_flags(Control.SIZE_EXPAND_FILL)

		column_scroll.add_child(column)
		column_holder.add_child(column_scroll)

		for uuid in column_data:
			var stage := __StageScene.instantiate()
			stage.board_data = board_data
			stage.data_uuid = uuid
			column.add_child(stage)

	var ctx: __EditContext = __Singletons.instance_of(__EditContext, self)
	button_show_categories.set_pressed_no_signal(ctx.settings.show_category_on_board)
	button_show_descriptions.set_pressed_no_signal(ctx.settings.show_description_preview)
	button_show_steps.set_pressed_no_signal(ctx.settings.show_steps_preview)
	if is_instance_valid(__sprint_label):
		__refresh_sprint_summary()


## Recomputes the sprint card off the editor thread: a subprocess writes reports/sprint_summary.json,
## and a poll timer reloads it once the process exits. Non-blocking on purpose - `OS.execute` would
## freeze the editor for the length of a Python start. `force` skips the 30s cooldown.
func request_sprint_refresh(force: bool = false) -> void:
	if not Engine.is_editor_hint():
		__refresh_sprint_summary()
		return
	if __refresh_pid > 0 and OS.is_process_running(__refresh_pid):
		return
	var now := Time.get_ticks_msec()
	if not force and __auto_refresh_msec > 0 and now - __auto_refresh_msec < AUTO_REFRESH_COOLDOWN_MSEC:
		__reload_summary_if_changed()
		return
	__auto_refresh_msec = now
	__start_tracker(__live_command_args())


func __live_command_args() -> PackedStringArray:
	return PackedStringArray([
		ProjectSettings.globalize_path(TRACKER_PATH), "--live", "--root", ProjectSettings.globalize_path("res://"),
	])


## The one command shape the goal row sends: `--set-day=<text>` rides the `=` form so a goal that
## opens with a dash is one argument, not a flag argparse refuses.
func __goal_command_args(action: String, goal: String) -> PackedStringArray:
	var arguments := PackedStringArray([ProjectSettings.globalize_path(TRACKER_PATH)])
	match action:
		"set":
			arguments.append("--set-day=" + goal)
		"done":
			arguments.append("--day-done")
		"undone":
			arguments.append("--day-undone")
	arguments.append("--root")
	arguments.append(ProjectSettings.globalize_path("res://"))
	return arguments


## A goal edit is a mutation, so it queues behind a running refresh instead of being dropped: an
## edit and a Won toggle inside one `--live` run must both land, in the order they were made.
func __run_tracker(arguments: PackedStringArray) -> void:
	if not Engine.is_editor_hint():
		__refresh_sprint_summary()
		return
	if __refresh_pid > 0 and OS.is_process_running(__refresh_pid):
		__pending_tracker.append(arguments)
		return
	__start_tracker(arguments)


func __start_tracker(arguments: PackedStringArray) -> void:
	__refresh_pid = OS.create_process(__resolve_python_executable(), arguments, false)
	if __refresh_pid <= 0:
		__refresh_pid = -1
		__reload_summary_if_changed()
		return
	__refresh_started_msec = Time.get_ticks_msec()
	if is_instance_valid(__refresh_timer) and __refresh_timer.is_inside_tree():
		__refresh_timer.start()


# Do not use parameters the method is bound to diffrent signals.
func __on_filter_changed(param1: Variant = null):
	var ctx: __EditContext = __Singletons.instance_of(__EditContext, self)

	if ctx.filter_changed.is_connected(__on_filter_changed_external):
		ctx.filter_changed.disconnect(__on_filter_changed_external)

	ctx.filter = __Filter.new(
		search_bar.text, button_advanced_search.button_pressed,
		is_instance_valid(__sprint_filter) and __sprint_filter.button_pressed
	)

	ctx.filter_changed.connect(__on_filter_changed_external)


func __on_search_bar_entered(filter: String):
	button_advanced_search.grab_focus()


func __on_filter_changed_external():
	if is_instance_valid(__sprint_filter):
		__sprint_filter.set_pressed_no_signal(false)
	search_bar.text = ""


func __on_show_categories_toggled(button_pressed: bool):
	var ctx: __EditContext = __Singletons.instance_of(__EditContext, self)
	ctx.settings.show_category_on_board = button_pressed


func __on_show_descriptions_toggled(button_pressed: bool):
	var ctx: __EditContext = __Singletons.instance_of(__EditContext, self)
	ctx.settings.show_description_preview = button_pressed


func __on_show_steps_toggled(button_pressed: bool):
	var ctx: __EditContext = __Singletons.instance_of(__EditContext, self)
	ctx.settings.show_steps_preview = button_pressed


func __build_sprint_bar() -> void:
	var bar := PanelContainer.new()
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	bar.add_child(row)
	var text_column := VBoxContainer.new()
	text_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_column.add_theme_constant_override(&"separation", 0)
	__sprint_label = Label.new()
	__sprint_label.add_theme_font_size_override(&"font_size", 13)
	text_column.add_child(__sprint_label)
	var goal_row := HBoxContainer.new()
	goal_row.add_theme_constant_override(&"separation", 6)
	var goal_prefix := Label.new()
	goal_prefix.text = "Goal:"
	goal_prefix.add_theme_font_size_override(&"font_size", 11)
	goal_prefix.modulate = Color(1.0, 1.0, 1.0, 0.7)
	goal_prefix.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	goal_row.add_child(goal_prefix)
	__goal_edit = LineEdit.new()
	__goal_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	__goal_edit.flat = true
	__goal_edit.add_theme_font_size_override(&"font_size", 11)
	__goal_edit.placeholder_text = "Set today's goal... (Enter to save)"
	__goal_edit.tooltip_text = "Click to set today's goal. Enter saves, Esc cancels."
	__goal_edit.text_submitted.connect(__on_goal_submitted)
	__goal_edit.focus_exited.connect(__on_goal_focus_exited)
	__goal_edit.gui_input.connect(__on_goal_gui_input)
	goal_row.add_child(__goal_edit)
	__goal_done = CheckBox.new()
	__goal_done.text = "Won"
	__goal_done.tooltip_text = "Mark today's goal as won."
	__goal_done.add_theme_font_size_override(&"font_size", 11)
	__goal_done.toggled.connect(__on_goal_done_toggled)
	goal_row.add_child(__goal_done)
	text_column.add_child(goal_row)
	row.add_child(text_column)
	__sprint_filter = CheckButton.new()
	__sprint_filter.text = "Sprint only"
	__sprint_filter.tooltip_text = "Show only the tasks committed to this sprint."
	__sprint_filter.toggled.connect(__on_filter_changed)
	row.add_child(__sprint_filter)
	var refresh := Button.new()
	refresh.text = "Refresh"
	refresh.tooltip_text = "Recompute today's hours and goal, then reload the card."
	refresh.pressed.connect(__on_refresh_pressed)
	row.add_child(refresh)
	add_child(bar)
	move_child(bar, 0)
	__refresh_sprint_summary()


func __on_goal_submitted(text: String) -> void:
	__goal_edit.accept_event()
	__commit_goal(text)
	__goal_edit.release_focus()


func __on_goal_focus_exited() -> void:
	__commit_goal(__goal_edit.text)


# ORDER: revert before release_focus; the focus_exited that follows must read the saved goal.
func __on_goal_gui_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
			__goal_edit.text = __current_goal
			__goal_edit.accept_event()
			__goal_edit.release_focus()


func __on_goal_done_toggled(pressed: bool) -> void:
	if __current_goal.is_empty():
		__goal_done.set_pressed_no_signal(false)
		return
	__run_tracker(__goal_command_args("done" if pressed else "undone", __current_goal))


func __commit_goal(text: String) -> void:
	var trimmed := text.strip_edges()
	if trimmed.is_empty() or trimmed == __current_goal:
		__goal_edit.text = __current_goal
		return
	__current_goal = trimmed
	__goal_edit.text = trimmed
	__goal_done.set_pressed_no_signal(false)
	__goal_done.disabled = false
	__run_tracker(__goal_command_args("set", trimmed))


func __apply_goal(text: String, won: bool) -> void:
	# ORDER: a queued mutation has not republished the card yet, so the summary on disk is stale.
	if not __pending_tracker.is_empty():
		return
	__current_goal = text
	if is_instance_valid(__goal_edit) and not __goal_edit.has_focus():
		__goal_edit.text = text
	if is_instance_valid(__goal_done):
		__goal_done.set_pressed_no_signal(won)
		__goal_done.disabled = text.is_empty()


func __load_summary() -> Dictionary:
	if not FileAccess.file_exists(SUMMARY_PATH):
		return {}
	var file := FileAccess.open(SUMMARY_PATH, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	return parsed if parsed is Dictionary else {}


func __freshness_stamp(summary: Dictionary, today: String = "") -> String:
	var generated := str(summary.get("generated", ""))
	var at := generated.find("T")
	if at < 0 or generated.length() < at + 6:
		return ""
	var clock := generated.substr(at + 1, 5)
	var date := generated.substr(0, at)
	if date.length() != 10:
		return "  as of " + clock
	var reference := today if not today.is_empty() else Time.get_date_string_from_system()
	if date != reference:
		return "  as of " + date.substr(5) + " " + clock
	return "  as of " + clock


func __refresh_sprint_summary() -> void:
	if not is_instance_valid(__sprint_label):
		return
	var summary := __load_summary()
	__summary_mtime = __current_summary_mtime()
	if summary.is_empty():
		__sprint_label.text = "Sprint  no summary yet - run: python Tools/sprint_tracker.py"
		__apply_goal("", false)
		return
	var sprint: Dictionary = summary.get("sprint", {})
	var hours: Dictionary = summary.get("hours", {})
	var tasks: Dictionary = summary.get("tasks", {})
	var goal: Dictionary = summary.get("goal", {})
	var standing := ""
	var day_value: Variant = sprint.get("day", null)
	if day_value != null:
		standing = "  day %d/%d" % [int(day_value), int(sprint.get("days", 0))]
	var verdict_count := 0
	var verdicts: Variant = summary.get("verdicts", [])
	if verdicts is Array:
		verdict_count = verdicts.size()
	var verdict := "OK" if verdict_count == 0 else "%d item(s)" % verdict_count
	__sprint_label.text = "%s%s  |  tasks %d/%d  |  today %.1fh/%.1fh%s  |  sprint %.1fh/%.1fh  |  %s" % [
		str(sprint.get("name", "sprint")), standing, int(tasks.get("done", 0)),
		int(tasks.get("total", 0)), float(hours.get("today", 0.0)),
		float(hours.get("daily_cap", 0.0)), __freshness_stamp(summary),
		float(hours.get("sprint", 0.0)), float(hours.get("weekly_cap", 0.0)), verdict,
	]
	var goal_text := str(goal.get("text", "")).strip_edges()
	var won: bool = goal.get("done", false) == true
	__apply_goal(goal_text, won)
	if is_instance_valid(__goal_edit):
		var stretch := str(goal.get("stretch", "")).strip_edges()
		if stretch.is_empty():
			__goal_edit.tooltip_text = "Click to set today's goal. Enter saves, Esc cancels."
		else:
			__goal_edit.tooltip_text = "Stretch: " + stretch + "\nClick to set today's goal. Enter saves, Esc cancels."


func __resolve_python_executable() -> String:
	for relative in PYTHON_CANDIDATES:
		var candidate := ProjectSettings.globalize_path(relative)
		if FileAccess.file_exists(candidate):
			return candidate
	return "python"


func __poll_refresh() -> void:
	if __refresh_pid <= 0:
		__finish_refresh()
		return
	if not OS.is_process_running(__refresh_pid):
		__finish_refresh()
		return
	if Time.get_ticks_msec() - __refresh_started_msec > REFRESH_TIMEOUT_MSEC:
		OS.kill(__refresh_pid)
		__finish_refresh()


func __finish_refresh() -> void:
	__refresh_pid = -1
	if is_instance_valid(__refresh_timer):
		__refresh_timer.stop()
	__refresh_sprint_summary()
	if not __pending_tracker.is_empty():
		var next: PackedStringArray = __pending_tracker.pop_front()
		__start_tracker(next)


func __current_summary_mtime() -> int:
	if not FileAccess.file_exists(SUMMARY_PATH):
		return 0
	return FileAccess.get_modified_time(SUMMARY_PATH)


func __reload_summary_if_changed() -> void:
	if __current_summary_mtime() == __summary_mtime:
		return
	__refresh_sprint_summary()


func __on_refresh_pressed() -> void:
	request_sprint_refresh(true)
