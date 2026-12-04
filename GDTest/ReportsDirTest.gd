class_name ReportsDirTest
extends GdUnitTestSuite
## Locks the output-directory helper every capturing tool goes through
## (Tools/ReportsDir.gd): the directory it creates and the import guard it leaves behind.
##
## Nothing else can catch the guard going missing. The failure is an *editor* warning -
## every PNG a tool writes under `reports/` is imported, and one screen name captured under
## `before/` and `after/` mints a duplicate UID - so no gate goes red and no test fails; the
## list just fills up again and buries the warnings that matter. These cases pin the two
## decisions the guard makes: which directory it lands in, and that it never disturbs one
## already there.

const SCRATCH_ROOT: String = "user://_reports_dir_test"
## A capture folder under the real reports root, removed again in `after_test`. Guarding a
## tree at its root is only proven by a *nested* capture, because that is the shape a
## baseline comparison writes (`before`, `after`, `diff` beside each other).
const NESTED_CAPTURE: String = "res://reports/_reports_dir_test_capture/before"


## The guard an empty output path must not fall back to. The user root is not a reports
## tree, so "nowhere" has to mean nowhere rather than "wherever was convenient".
const USER_ROOT_GUARD: String = "user://" + ReportsDir.GUARD_NAME


func before_test() -> void:
	_remove_tree(SCRATCH_ROOT)


func after_test() -> void:
	_remove_tree(SCRATCH_ROOT)
	_remove_tree("res://reports/_reports_dir_test_capture")


func test_a_capture_inside_the_reports_tree_is_guarded_at_the_shared_root() -> void:
	var output_abs: String = ReportsDir.prepare(NESTED_CAPTURE)

	assert_str(output_abs).is_equal(ProjectSettings.globalize_path(NESTED_CAPTURE))
	assert_bool(
		DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(NESTED_CAPTURE))
	).is_true()
	var root_guard: String = ReportsDir.REPORTS_ROOT.path_join(ReportsDir.GUARD_NAME)
	assert_bool(FileAccess.file_exists(root_guard)).override_failure_message(
		"no guard at %s, so the importer scans every capture beneath it" % root_guard
	).is_true()
	assert_bool(
		FileAccess.file_exists(NESTED_CAPTURE.path_join(ReportsDir.GUARD_NAME))
	).override_failure_message(
		"a guard was written per capture folder, which the shared root already covers"
	).is_false()


func test_a_capture_outside_the_reports_tree_is_guarded_at_itself() -> void:
	var target: String = SCRATCH_ROOT.path_join("shots")

	var output_abs: String = ReportsDir.prepare(target)

	assert_str(output_abs).is_equal(ProjectSettings.globalize_path(target))
	var guard: String = target.path_join(ReportsDir.GUARD_NAME)
	assert_bool(FileAccess.file_exists(guard)).is_true()
	assert_str(FileAccess.get_file_as_string(guard)).is_equal(ReportsDir.GUARD_BODY)


func test_a_guard_already_in_place_is_left_exactly_as_it_is() -> void:
	var target: String = SCRATCH_ROOT.path_join("shots")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(target))
	var guard: String = target.path_join(ReportsDir.GUARD_NAME)
	var writer: FileAccess = FileAccess.open(guard, FileAccess.WRITE)
	assert_object(writer).is_not_null()
	if writer == null:
		return
	writer.store_string("# written by hand")
	writer.close()

	ReportsDir.prepare(target)

	assert_str(FileAccess.get_file_as_string(guard)).is_equal("# written by hand")


## An empty output path is the caller's only way to say "nowhere", and it has to stay that
## way: no directory created, and no guard dropped at the user root as a fallback. Asserting
## that a *shared* scratch folder is absent would instead be asserting what the sibling
## cases did, which is how this case first went red on CI while passing locally.
func test_an_empty_path_prepares_nothing() -> void:
	assert_str(ReportsDir.prepare("")).is_equal("")

	assert_bool(FileAccess.file_exists(USER_ROOT_GUARD)).is_false()


func _remove_tree(path: String) -> void:
	var global: String = ProjectSettings.globalize_path(path)
	if not DirAccess.dir_exists_absolute(global):
		return
	for entry_name: String in DirAccess.get_files_at(global):
		DirAccess.remove_absolute(global.path_join(entry_name))
	for entry_name: String in DirAccess.get_directories_at(global):
		_remove_tree(path.path_join(entry_name))
	DirAccess.remove_absolute(global)