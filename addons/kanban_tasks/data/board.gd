@tool
extends "kanban_resource.gd"

## Manages the loading and saving of other data.


const __UUID := preload("../uuid/uuid.gd")
const __Category := preload("category.gd")
const __Layout := preload("layout.gd")
const __Stage := preload("stage.gd")
const __Task := preload("task.gd")
const __KanbanResource := preload("kanban_resource.gd")

## A closed task leaves the board this long after `completed_at`, so the Done column stays a list.
const DONE_ARCHIVE_DAYS: int = 30
const SECONDS_PER_DAY: int = 86400

var layout: __Layout:
	set(value):
		if layout:
			layout.changed.disconnect(__notify_changed)
		layout = value
		layout.changed.connect(__notify_changed)

var __categories: Dictionary
var __stages: Dictionary
var __tasks: Dictionary

## The next `#code` to hand out; persisted so a deleted task's code is never recycled.
var next_code: int = 1:
	set(value):
		next_code = value
		__notify_changed()


## Generates a json representation of the board.
func to_json() -> Dictionary:
	var dict := {}

	var category_data := __propagate_uuid_dict(__categories)
	dict["categories"] = category_data

	var stage_data := __propagate_uuid_dict(__stages)
	dict["stages"] = stage_data

	var task_data := __propagate_uuid_dict(__tasks)
	dict["tasks"] = task_data

	dict["layout"] = layout.to_json()

	dict["next_code"] = next_code

	return dict


## Save the board at `path`.
func save(path: String) -> void:
	var file = FileAccess.open(path, FileAccess.WRITE)
	if not file:
		push_error("Error " + str(FileAccess.get_open_error()) + " while opening file for saving board data at " + path)
		file.close()
		return

	var string := JSON.stringify(to_json(), "\t", false)
	file.store_string(string)
	file.close()


## Initializes the board state from json data.
func from_json(json: Dictionary) -> void:
	# ORDER: read the counter before tasks, or a repaired code mints a deleted task's number.
	if json.get("next_code") is float or json.get("next_code") is int:
		next_code = maxi(next_code, int(float(json["next_code"])))
	next_code = maxi(next_code, 1)

	__instantiate_uuid_array(json.get("categories", null), __Category, __add_category)
	__instantiate_uuid_array(json.get("stages", null), __Stage, __add_stage)
	__instantiate_uuid_array(json.get("tasks", null), __Task, __add_task)

	layout = __Layout.new([])
	if json.get("layout", null) is Dictionary:
		layout.from_json(json["layout"])
	else:
		push_warning("Loading incomplete board data which is missing layout data.")


## Loads the data from `path` into the current instance.
func load(path: String) -> void:
	var file = FileAccess.open(path, FileAccess.READ)
	if not file:
		push_error("Error " + str(FileAccess.get_open_error()) + " while opening file for loading board data at " + path)
		file.close()
		return

	var json = JSON.new()
	var err = json.parse(file.get_as_text())
	file.close()
	if err != OK:
		push_error("Error " + str(err) + " while parsing board at " + path + " to json. At line " + str(json.get_error_line()) + " the following problem occured:\n" + json.get_error_message())
		return

	if json.data.has("columns"):
		__from_legacy_file(json.data)
	else:
		from_json(json.data)


## Adds a category and returns the uuid which is associated with it.
func add_category(category: __Category, silent: bool = false) -> String:
	var res := __add_category(category)
	if not silent:
		__notify_changed()
	return res

## Returns the category associated with the given uuid or `null` if there is none.
func get_category(uuid: String) -> __Category:
	if not __categories.has(uuid) and uuid != "":
		push_warning('There is no category with the uuid "' + uuid + '".')
	return __categories.get(uuid, null)

## Returns the count of categories.
func get_category_count() -> int:
	return len(__categories)

## Returns the uuid's of all categories.
func get_categories() -> Array[String]:
	var temp: Array[String] = []
	temp.assign(__categories.keys())
	return temp

## Removes a category by uuid.
func remove_category(uuid: String, silent: bool = false) -> void:
	if __categories.has(uuid):
		__categories[uuid].changed.disconnect(__notify_changed)
		__categories.erase(uuid)
		if not silent:
			__notify_changed()
	else:
		push_warning("Trying to remove uuid wich is not associated with a category.")


## Adds a stage and returns the uuid which is associated with it.
func add_stage(stage: __Stage, silent: bool = false) -> String:
	var res := __add_stage(stage)
	if not silent:
		__notify_changed()
	return res

