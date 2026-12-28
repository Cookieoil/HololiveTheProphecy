@tool
extends AcceptDialog


const __BoardData := preload("../../data/board.gd")
const __StepData := preload("../../data/step.gd")
const __TaskData := preload("../../data/task.gd")
const __StepEntry := preload("../details/step_entry.gd")
const __Singletons := preload("../../plugin_singleton/singletons.gd")
const __EditContext := preload("../edit_context.gd")

# WHY: 34 reference images must not grow the dialog, so the list caps and scrolls.
const MEDIA_ROW_HEIGHT: float = 56.0
const MEDIA_MAX_HEIGHT: float = 200.0
const MEDIA_EMPTY_HEIGHT: float = 24.0
# WHY: 38 files totalling 15 MB would re-decode on every update() without a thumbnail cache.
const MEDIA_THUMB_PIXELS: int = 96
const MEDIA_THUMB_CACHE_LIMIT: int = 256

var board_data: __BoardData
var data_uuid: String

var __step_data: __StepData

var __updating_meta: bool = false
var __code_label: Label
var __sprint_check: CheckBox
var __appetite_spin: SpinBox
var __scopes_edit: LineEdit
var __media_list: VBoxContainer
var __media_scroll: ScrollContainer
var __thumb_cache: Dictionary = {}
var __file_dialog: FileDialog

@onready var category_select: OptionButton = %Category
@onready var h_split_container: HSplitContainer = %HSplitContainer
@onready var description_edit: TextEdit = %Description
@onready var step_holder: VBoxContainer = %StepHolder
@onready var steps_panel_container: PanelContainer = %PanelContainer
@onready var create_step_edit: LineEdit = %CreateStepEdit
@onready var step_details: VBoxContainer = %StepDetails
@onready var close_step_details_button: Button = %CloseStepDetails
@onready var step_edit: TextEdit = %StepEdit


func _ready() -> void:
	__build_task_tools()
	about_to_popup.connect(__on_about_to_popup)
	create_step_edit.text_submitted.connect(__create_step)
	close_step_details_button.pressed.connect(__close_step_details)
	notification(NOTIFICATION_THEME_CHANGED)
	step_holder.entry_action_triggered.connect(__on_step_action_triggered)
	step_holder.entry_move_requesed.connect(__step_move_requesed)

	visibility_changed.connect(__save_internal_state)


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED and not is_part_of_edited_scene():
		if is_instance_valid(steps_panel_container):
			steps_panel_container.add_theme_stylebox_override(&"panel", get_theme_stylebox(&"panel", &"Panel"))
		if is_instance_valid(create_step_edit):
			create_step_edit.right_icon = get_theme_icon(&"Add", &"EditorIcons")
		if is_instance_valid(close_step_details_button):
			close_step_details_button.icon = get_theme_icon(&"Close", &"EditorIcons")


func update() -> void:
	if description_edit.text_changed.is_connected(__on_description_changed):
		description_edit.text_changed.disconnect(__on_description_changed)
	if description_edit.text != board_data.get_task(data_uuid).description:
		description_edit.text = board_data.get_task(data_uuid).description
	description_edit.text_changed.connect(__on_description_changed)

	title = "Task Details: " + board_data.get_task(data_uuid).title

	if category_select.item_selected.is_connected(__on_category_selected):
		category_select.item_selected.disconnect(__on_category_selected)
	category_select.clear()
	for uuid in board_data.get_categories():
		var i = Image.create(16, 16, false, Image.FORMAT_RGB8)
		i.fill(board_data.get_category(uuid).color)
		var t = ImageTexture.create_from_image(i)
		category_select.add_icon_item(t, board_data.get_category(uuid).title)
		category_select.set_item_metadata(-1, uuid)
		if uuid == board_data.get_task(data_uuid).category:
			category_select.select(category_select.item_count - 1)

	category_select.item_selected.connect(__on_category_selected)

	step_holder.clear_steps()
	for step in board_data.get_task(data_uuid).steps:
		step_holder.add_step(step)
	for entry in step_holder.get_step_entries():
		entry.being_edited = (entry.step_data == __step_data)

	var ctx: __EditContext = __Singletons.instance_of(__EditContext, self)

	step_details.visible  = is_instance_valid(__step_data)
	description_edit.visible = not (ctx.settings.edit_step_details_exclusively and is_instance_valid(__step_data))
	if is_instance_valid(__step_data):
		if step_edit.text_changed.is_connected(__on_step_details_changed):
			step_edit.text_changed.disconnect(__on_step_details_changed)
		step_edit.text = __step_data.details
		step_edit.text_changed.connect(__on_step_details_changed)
	__refresh_task_tools()


