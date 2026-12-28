@tool
extends "kanban_resource.gd"

## Data of a stage.


## SYNC: mirrors `DONE_STAGE_TITLES` in Tools/kanban_board.py - a renamed legacy column closes tasks.
const DONE_TITLES: PackedStringArray = ["done", "shipped", "completed", "closed", "archive", "archived"]
var title: String:
	set(value):
		title = value
		__notify_changed()

var tasks: Array[String] = []:
	get:
		# Pass by value to avoid appending without emitting `changed`.
		return tasks.duplicate()
	set(value):
		tasks = value
		__notify_changed()

## Whether this column closes a task: the tracker reads it, so it is data, not a title match.
var is_done: bool = false:
	set(value):
		is_done = value
		__notify_changed()


func _init(p_title: String = "", p_tasks: Array[String] = []) -> void:
	title = p_title
	tasks = p_tasks
	super._init()


## Whether a task in this column is done: `is_done` decides, a renamed legacy column falls back to its title.
func is_done_stage() -> bool:
	return is_done or DONE_TITLES.has(title.strip_edges().to_lower())


func to_json() -> Dictionary:
	return {
		"title": title,
		"tasks": tasks,
		"is_done": is_done,
	}


func from_json(json: Dictionary) -> void:
	if json.has("title"):
		title = json["title"]
	else:
		push_warning("Loading incomplete json data which is missing a title.")

	if json.has("is_done"):
		is_done = bool(json["is_done"])
	else:
		is_done = false

	if json.has("tasks"):
		# HACK: Workaround for casting to typed array.
		var s: Array[String] = []
		for i in json["tasks"]:
			s.append(i)

		tasks = s
	else:
		push_warning("Loading incomplete json data which is missing a list of tasks.")
