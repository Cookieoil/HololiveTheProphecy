class_name RunSaveStoreTest
extends GdUnitTestSuite
## Locks the crash-safe half of the run checkpoint (Core/Save/RunSaveStore.gd).
##
## The store is the only part of the feature that can destroy a player's run, so what is checked
## here is what an interrupted or corrupted write does: the file a resume reads from is always one
## a whole snapshot was written to, the copy kept beside it covers the window the rename cannot,
## and a headless process keeps no run at all.

#region Constants
const TEMP_ROOT: String = "user://run_save_store_test"
const PRIMARY_NAME: String = "run_save.json"
#endregion

#region Private Variables
var _dir: String = ""
var _path: String = ""
#endregion

#region Harness
func before_test() -> void:
	_dir = "%s/%s" % [TEMP_ROOT, TelemetrySchema.new_id()]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir))
	_path = _dir.path_join(PRIMARY_NAME)


func after_test() -> void:
	RunSaveStore.set_storage_override("")
	_remove_tree(TEMP_ROOT)


func _remove_tree(path: String) -> void:
	var global: String = ProjectSettings.globalize_path(path)
	if not DirAccess.dir_exists_absolute(global):
		return
	var dir: DirAccess = DirAccess.open(path)
	if dir != null:
		for file_name: String in dir.get_files():
			dir.remove(file_name)
		for sub_name: String in dir.get_directories():
			_remove_tree(path + "/" + sub_name)
	DirAccess.remove_absolute(global)


func _store() -> RunSaveStore:
	return RunSaveStore.new(_path)


func _write_raw(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(text)
	file.close()
#endregion


#region Saving and reading
func test_a_written_snapshot_reads_back() -> void:
	var store: RunSaveStore = _store()

	var written: bool = store.save_snapshot({"phase": "one"})

	assert_bool(written).is_true()
	assert_bool(store.has_save()).is_true()
	assert_str(str(store.load_snapshot().get("phase", ""))).is_equal("one")


func test_nothing_stored_reads_back_empty() -> void:
	var store: RunSaveStore = _store()

	assert_bool(store.has_save()).is_false()
	assert_bool(store.load_snapshot().is_empty()).is_true()
	assert_bool(store.last_error.is_empty()).is_false()


func test_an_empty_snapshot_is_refused() -> void:
	var store: RunSaveStore = _store()

	assert_bool(store.save_snapshot({})).is_false()
	assert_bool(store.has_save()).is_false()


func test_a_second_write_keeps_the_first_as_the_fallback() -> void:
	var store: RunSaveStore = _store()
	store.save_snapshot({"phase": "one"})
	store.save_snapshot({"phase": "two"})
	_write_raw(_path, "{ this is not json")

	var recovered: Dictionary = store.load_snapshot()

	assert_str(str(recovered.get("phase", ""))).is_equal("one")


func test_a_missing_primary_falls_back_and_still_reports_a_save() -> void:
	var store: RunSaveStore = _store()
	store.save_snapshot({"phase": "one"})
	store.save_snapshot({"phase": "two"})
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_path))

	assert_bool(store.has_save()).is_true()
	assert_str(str(store.load_snapshot().get("phase", ""))).is_equal("one")


func test_clear_removes_every_copy() -> void:
	var store: RunSaveStore = _store()
	store.save_snapshot({"phase": "one"})
	store.save_snapshot({"phase": "two"})

	store.clear_save()

	assert_bool(store.has_save()).is_false()
	assert_bool(FileAccess.file_exists(_path)).is_false()
	assert_bool(FileAccess.file_exists(_path + RunSaveStore.BACKUP_SUFFIX)).is_false()
	assert_bool(FileAccess.file_exists(_path + RunSaveStore.TEMP_SUFFIX)).is_false()


func test_clearing_a_path_hands_it_back_and_drops_a_fallback_beside_it() -> void:
	var store: RunSaveStore = _store()
	store.save_snapshot({"phase": "one"})
	store.save_snapshot({"phase": "two"})
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_path))
	assert_bool(store.has_save()).is_true()

	assert_str(RunSaveStore.clear_path(_path)).is_equal(_path)

	assert_bool(store.has_save()).is_false()


func test_clearing_an_empty_path_is_refused() -> void:
	RunSaveStore.set_storage_override(_path)
	_store().save_snapshot({"phase": "one"})

	assert_str(RunSaveStore.clear_path("")).is_equal("")

	assert_bool(FileAccess.file_exists(_path)).is_true()


func test_the_storage_override_is_what_a_bare_store_uses() -> void:
	RunSaveStore.set_storage_override(_path)

	assert_str(RunSaveStore.new().storage_path).is_equal(_path)
	assert_str(RunSaveStore.default_path()).is_equal(_path)


func test_a_headless_process_keeps_no_run() -> void:
	RunSaveStore.set_storage_override("")
	var store: RunSaveStore = RunSaveStore.new()

	assert_str(RunSaveStore.default_path()).is_equal("")
	assert_bool(store.has_save()).is_false()
	assert_bool(store.save_snapshot({"phase": "one"})).is_false()
#endregion