# Workaround for godotengine/godot#70451
func popup_centered_ratio_no_fullscreen(ratio: float = 0.8) -> void:
	var viewport: Viewport = get_parent().get_viewport()
	popup(Rect2i(Vector2(viewport.position) + viewport.size / 2.0 - viewport.size * ratio / 2.0, viewport.size * ratio))


func edit_step_details(step: __StepData) -> void:
	if is_instance_valid(__step_data):
		__step_data.changed.disconnect(update)
	__step_data = step
	__step_data.changed.connect(update)
	update()
	step_edit.set_caret_line(step_edit.get_line_count())
	step_edit.set_caret_column(len(step_edit.get_line(step_edit.get_line_count() - 1)))
	step_edit.grab_focus.call_deferred()


func move_step_up(step: __StepData) -> void:
	var steps = board_data.get_task(data_uuid).steps
	if step in steps and steps[0] != step:
		var index = steps.find(step)
		steps.erase(step)
		steps.insert(index - 1, step)
		board_data.get_task(data_uuid).steps = steps
		update()


func move_step_down(step: __StepData) -> void:
	var steps = board_data.get_task(data_uuid).steps
	if step in steps and steps[-1] != step:
		var index = steps.find(step)
		steps.erase(step)
		steps.insert(index + 1, step)
		board_data.get_task(data_uuid).steps = steps
		update()


func delete_step(step: __StepData) -> void:
	close_step_details(step)
	var steps = board_data.get_task(data_uuid).steps
	if step in steps:
		steps.erase(step)
		board_data.get_task(data_uuid).steps = steps
		update()


func close_step_details(step: __StepData) -> void:
	if __step_data == step:
		__close_step_details()


func __on_step_action_triggered(entry: __StepEntry, action: __StepEntry.Actions) -> void:
	match action:
		__StepEntry.Actions.EDIT_HARD:
			edit_step_details(entry.step_data)
		__StepEntry.Actions.EDIT_SOFT:
			if is_instance_valid(__step_data):
				edit_step_details(entry.step_data)
		__StepEntry.Actions.CLOSE:
			close_step_details(entry.step_data)
		__StepEntry.Actions.DELETE:
			delete_step(entry.step_data)
		__StepEntry.Actions.MOVE_UP:
			move_step_up(entry.step_data)
		__StepEntry.Actions.MOVE_DOWN:
			move_step_down(entry.step_data)


func __step_move_requesed(moved_entry: __StepEntry, target_entry: __StepEntry, move_after_target: bool) -> void:
	var steps = board_data.get_task(data_uuid).steps
	var moved_idx = steps.find(moved_entry.step_data)
	var target_idx = steps.find(target_entry.step_data)
	if moved_idx < 0 or target_idx < 0 or moved_idx == target_idx:
		return
	steps.erase(moved_entry.step_data)
	if moved_idx < target_idx:
		target_idx -= 1
	if move_after_target:
		steps.insert(target_idx + 1, moved_entry.step_data)
	else:
		steps.insert(target_idx, moved_entry.step_data)
	board_data.get_task(data_uuid).steps = steps
	update()


func __load_internal_state() -> void:
	var ctx: __EditContext = __Singletons.instance_of(__EditContext, self)
	if ctx.settings.internal_states.has("details_editor_step_holder_width"):
		h_split_container.split_offset = ctx.settings.internal_states["details_editor_step_holder_width"]


func __save_internal_state() -> void:
	if not visible:
		var ctx: __EditContext = __Singletons.instance_of(__EditContext, self)
		ctx.settings.set_internal_state("details_editor_step_holder_width", h_split_container.split_offset)


func __close_step_details() -> void:
	__step_data.changed.disconnect(update)
	__step_data = null
	update()


func __on_step_details_changed() -> void:
	if __step_data.changed.is_connected(update):
		__step_data.changed.disconnect(update)
	__step_data.details = step_edit.text
	__step_data.changed.connect(update)


func __on_about_to_popup() -> void:
	if is_instance_valid(__step_data):
		__close_step_details()
	update()
	__load_internal_state()
	if board_data.get_task(data_uuid).description.is_empty():
		description_edit.grab_focus.call_deferred()


func __on_description_changed() -> void:
	board_data.get_task(data_uuid).description = description_edit.text


func __on_category_selected(index: int) -> void:
	board_data.get_task(data_uuid).category = category_select.get_item_metadata(index)


func __create_step(text: String) -> void:
	if text.is_empty():
		return
	var task = board_data.get_task(data_uuid)
	var data = __StepData.new(text)
	task.add_step(data)
	create_step_edit.text = ""
	update()
	for step in step_holder.get_step_entries():
		if step.step_data == data:
			step.grab_focus.call_deferred()


