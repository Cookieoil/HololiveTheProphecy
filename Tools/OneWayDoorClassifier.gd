class_name OneWayDoorClassifier
extends RefCounted
## Reversibility classification behind Tools/review_diff.gd: is a change a *one-way door*
## (it acts outside the repo, so a revert does not undo it) or a *two-way door* (a revert
## or a flag flip restores the old state)?
##
## This is a different question from blast radius. How much code a change touches and
## whether a revert actually undoes it are independent, so a one-file deploy workflow is a
## one-way door and a large trunk refactor behind a flag is not. Pure - a diff in, a
## Dictionary out - so the rules are unit-testable against the same fixtures the reviewer
## uses, and Tools/DiffReviewParser.gd stays inside the anti-slop file-size ceiling.

#region Constants
const ONE_WAY_DOOR: String = "one_way"
const TWO_WAY_DOOR: String = "two_way"
const FEATURES_PATH: String = "Data/json/features.json"
const ENABLED_KEY: String = "\"enabled\""
## The live database migrations: an additive one rolls back with the commit, but a
## destructive statement does not, because the data it removed is already gone.
const MIGRATIONS_PREFIX: String = "Server/supabase/migrations/"
## Destructive SQL: the statements a revert cannot undo. Matched on added lines only, and
## case-insensitively - real migrations write `drop table` in lower case as often as upper.
const DESTRUCTIVE_SQL_PATTERN: String = "(?i)\\bDROP\\s+(?:TABLE|COLUMN|VIEW|FUNCTION|SCHEMA|INDEX|POLICY|TRIGGER)\\b|\\bTRUNCATE\\b|\\bDELETE\\s+FROM\\b"
## Workflows that deploy to a live service on merge: the deploy runs before any revert.
const DEPLOY_WORKFLOW_PREFIX: String = ".github/workflows/deploy_"
## The external surface real clients talk to: the edge Worker and the Edge Functions.
const EXTERNAL_SURFACE_PREFIXES: Array[String] = ["Server/gateway/", "Server/supabase/functions/"]
## Files under an external surface that a client never runs: a test or a doc edit does not
## change what is deployed, so it is not a door.
const EXTERNAL_SURFACE_NON_SHIPPED: Array[String] = [".test.ts", "_test.ts", "README.md"]
#endregion

#region Public Methods
## Classifies a change. Returns `{tier, reasons}` where `tier` is ONE_WAY_DOOR or
## TWO_WAY_DOOR and each reason is `{path, detail}` naming the door and where it came from.
static func classify(files: Array[Dictionary]) -> Dictionary:
	var reasons: Array[Dictionary] = []
	for file: Dictionary in files:
		reasons.append_array(_reasons(file))
	return {
		"tier": ONE_WAY_DOOR if not reasons.is_empty() else TWO_WAY_DOOR,
		"reasons": reasons,
	}
#endregion

#region Private Methods
# The one-way doors a single changed file opens, each with the path it came from.
static func _reasons(file: Dictionary) -> Array[Dictionary]:
	var path_value: String = CodeIndexParser.dict_string(file, "path")
	var entries: Array = CodeIndexParser.dict_array(file, "entries")
	var reasons: Array[Dictionary] = []
	if _is_destructive_migration(path_value, entries):
		reasons.append({"path": path_value, "detail": "migration drops or deletes data; a revert cannot bring it back, so a human signs off"})
	if path_value.begins_with(DEPLOY_WORKFLOW_PREFIX):
		reasons.append({"path": path_value, "detail": "deploy workflow ships to a live service on merge; the deploy runs before any revert"})
	if _is_external_surface(path_value):
		reasons.append({"path": path_value, "detail": "live external surface; a client can already be talking to the deployed version"})
	if _removes_feature_flag(path_value, entries):
		reasons.append({"path": path_value, "detail": "removes a feature flag, so the kill switch that rolled it back is gone"})
	return reasons


# A migration is only irreversible when an added statement destroys data; an additive one
# rolls back with the commit. `--` starts a SQL comment, so a note that names `DROP` is prose.
static func _is_destructive_migration(path_value: String, entries: Array) -> bool:
	if not path_value.begins_with(MIGRATIONS_PREFIX):
		return false
	for raw: Variant in entries:
		var entry: Dictionary = _dict(raw)
		if CodeIndexParser.dict_string(entry, "kind") != "added":
			continue
		if _matches(DESTRUCTIVE_SQL_PATTERN, _sql_code_part(CodeIndexParser.dict_string(entry, "text"))):
			return true
	return false


static func _is_external_surface(path_value: String) -> bool:
	for suffix: String in EXTERNAL_SURFACE_NON_SHIPPED:
		if path_value.ends_with(suffix):
			return false
	for prefix: String in EXTERNAL_SURFACE_PREFIXES:
		if path_value.begins_with(prefix):
			return true
	return false


# Removing a flag's `"enabled"` line takes its kill switch with it: there is then nothing to
# flip to restore the old behaviour, only a code revert. Tracked by flag name, so an edit that
# moves the line (the same flag re-added) keeps the switch, while removing one flag even
# alongside adding a different one is still a door.
static func _removes_feature_flag(path_value: String, entries: Array) -> bool:
	if path_value != FEATURES_PATH:
		return false
	var removed: Array[String] = []
	var added: Array[String] = []
	for raw: Variant in entries:
		var entry: Dictionary = _dict(raw)
		var text: String = CodeIndexParser.dict_string(entry, "text")
		if not text.contains(ENABLED_KEY):
			continue
		var name: String = _flag_name(text)
		var kind: String = CodeIndexParser.dict_string(entry, "kind")
		if kind == "removed":
			removed.append(name)
		elif kind == "added":
			added.append(name)
	for name: String in removed:
		if not added.has(name):
			return true
	return false


# The flag name on a features.json line: the first quoted token, e.g. `"old_flag"` in
# `"old_flag": {"enabled": true, ...}`.
static func _flag_name(text: String) -> String:
	var first: int = text.find("\"")
	if first < 0:
		return ""
	var second: int = text.find("\"", first + 1)
	if second < 0:
		return ""
	return text.substr(first + 1, second - first - 1)


static func _matches(pattern: String, text: String) -> bool:
	var regex: RegEx = RegEx.new()
	if regex.compile(pattern) != OK:
		return false
	return regex.search(text) != null


# The code part of a SQL line: everything before a `--` comment. A note that mentions a
# destructive keyword is prose, not the statement that runs.
static func _sql_code_part(text: String) -> String:
	var comment: int = text.find("--")
	if comment >= 0:
		return text.substr(0, comment)
	return text


static func _dict(raw: Variant) -> Dictionary:
	if raw is Dictionary:
		var value: Dictionary = raw
		return value
	return {}
#endregion