## Returns the stage associated with the given uuid or `null` if there is none.
func get_stage(uuid: String) -> __Stage:
	if not __stages.has(uuid) and uuid != "":
		push_warning('There is no stage with the uuid "' + uuid + '".')
	return __stages.get(uuid, null)

## Returns the count of stages.
func get_stage_count() -> int:
	return len(__stages)

## Returns the uuid's of all stages.
func get_stages() -> Array[String]:
	var temp: Array[String] = []
	temp.assign(__stages.keys())
	return temp

## Removes a stage by uuid.
func remove_stage(uuid: String, silent: bool = false) -> void:
	if __stages.has(uuid):
		__stages[uuid].changed.disconnect(__notify_changed)
		__stages.erase(uuid)
		if not silent:
			__notify_changed()
	else:
		push_warning("Trying to remove uuid wich is not associated with a stage.")


## Adds a task and returns the uuid which is associated with it.
func add_task(task: __Task, silent: bool = false) -> String:
	var res := __add_task(task)
	if not silent:
		__notify_changed()
	return res

## Returns the task associated with the given uuid or `null` if there is none.
func get_task(uuid: String) -> __Task:
	if not __tasks.has(uuid) and uuid != "":
		push_warning('There is no task with the uuid "' + uuid + '".')
	return __tasks.get(uuid, null)

## Returns the count of tasks.
func get_task_count() -> int:
	return len(__tasks)

## Returns the uuid's of all tasks.
func get_tasks() -> Array[String]:
	var temp: Array[String] = []
	temp.assign(__tasks.keys())
	return temp

## Removes a task by uuid.
func remove_task(uuid: String, silent: bool = false) -> void:
	if __tasks.has(uuid):
		if __tasks[uuid].changed.is_connected(__notify_changed):
			__tasks[uuid].changed.disconnect(__notify_changed)
		__tasks.erase(uuid)
		if not silent:
			__notify_changed()
	else:
		push_warning("Trying to remove uuid wich is not associated with a task.")


## Stamps a task that entered a closing column and archives one closed `max_age_days` ago.
## Returns `{stamped, cleared, archived}` so a caller can save only when the board moved.
func prune_completed_tasks(max_age_days: int = DONE_ARCHIVE_DAYS, now_unix: int = -1) -> Dictionary:
	var now: int = now_unix if now_unix > 0 else int(Time.get_unix_time_from_system())
	var cutoff: int = now - maxi(max_age_days, 1) * SECONDS_PER_DAY
	var counts: Dictionary = {"stamped": 0, "cleared": 0, "archived": 0}

	var closing: Array[String] = []
	for stage_uuid in get_stages():
		if get_stage(stage_uuid).is_done_stage():
			closing.append(stage_uuid)

	for task_uuid in get_tasks():
		var task: __Task = get_task(task_uuid)
		var closed := false
		for stage_uuid in closing:
			if task_uuid in get_stage(stage_uuid).tasks:
				closed = true
				break
		if not closed:
			if not task.completed_at.is_empty():
				task.completed_at = ""
				counts["cleared"] = int(counts["cleared"]) + 1
			continue

		var completed: int = __unix_of(task.completed_at)
		if completed <= 0:
			# GRACE: a task that predates this field gets its 30 days from the first open, not today.
			task.completed_at = __iso_of(now)
			counts["stamped"] = int(counts["stamped"]) + 1
		elif completed <= cutoff:
			__detach_task(task_uuid)
			remove_task(task_uuid, true)
			counts["archived"] = int(counts["archived"]) + 1
	return counts


## Stamps a task for the column it now sits in: entering a closing column starts its 30 days.
func stamp_completed_at(task_uuid: String, stage_uuid: String) -> void:
	var task: __Task = get_task(task_uuid)
	var closing: bool = not stage_uuid.is_empty() and get_stage(stage_uuid).is_done_stage()
	var next: String = task.completed_at
	if closing:
		if next.is_empty():
			next = __iso_of(int(Time.get_unix_time_from_system()))
	elif not next.is_empty():
		next = ""
	if next != task.completed_at:
		task.completed_at = next


# Internal version of `add_category` which can be provided with an uuid suggestion.
# The uuid that is passed can be altered by the board if it is already used by
# an other category. Therefore always use the returned uuid.
func __add_category(category: __Category, uuid: String = "") -> String:
	category.changed.connect(__notify_changed)

	if __categories.has(uuid):
		push_warning("The uuid " + uuid + ' is already used. A new one will be generated for the category "' + category.title + '".')

	if uuid == "":
		uuid = __UUID.v4()

	while uuid in __categories.keys():
		uuid = __UUID.v4()

	__categories[uuid] = category
	return uuid