func __build_task_tools() -> void:
	var content := get_node_or_null(^"VBoxContainer") as VBoxContainer
	if content == null:
		return

	var header := HBoxContainer.new()
	__code_label = Label.new()
	__code_label.add_theme_font_size_override(&"font_size", 15)
	header.add_child(__code_label)
	var copy_handle := Button.new()
	copy_handle.text = "Copy #code"
	copy_handle.tooltip_text = "Copy this task's handle for a commit subject or a prompt."
	copy_handle.pressed.connect(__copy_handle)
	header.add_child(copy_handle)
	var copy_prompt := Button.new()
	copy_prompt.text = "Copy plan prompt"
	copy_prompt.tooltip_text = "Copy `Make a plan for task #<code>` for the agent."
	copy_prompt.pressed.connect(__copy_prompt)
	header.add_child(copy_prompt)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	content.add_child(header)
	content.move_child(header, 0)

	var meta := HBoxContainer.new()
	meta.add_theme_constant_override(&"separation", 8)
	__sprint_check = CheckBox.new()
	__sprint_check.text = "In sprint"
	__sprint_check.tooltip_text = "Commit this task to the sprint the tracker measures."
	__sprint_check.toggled.connect(__on_sprint_toggled)
	meta.add_child(__sprint_check)
	meta.add_child(__label("Appetite (h)"))
	__appetite_spin = SpinBox.new()
	__appetite_spin.min_value = 0.0
	__appetite_spin.max_value = 999.0
	__appetite_spin.step = 0.5
	__appetite_spin.suffix = "h"
	__appetite_spin.custom_minimum_size = Vector2(90, 0)
	__appetite_spin.value_changed.connect(__on_appetite_changed)
	meta.add_child(__appetite_spin)
	meta.add_child(__label("Scopes"))
	__scopes_edit = LineEdit.new()
	__scopes_edit.placeholder_text = "cards, hud"
	__scopes_edit.tooltip_text = "Conventional-commit scopes this task owns (comma separated)."
	__scopes_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	__scopes_edit.text_submitted.connect(__on_scopes_submitted)
	__scopes_edit.focus_exited.connect(__commit_scopes)
	meta.add_child(__scopes_edit)
	content.add_child(meta)
	content.move_child(meta, 1)

	var media := VBoxContainer.new()
	media.add_child(__label("Reference media (images and clips the agent can read)"))
	var media_buttons := HBoxContainer.new()
	var add_file := Button.new()
	add_file.text = "Add File"
	add_file.pressed.connect(__pick_media_file)
	media_buttons.add_child(add_file)
	var paste := Button.new()
	paste.text = "Paste Image"
	paste.tooltip_text = "Save an image from the clipboard under kanban_media/."
	paste.pressed.connect(__paste_image)
	media_buttons.add_child(paste)
	media.add_child(media_buttons)
	__media_list = VBoxContainer.new()
	__media_list.name = "MediaList"
	__media_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	__media_scroll = ScrollContainer.new()
	__media_scroll.name = "MediaScroll"
	__media_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	__media_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	__media_scroll.custom_minimum_size = Vector2(0.0, MEDIA_EMPTY_HEIGHT)
	__media_scroll.add_child(__media_list)
	media.add_child(__media_scroll)
	content.add_child(media)

	__file_dialog = FileDialog.new()
	__file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	__file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	__file_dialog.add_filter("*.png, *.jpg, *.jpeg, *.webp, *.gif, *.mp4, *.webm, *.mov", "Images and clips")
	__file_dialog.add_filter("*.*", "All files")
	__file_dialog.file_selected.connect(__on_media_file_selected)
	add_child(__file_dialog)


func __label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	return label


func __refresh_task_tools() -> void:
	if not is_instance_valid(__code_label) or not is_instance_valid(board_data) or data_uuid.is_empty():
		return
	var task := board_data.get_task(data_uuid)
	if task == null:
		return
	__updating_meta = true
	__code_label.text = "#%d" % task.code
	__sprint_check.set_pressed_no_signal(task.in_sprint)
	__appetite_spin.set_value_no_signal(task.appetite_hours)
	__scopes_edit.text = ", ".join(PackedStringArray(task.scopes))
	__updating_meta = false
	__refresh_media(task)


func __copy_handle() -> void:
	if not is_instance_valid(board_data) or data_uuid.is_empty():
		return
	DisplayServer.clipboard_set("#%d" % board_data.get_task(data_uuid).code)


