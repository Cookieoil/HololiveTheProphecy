class_name ReportsDir
extends RefCounted
## Prepares the throwaway `reports/` directory a capturing tool writes into, and keeps that
## tree out of the editor's import scan.
##
## Every visual tool writes under `res://reports/` - the snapshot screens, the playtest
## shots, the font-probe crops, a gdUnit4 report run - and the tree is gitignored precisely
## because it is throwaway. The editor does not know that: it imports every PNG it finds,
## and the same screen name captured under `before/`, `after/` and `diff/` mints a duplicate
## UID for the whole project. That is how 400 `UID duplicate detected` warnings pushed the
## handful that mattered off the editor's list.
##
## A `.gdignore` at the top of the tree stops the scan. Godot's own file APIs
## (`FileAccess`, `DirAccess`, `Image.load`) ignore `.gdignore` entirely, so the tools that
## write there keep working - the guard only tells the *importer* to look elsewhere. Writing
## it from the tool rather than committing it is deliberate: `reports/` is gitignored, so a
## committed guard would never reach a fresh clone and the warnings would come back the
## first time someone captured a baseline.

#region Constants
const REPORTS_ROOT: String = "res://reports"
const GUARD_NAME: String = ".gdignore"
const GUARD_BODY: String = "# Written by Tools/ReportsDir.gd - generated captures, not project resources.\n"
#endregion

#region Public Methods
## Creates the capture directory `res_path` names and guards the reports tree it belongs to,
## returning the absolute path for the caller to build its files under - or an empty string
## when the directory cannot be created, the one failure a capture cannot continue past.
## A `res_path` inside `res://reports/` is guarded at that root, so one file covers every
## capture folder a comparison needs (`before`, `after`, `diff`) instead of one per shot;
## any other path is guarded at itself.
static func prepare(res_path: String) -> String:
	if res_path.is_empty():
		return ""
	var output_abs: String = ProjectSettings.globalize_path(res_path)
	var dir_error: Error = DirAccess.make_dir_recursive_absolute(output_abs)
	if dir_error != OK and dir_error != ERR_ALREADY_EXISTS:
		push_error("[reports] cannot create %s (%s)" % [output_abs, error_string(dir_error)])
		return ""
	_guard(res_path)
	return output_abs
#endregion

#region Private Methods
static func _guard(res_path: String) -> void:
	var guard_dir: String = _guard_dir(res_path)
	if guard_dir.is_empty():
		return
	var guard_path: String = guard_dir.path_join(GUARD_NAME)
	if FileAccess.file_exists(guard_path):
		return
	var dir_error: Error = DirAccess.make_dir_recursive_absolute(
		ProjectSettings.globalize_path(guard_dir)
	)
	if dir_error != OK and dir_error != ERR_ALREADY_EXISTS:
		push_error("[reports] cannot guard %s (%s)" % [guard_dir, error_string(dir_error)])
		return
	var guard: FileAccess = FileAccess.open(guard_path, FileAccess.WRITE)
	if guard == null:
		push_error("[reports] cannot write %s" % guard_path)
		return
	guard.store_string(GUARD_BODY)
	guard.close()


# Matched on the project-relative root rather than by walking up for a folder called
# `reports`, so a checkout that happens to sit under a directory of that name is not
# silently guarded in place of this one.
static func _guard_dir(res_path: String) -> String:
	if res_path.is_empty():
		return ""
	if res_path == REPORTS_ROOT or res_path.begins_with(REPORTS_ROOT + "/"):
		return REPORTS_ROOT
	return res_path
#endregion