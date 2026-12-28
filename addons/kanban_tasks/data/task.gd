@tool
extends "kanban_resource.gd"

## Data of a task.


const __Step := preload("step.gd")

var title: String:
	set(value):
		title = value
		__notify_changed()

var description: String:
	set(value):
		description = value
		__notify_changed()

var category: String:
	set(value):
		category = value
		__notify_changed()

var steps: Array[__Step]:
	get:
		return steps.duplicate()
	set(value):
		steps = value
		__notify_changed()

## Immutable board-wide identity, `#<code>` in the UI and in a commit subject.
var code: int = 0:
	set(value):
		code = value
		__notify_changed()

## Whether this task is one of the sprint's commitments, tracked by Tools/sprint_tracker.py.
var in_sprint: bool = false:
	set(value):
		in_sprint = value
		__notify_changed()

## The Shape Up appetite in hours, 0 when the task is not time-boxed.
var appetite_hours: float = 0.0:
	set(value):
		appetite_hours = value
		__notify_changed()

## When the task was created, so a scope match cannot bill work that predates it.
var created_at: String = "":
	set(value):
		created_at = value
		__notify_changed()

## When the task entered a closing column, so `Board.prune_completed_tasks()` can archive it.
var completed_at: String = "":
	set(value):
		completed_at = value
		__notify_changed()

## Conventional-commit scopes this task owns, the fallback when a commit names no `#code`.
var scopes: Array[String] = []:
	get:
		return scopes.duplicate()
	set(value):
		scopes = value
		__notify_changed()

## Reference images and clips, each `{path, kind, caption}` under the board's media folder.
var attachments: Array[Dictionary] = []:
	get:
		return attachments.duplicate(true)
	set(value):
		attachments = value
		__notify_changed()


func _init(p_title: String = "", p_description: String = "", p_category: String = "", p_steps: Array[__Step] = []) -> void:
	title = p_title
	description = p_description
	category = p_category
	steps = p_steps
	super._init()
	if not p_title.is_empty() and created_at.is_empty():
		created_at = Time.get_datetime_string_from_system(true) + "+00:00"


func add_step(step: __Step, silent: bool = false) -> void:
	var new_steps = steps
	new_steps.append(step)
	steps = new_steps
	step.changed.connect(__notify_changed)
	if not silent:
		__notify_changed()


func to_json() -> Dictionary:
	var s: Array[Dictionary] = []
	for step in steps:
		s.append(step.to_json())

	return {
		"title": title,
		"description": description,
		"category": category,
		"steps": s,
		"code": code,
		"in_sprint": in_sprint,
		"appetite_hours": appetite_hours,
		"created_at": created_at,
		"completed_at": completed_at,
		"scopes": scopes.duplicate(),
		"attachments": attachments.duplicate(true),
	}


func from_json(json: Dictionary) -> void:
	if json.has("title"):
		title = json["title"]
	else:
		push_warning("Loading incomplete json data which is missing a title.")

	if json.has("description"):
		description = json["description"]
	else:
		push_warning("Loading incomplete json data which is missing a description.")

	if json.has("category"):
		category = json["category"]
	else:
		push_warning("Loading incomplete json data which is missing a category.")

	if json.has("steps"):
		var s: Array[__Step] = []
		for step in json["steps"]:
			s.append(__Step.new())
			s[-1].from_json(step)
			s[-1].changed.connect(__notify_changed)
		steps = s
	else:
		push_warning("Loading incomplete json data which is missing steps.")

	code = int(float(json["code"])) if json.has("code") else 0
	in_sprint = bool(json["in_sprint"]) if json.has("in_sprint") else false
	appetite_hours = float(json["appetite_hours"]) if json.has("appetite_hours") else 0.0
	created_at = str(json["created_at"]) if json.has("created_at") else ""
	completed_at = str(json["completed_at"]) if json.has("completed_at") else ""

	var loaded_scopes: Array[String] = []
	if json.has("scopes") and json["scopes"] is Array:
		for scope in json["scopes"]:
			loaded_scopes.append(str(scope))
	scopes = loaded_scopes

	var loaded_attachments: Array[Dictionary] = []
	if json.has("attachments") and json["attachments"] is Array:
		for attachment in json["attachments"]:
			if attachment is Dictionary:
				loaded_attachments.append(attachment.duplicate(true))
	attachments = loaded_attachments