func __copy_prompt() -> void:
	if not is_instance_valid(board_data) or data_uuid.is_empty():
		return
	DisplayServer.clipboard_set("Make a plan for task #%d" % board_data.get_task(data_uuid).code)


func __on_sprint_toggled(pressed: bool) -> void:
	if __updating_meta or not is_instance_valid(board_data) or data_uuid.is_empty():
		return
	var task := board_data.get_task(data_uuid)
	task.in_sprint = pressed
	if pressed and task.created_at.is_empty():
		task.created_at = Time.get_datetime_string_from_system(true) + "+00:00"


func __on_appetite_changed(value: float) -> void:
	if __updating_meta or not is_instance_valid(board_data) or data_uuid.is_empty():
		return
	board_data.get_task(data_uuid).appetite_hours = value


func __on_scopes_submitted(_text: String) -> void:
	__commit_scopes()


func __commit_scopes() -> void:
	if __updating_meta or not is_instance_valid(board_data) or data_uuid.is_empty():
		return
	var parsed: Array[String] = []
	for part in __scopes_edit.text.split(",", false):
		var cleaned := part.strip_edges().to_lower()
		if not cleaned.is_empty() and cleaned not in parsed:
			parsed.append(cleaned)
	board_data.get_task(data_uuid).scopes = parsed


func __media_folder() -> String:
	return ProjectSettings.globalize_path("res://kanban_media")


func __safe_media_path(relative: String) -> String:
	# SYNC: mirrors Tools/kanban_board.py `media_path` - a `..` segment is not a media name.
	if relative.is_empty() or relative.contains("\\"):
		return ""
	for part in relative.split("/"):
		if part.is_empty() or part == "..":
			return ""
	var resolved := ("res://" + relative).simplify_path()
	if not resolved.begins_with("res://kanban_media/"):
		return ""
	# The folder itself is not a media file; a later path segment has to remain.
	return resolved if resolved.trim_prefix("res://kanban_media/").length() > 0 else ""


func __media_stamp() -> String:
	# Ticks reset when the editor restarts, so the wall clock is what keeps two sessions apart.
	return "%d_%06d" % [int(Time.get_unix_time_from_system()), Time.get_ticks_msec() % 1000000]


func __ensure_media_folder() -> String:
	var folder := __media_folder()
	var error := DirAccess.make_dir_recursive_absolute(folder)
	if error != OK and error != ERR_ALREADY_EXISTS:
		push_error("Kanban: cannot create %s (%s)" % [folder, error_string(error)])
	var guard := folder.path_join(".gdignore")
	if not FileAccess.file_exists(guard):
		var file := FileAccess.open(guard, FileAccess.WRITE)
		if file != null:
			file.store_string("# Written by the Kanban board - task media, never project resources.\n")
			file.close()
	return folder


func __pick_media_file() -> void:
	if is_instance_valid(__file_dialog):
		__file_dialog.popup_centered_ratio(0.6)


func __on_media_file_selected(path: String) -> void:
	__add_media_from(path, "")


func __kind_for(path: String) -> String:
	match path.get_extension().to_lower():
		"png", "jpg", "jpeg", "webp", "bmp", "gif":
			return "image"
		"mp4", "webm", "mov", "mkv", "avi":
			return "video"
		_:
			return "file"


func __add_media_from(source_abs: String, caption: String) -> void:
	if not FileAccess.file_exists(source_abs):
		push_error("Kanban: no media file at %s" % source_abs)
		return
	var folder := __ensure_media_folder()
	var task := board_data.get_task(data_uuid)
	var suffix := source_abs.get_extension().to_lower()
	var name := "T%d_%s%s" % [
		task.code, __media_stamp(), ("." + suffix) if not suffix.is_empty() else ""
	]
	var target := folder.path_join(name)
	var error := DirAccess.copy_absolute(source_abs, target)
	if error != OK:
		push_error("Kanban: cannot copy media (%s)" % error_string(error))
		return
	__append_attachment("kanban_media/" + name, __kind_for(target), caption)


func __paste_image() -> void:
	var image := DisplayServer.clipboard_get_image()
	if image == null or image.is_empty():
		push_warning("Kanban: the clipboard holds no image.")
		return
	var folder := __ensure_media_folder()
	var task := board_data.get_task(data_uuid)
	var name := "T%d_%s.png" % [task.code, __media_stamp()]
	var error := image.save_png(folder.path_join(name))
	if error != OK:
		push_error("Kanban: cannot save the pasted image (%s)" % error_string(error))
		return
	__append_attachment("kanban_media/" + name, "image", "")


