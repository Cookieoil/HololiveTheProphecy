class_name SettingsStorage
extends RefCounted
## File IO shared by schema-versioned settings records.

#region Public Methods
## Reads and parses a JSON file; returns null when missing, unreadable or corrupt.
static func read_json(target: String) -> Variant:
	if not FileAccess.file_exists(target):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(target))


## Writes `data` with `schema_version` to a JSON file; returns false when it cannot open.
static func write_schema_json(target: String, data: Dictionary, schema_version: int) -> bool:
	var payload: Dictionary = data.duplicate()
	payload["schema_version"] = schema_version
	var file: FileAccess = FileAccess.open(target, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return true
#endregion
