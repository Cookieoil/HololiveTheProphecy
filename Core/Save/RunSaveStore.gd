class_name RunSaveStore
extends RefCounted
## Crash-safe storage for the run checkpoint: one JSON file under `user://`, written through a
## temporary copy and read back with its previous copy as a fallback.
##
## The sequence is `write temp → move the old file to .bak → rename temp into place`. Renaming
## over an absent path is the one filesystem operation that cannot leave a half-written file, so
## the file a player resumes from is always one a whole snapshot was written to. The `.bak` copy
## covers the one window the sequence cannot: a write that lands between the two renames leaves
## the primary missing, and the fallback is then a complete snapshot from the previous
## checkpoint rather than nothing at all.
##
## `FileAccess` and `DirAccess` are the only API here; a `Core/` class may touch the filesystem
## (Core/Telemetry/ already does) as long as it touches no node and draws nothing.

#region Constants
const DEFAULT_PATH: String = "user://run_save.json"
const TEMP_SUFFIX: String = ".tmp"
const BACKUP_SUFFIX: String = ".bak"
#endregion

#region Public Variables
## Where this store reads and writes. A caller can point one instance at a throwaway path, so a
## test never touches the player's save.
var storage_path: String = DEFAULT_PATH
## The last thing that went wrong, for the caller to log. Empty after a clean read or write.
var last_error: String = ""
#endregion

#region Private Variables
# Tooling seam, on the same footing as `BattleScene.consent_path_override`: a capture or a playtest
# sets a throwaway path for the process, so verifying the game cannot overwrite the real run.
static var _storage_override: String = ""
#endregion

#region Lifecycle Methods
# A caller can hand one store a throwaway path, so a test never touches the player's save.
func _init(path: String = "") -> void:
	storage_path = path if not path.is_empty() else default_path()
#endregion

#region Public Methods
## The path a save is kept at when the caller does not name one.
##
## Empty for a headless process: a run checkpoint is a player-facing offer, and a headless run
## (CI, the validator, gdUnit4) has no player to offer it to. That is also what keeps the unit
## suites off the filesystem - a test that wants a real store passes a path.
static func default_path() -> String:
	if not _storage_override.is_empty():
		return _storage_override
	if DisplayServer.get_name() == "headless":
		return ""
	return DEFAULT_PATH


## Points every store built afterwards at `path`. Pass an empty string to restore the shipped
## `user://` path.
static func set_storage_override(path: String) -> void:
	_storage_override = path


## True when a snapshot is on disk, primary or fallback.
func has_save() -> bool:
	if storage_path.is_empty():
		return false
	return FileAccess.file_exists(storage_path) \
		or FileAccess.file_exists(storage_path + BACKUP_SUFFIX)


## Writes `payload` as the run's checkpoint. False (with `last_error` set) when the write could
## not be completed, and the previous save is left where it was.
func save_snapshot(payload: Dictionary) -> bool:
	last_error = ""
	if storage_path.is_empty():
		last_error = "no checkpoint path (a headless process keeps no run)"
		return false
	if payload.is_empty():
		last_error = "refusing to write an empty snapshot"
		return false
	var text: String = JSON.stringify(payload, "\t")
	if not _write_temp(storage_path + TEMP_SUFFIX, text):
		return false
	if not _promote(storage_path + TEMP_SUFFIX, storage_path):
		return false
	return true


## The snapshot on disk, or an empty dictionary when there is none or neither copy parses.
func load_snapshot() -> Dictionary:
	last_error = ""
	var primary: Dictionary = _read(storage_path)
	if not primary.is_empty():
		return primary
	var fallback: Dictionary = _read(storage_path + BACKUP_SUFFIX)
	if fallback.is_empty():
		last_error = "no readable run checkpoint at %s" % storage_path
	return fallback


## Removes the primary, the fallback and any half-written temp file.
func clear_save() -> void:
	last_error = ""
	_remove(storage_path)
	_remove(storage_path + BACKUP_SUFFIX)
	_remove(storage_path + TEMP_SUFFIX)


## Removes every copy of the snapshot kept at `path` - primary, fallback and any half-written
## temp file - and hands the path back, so a caller about to point a store at a throwaway file
## cannot inherit the fallback an earlier run left beside it. An empty path is refused: that is
## the player's real run.
static func clear_path(path: String) -> String:
	if path.is_empty():
		return path
	var store: RunSaveStore = RunSaveStore.new()
	store.storage_path = path
	store.clear_save()
	return path
#endregion

#region Private Methods
func _write_temp(path: String, text: String) -> bool:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		last_error = "cannot open %s (%s)" % [path, error_string(FileAccess.get_open_error())]
		return false
	file.store_string(text)
	file.flush()
	file.close()
	return true


# Keeps the last good file as the fallback and moves the new one into its place. The old fallback
# is removed first, because a rename onto a path that already exists is not portable.
func _promote(temp_path: String, target_path: String) -> bool:
	var backup_path: String = target_path + BACKUP_SUFFIX
	if not _remove(backup_path):
		return false
	if FileAccess.file_exists(target_path) \
		and DirAccess.rename_absolute(_absolute(target_path), _absolute(backup_path)) != OK:
		last_error = "cannot move the previous checkpoint aside"
		return false
	if DirAccess.rename_absolute(_absolute(temp_path), _absolute(target_path)) != OK:
		last_error = "cannot replace %s" % target_path
		return false
	return true


func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		var payload: Dictionary = parsed
		return payload
	return {}


func _remove(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return true
	if DirAccess.remove_absolute(_absolute(path)) != OK:
		last_error = "cannot remove %s" % path
		return false
	return true


static func _absolute(path: String) -> String:
	return ProjectSettings.globalize_path(path)
#endregion