func __append_attachment(relative: String, kind: String, caption: String) -> void:
	var task := board_data.get_task(data_uuid)
	var attachments := task.attachments
	attachments.append({"path": relative, "kind": kind, "caption": caption})
	task.attachments = attachments
	__refresh_task_tools()


func __fit_media_scroll(count: int) -> void:
	if not is_instance_valid(__media_scroll):
		return
	var wanted := MEDIA_EMPTY_HEIGHT
	if count > 0:
		wanted = minf(float(count) * MEDIA_ROW_HEIGHT, MEDIA_MAX_HEIGHT)
	__media_scroll.custom_minimum_size = Vector2(0.0, wanted)


func __thumbnail(absolute: String) -> Texture2D:
	if not FileAccess.file_exists(absolute):
		return null
	# SYNC: the mtime in the key re-decodes a replaced file once, not on every refresh.
	var key := "%s:%d" % [absolute, FileAccess.get_modified_time(absolute)]
	var cached: Variant = __thumb_cache.get(key, null)
	if cached is Texture2D:
		return cached
	var image := Image.load_from_file(absolute)
	if image == null or image.is_empty():
		return null
	var longest := maxi(image.get_width(), image.get_height())
	if longest > MEDIA_THUMB_PIXELS:
		var factor := float(MEDIA_THUMB_PIXELS) / float(longest)
		image.resize(
			maxi(1, roundi(float(image.get_width()) * factor)),
			maxi(1, roundi(float(image.get_height()) * factor)),
			Image.INTERPOLATE_LANCZOS,
		)
	if __thumb_cache.size() >= MEDIA_THUMB_CACHE_LIMIT:
		__thumb_cache.clear()
	var texture := ImageTexture.create_from_image(image)
	__thumb_cache[key] = texture
	return texture


func __refresh_media(task: __TaskData) -> void:
	if not is_instance_valid(__media_list):
		return
	for child in __media_list.get_children():
		__media_list.remove_child(child)
		child.queue_free()
	var attachments := task.attachments
	__fit_media_scroll(attachments.size())
	if attachments.is_empty():
		var empty := __label("No attachments.")
		empty.modulate = Color(1.0, 1.0, 1.0, 0.5)
		__media_list.add_child(empty)
		return
	for index in attachments.size():
		var item: Dictionary = attachments[index]
		var relative := str(item.get("path", ""))
		var kind := str(item.get("kind", "file"))
		var media_path := __safe_media_path(relative)
		var row := HBoxContainer.new()
		if kind == "image" and not media_path.is_empty():
			var preview := TextureRect.new()
			preview.custom_minimum_size = Vector2(48, 48)
			preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			var texture := __thumbnail(ProjectSettings.globalize_path(media_path))
			if texture != null:
				preview.texture = texture
			row.add_child(preview)
		else:
			var kind_label := __label(kind)
			kind_label.custom_minimum_size = Vector2(48, 0)
			row.add_child(kind_label)
		var caption := LineEdit.new()
		caption.text = str(item.get("caption", ""))
		caption.placeholder_text = "caption"
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		caption.text_submitted.connect(func (text: String) -> void: __set_caption(index, text))
		caption.focus_exited.connect(func () -> void: __set_caption(index, caption.text))
		row.add_child(caption)
		var open_button := Button.new()
		open_button.text = "Open"
		open_button.pressed.connect(func () -> void: __open_attachment(index))
		row.add_child(open_button)
		var remove_button := Button.new()
		remove_button.text = "Remove"
		remove_button.pressed.connect(func () -> void: __remove_attachment(index))
		row.add_child(remove_button)
		__media_list.add_child(row)


func __set_caption(index: int, text: String) -> void:
	var task := board_data.get_task(data_uuid)
	var attachments := task.attachments
	if index < 0 or index >= attachments.size():
		return
	var item: Dictionary = attachments[index]
	item["caption"] = text.strip_edges()
	attachments[index] = item
	task.attachments = attachments


func __open_attachment(index: int) -> void:
	var attachments := board_data.get_task(data_uuid).attachments
	if index < 0 or index >= attachments.size():
		return
	var relative := str(attachments[index].get("path", ""))
	# SYNC: mirrors Tools/kanban_board.py `media_path` - nothing outside the folder is opened.
	var resolved := __safe_media_path(relative)
	if resolved.is_empty():
		return
	OS.shell_open(ProjectSettings.globalize_path(resolved))


func __remove_attachment(index: int) -> void:
	var task := board_data.get_task(data_uuid)
	var attachments := task.attachments
	if index < 0 or index >= attachments.size():
		return
	attachments.remove_at(index)
	task.attachments = attachments
	__refresh_task_tools()

