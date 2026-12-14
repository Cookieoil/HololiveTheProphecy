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

var board_data: __BoardData

var __sprint_label: Label
var __goal_label: Label
var __sprint_filter: CheckButton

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
	__goal_label = Label.new()
	__goal_label.add_theme_font_size_override(&"font_size", 11)
	__goal_label.modulate = Color(1.0, 1.0, 1.0, 0.7)
	text_column.add_child(__sprint_label)
	text_column.add_child(__goal_label)
	row.add_child(text_column)
	__sprint_filter = CheckButton.new()
	__sprint_filter.text = "Sprint only"
	__sprint_filter.tooltip_text = "Show only the tasks committed to this sprint."
	__sprint_filter.toggled.connect(__on_sprint_filter_toggled)
	row.add_child(__sprint_filter)
	var refresh := Button.new()
	refresh.text = "Refresh"
	refresh.tooltip_text = "Re-read reports/sprint_summary.json."
	refresh.pressed.connect(__refresh_sprint_summary)
	row.add_child(refresh)
	add_child(bar)
	move_child(bar, 0)
	__refresh_sprint_summary()


func __on_sprint_filter_toggled(pressed: bool) -> void:
	var ctx: __EditContext = __Singletons.instance_of(__EditContext, self)
	ctx.filter = __Filter.new(search_bar.text, button_advanced_search.button_pressed, pressed)


func __load_summary() -> Dictionary:
	if not FileAccess.file_exists(SUMMARY_PATH):
		return {}
	var file := FileAccess.open(SUMMARY_PATH, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	return parsed if parsed is Dictionary else {}


func __refresh_sprint_summary() -> void:
	if not is_instance_valid(__sprint_label):
		return
	var summary := __load_summary()
	if summary.is_empty():
		__sprint_label.text = "Sprint  no summary yet - run: python Tools/sprint_tracker.py"
		__goal_label.text = ""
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
	__sprint_label.text = "%s%s  |  tasks %d/%d  |  today %.1fh/%.1fh  |  sprint %.1fh/%.1fh  |  %s" % [
		str(sprint.get("name", "sprint")), standing, int(tasks.get("done", 0)),
		int(tasks.get("total", 0)), float(hours.get("today", 0.0)),
		float(hours.get("daily_cap", 0.0)), float(hours.get("sprint", 0.0)),
		float(hours.get("weekly_cap", 0.0)), verdict,
	]
	var goal_text := str(goal.get("text", "")).strip_edges()
	var won: bool = goal.get("done", false) == true
	if goal_text.is_empty():
		__goal_label.text = "goal: not set - /sprint --set-day"
	else:
		__goal_label.text = "goal: " + goal_text + ("  [won]" if won else "")