# Internal version of `add_stage` which can be provided with an uuid suggestion.
func __add_stage(stage: __Stage, uuid: String = "") -> String:
	stage.changed.connect(__notify_changed)

	if __stages.has(uuid):
		push_warning("The uuid " + uuid + ' is already used. A new one will be generated for the stage "' + stage.title + '".')

	if uuid == "":
		uuid = __UUID.v4()

	while uuid in __stages.keys():
		uuid = __UUID.v4()

	__stages[uuid] = stage
	return uuid


# Internal version of `add_task` which can be provided with an uuid suggestion.
func __add_task(task: __Task, uuid: String = "") -> String:
	task.changed.connect(__notify_changed)
	__allocate_code(task)

	if __tasks.has(uuid):
		push_warning("The uuid " + uuid + ' is already used. A new one will be generated for the task "' + task.title + '".')

	if uuid == "":
		uuid = __UUID.v4()

	while uuid in __tasks.keys():
		uuid = __UUID.v4()

	__tasks[uuid] = task
	return uuid


# The one place a `#code` is minted: duplicates arrive with a used code, legacy tasks with 0.
func __allocate_code(task: __Task) -> void:
	if task.code <= 0 or __code_in_use(task.code):
		var candidate: int = maxi(next_code, 1)
		while __code_in_use(candidate):
			candidate += 1
		task.code = candidate
	next_code = maxi(next_code, task.code + 1)


func __code_in_use(value: int) -> bool:
	if value <= 0:
		return true
	for other in __tasks.values():
		if other.code == value:
			return true
	return false


# WHY: task.gd writes `<utc>+00:00`; the engine parser reads only `YYYY-MM-DDTHH:MM:SS`.
func __unix_of(stamp: String) -> int:
	var parts: PackedStringArray = stamp.strip_edges().split("T")
	if parts.size() != 2 or parts[0].length() != 10 or parts[1].length() < 8:
		return 0
	return Time.get_unix_time_from_datetime_string("%sT%s" % [parts[0], parts[1].substr(0, 8)])


func __iso_of(unix: int) -> String:
	return Time.get_datetime_string_from_unix_time(unix) + "+00:00"


func __detach_task(task_uuid: String) -> void:
	for stage_uuid in get_stages():
		var stage: __Stage = get_stage(stage_uuid)
		var tasks: Array[String] = stage.tasks
		if task_uuid in tasks:
			tasks.erase(task_uuid)
			stage.tasks = tasks


# HACK: `array` should have the type `Array` but then `null` could not be passed.
func __instantiate_uuid_array(array, type: Script, add_callback: Callable) -> void:
	if array == null:
		push_warning("Loading incomplete board data which is missing data for '" + type.resource_path + "'.")
		return

	for data in array:
		var instance: __KanbanResource = type.new()
		instance.from_json(data)
		add_callback.call(instance, data.get("uuid", ""))


# Converts a dictionary with (uuid, kanban_resource) pairs into a list
# json representations with the uuid added.
func __propagate_uuid_dict(dict: Dictionary) -> Array:
	var res := []
	for key in dict.keys():
		var json: Dictionary = {"uuid": key}
		json.merge(dict[key].to_json())
		res.append(json)
	return res


# TODO: Remove this sometime in the future.
## Loads a board from the old file format.
func __from_legacy_file(data: Dictionary) -> void:
	var categories: Array[String] = []
	var tasks: Array[String] = []
	var stages: Array[String] = []

	for c in data["categories"]:
		categories.append(
			__add_category(__Category.new(c["title"], c["color"])),
		)

	for t in data["tasks"]:
		tasks.append(
			__add_task(
				__Task.new(t["title"], t["details"], categories[t["category"]]),
			),
		)

	for s in data["stages"]:
		var contained_tasks: Array[String] = []
		for t in s["tasks"]:
			contained_tasks.append(tasks[t])
		stages.append(
			__add_stage(
				__Stage.new(s["title"], contained_tasks),
			),
		)

	var columns: Array[PackedStringArray] = []
	for c in data["columns"]:
		var column = PackedStringArray([])
		for s in c["stages"]:
			column.append(stages[s])
		columns.append(column)
	layout = __Layout.new(columns)
