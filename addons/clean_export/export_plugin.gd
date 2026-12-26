extends EditorExportPlugin
## Sanitizes every exported build: strips development-only files and comments.
##
## Excludes tests, tools, editor-only addons and authoring data, strips comments from
## shaders and translation catalogs, replaces authoring prose in feature flags, and
## runs Tools/sanitize_export.py at the end to scrub engine-generated caches.

#region Constants
const PYTHON_CANDIDATES: Array[String] = ["python", "python3", "py"]
const SCRUBBER_SCRIPT: String = "res://Tools/sanitize_export.py"
const FEATURES_PATH: String = "res://Data/json/features.json"
## SYNC: mirrors Tools/sanitize_export.py EXCLUDED_DIRS.
const EXCLUDED_DIRS: Array[String] = [
	"Tools/",
	"GDTest/",
	"Trash/",
	"Docs/",
	"Playground/",
	"Server/",
	"supabase/",
	"reports/",
	"kanban_media/",
	"Translating/",
	".agents/",
	".cline/",
	".github/",
	".githooks/",
	".vscode/",
	".ruff_cache/",
	".venv/",
	".venv-1/",
	"addons/gdUnit4/",
	"addons/godotsize/",
	"addons/GDQuest_GDScript_formatter/",
	"addons/xlsx_importPlugin/",
	"addons/kanban_tasks/",
	"addons/clean_export/",
	"Data/xlsx/",
]
## SYNC: mirrors Tools/sanitize_export.py EXCLUDED_FILES.
const EXCLUDED_FILES: Array[String] = [
	"Data/Localization/ui_strings.json",
	"Data/Localization/messages.pot",
	"Data/SKILL_WORDING_GUIDE.md",
	"AGENTS.md",
	"GLOSSARY.md",
	"ROADMAP.md",
	"README.md",
	"TRANSLATING.md",
	"crowdin.yml",
	".clinerules",
	".clineignore",
	".gitleaks.toml",
	".editorconfig",
	".gitattributes",
	".gitignore",
	"export_presets.cfg",
]
## SYNC: mirrors Tools/sanitize_export.py EXCLUDED_SUFFIXES.
const EXCLUDED_SUFFIXES: Array[String] = [".md", ".mmd", ".kanban", ".kanban.mine"]
#endregion

#region Private Variables
var _export_path: String = ""
#endregion

#region Lifecycle Methods
func _get_name() -> String:
	return "00_clean_export"


func _export_begin(_features: PackedStringArray, _is_debug: bool, path: String, _flags: int) -> void:
	_export_path = path
	var preset: EditorExportPreset = get_export_preset()
	if preset == null:
		return
	if preset.get_script_export_mode() == EditorExportPreset.MODE_SCRIPT_TEXT:
		push_warning(
			"[clean_export] Script export mode is Text; comments would ship in .gd files. "
			+ "Set Script Export Mode to Binary Tokens (Compressed)."
		)


func _export_file(path: String, _type: String, _features: PackedStringArray) -> void:
	var relative: String = path.trim_prefix("res://")
	if _is_excluded(relative):
		skip()
		return
	if relative.ends_with(".gdshader"):
		var shader_source: String = FileAccess.get_file_as_string(path)
		add_file(path, _sanitize_shader(shader_source).to_utf8_buffer(), false)
		skip()
		return
	if relative.ends_with(".po"):
		var catalog_source: String = FileAccess.get_file_as_string(path)
		add_file(path, _sanitize_po(catalog_source).to_utf8_buffer(), false)
		skip()
		return
	if path == FEATURES_PATH:
		var flag_source: String = FileAccess.get_file_as_string(path)
		add_file(path, _sanitize_features(flag_source).to_utf8_buffer(), false)
		skip()


func _export_end() -> void:
	if _export_path.is_empty():
		return
	var script_path: String = ProjectSettings.globalize_path(SCRUBBER_SCRIPT)
	if not FileAccess.file_exists(script_path):
		push_error("[clean_export] %s is missing; scrub the pack manually." % SCRUBBER_SCRIPT)
		return
	var target: String = _export_path
	if not target.is_absolute_path():
		target = ProjectSettings.globalize_path("res://").path_join(target)
	if target.to_lower().ends_with(".dmg"):
		push_warning(
			"[clean_export] .dmg exports cannot be scrubbed after packaging; "
			+ "export the .app or .zip, scrub it, then build the disk image."
		)
		return
	for candidate: String in PYTHON_CANDIDATES:
		var args: PackedStringArray = PackedStringArray(["-u", script_path, "--scrub", target])
		if candidate == "py":
			args = PackedStringArray(["-3", "-u", script_path, "--scrub", target])
		var output: Array = []
		var exit_code: int = OS.execute(candidate, args, output, true)
		if exit_code == 0:
			_report(output)
			return
		if not output.is_empty():
			_report(output)
			push_error("[clean_export] Post-export scrub failed (exit %d)." % exit_code)
			return
	push_error(
		"[clean_export] No Python interpreter found; run `python Tools/sanitize_export.py --scrub` manually."
	)


func _exit_tree() -> void:
	_export_path = ""
#endregion

#region Private Methods
static func _is_excluded(relative: String) -> bool:
	for suffix: String in EXCLUDED_SUFFIXES:
		if relative.ends_with(suffix):
			return true
	for directory: String in EXCLUDED_DIRS:
		if relative.begins_with(directory):
			return true
	for file_name: String in EXCLUDED_FILES:
		if relative == file_name:
			return true
	return false


static func _sanitize_shader(source: String) -> String:
	var out: Array[String] = []
	var in_block: bool = false
	for raw_line: String in source.split("\n", true):
		var line: String = raw_line.trim_suffix("\r")
		var cleaned: String = ""
		var index: int = 0
		var length: int = line.length()
		var in_string: bool = false
		while index < length:
			var ch: String = line[index]
			var next_ch: String = line[index + 1] if index + 1 < length else ""
			if in_block:
				if ch == "*" and next_ch == "/":
					in_block = false
					index += 2
				else:
					index += 1
				continue
			if in_string:
				cleaned += ch
				if ch == "\\" and index + 1 < length:
					cleaned += next_ch
					index += 2
					continue
				if ch == "\"":
					in_string = false
				index += 1
				continue
			if ch == "\"":
				in_string = true
				cleaned += ch
				index += 1
				continue
			if ch == "/" and next_ch == "/":
				break
			if ch == "/" and next_ch == "*":
				in_block = true
				index += 2
				continue
			cleaned += ch
			index += 1
		if cleaned.strip_edges().is_empty():
			if line.strip_edges().is_empty() and not out.is_empty() and out[out.size() - 1] != "":
				out.append("")
			continue
		out.append(cleaned.rstrip(" \t"))
	while not out.is_empty() and out[out.size() - 1] == "":
		out.remove_at(out.size() - 1)
	return "\n".join(out) + "\n"


static func _sanitize_po(source: String) -> String:
	var out: Array[String] = []
	for raw_line: String in source.trim_prefix("\uFEFF").split("\n", true):
		var line: String = raw_line.strip_edges()
		if line.is_empty():
			if not out.is_empty() and out[out.size() - 1] != "":
				out.append("")
			continue
		if line.begins_with("#"):
			if line.begins_with("#,") and line.contains("fuzzy"):
				out.append("#, fuzzy")
			continue
		out.append(line)
	while not out.is_empty() and out[out.size() - 1] == "":
		out.remove_at(out.size() - 1)
	return "\n".join(out) + "\n"


static func _sanitize_features(source: String) -> String:
	# ENGINE: JSON.parse_string yields float, so stringify writes 25.0; validate then rewrite values.
	if not (JSON.parse_string(source) is Dictionary):
		return source
	var cleaned: String = source
	var description_pattern: RegEx = RegEx.new()
	description_pattern.compile("\"description\"\\s*:\\s*\"(?:[^\"\\\\]|\\\\.)*\"")
	cleaned = description_pattern.sub(cleaned, "\"description\": \"-\"", true)
	var canary_pattern: RegEx = RegEx.new()
	canary_pattern.compile("\"canary\"\\s*:\\s*\"(?:[^\"\\\\]|\\\\.)*\"")
	cleaned = canary_pattern.sub(cleaned, "\"canary\": \"-\"", true)
	return cleaned


static func _report(output: Array) -> void:
	for raw_line: Variant in output:
		var line: String = str(raw_line).strip_edges()
		if not line.is_empty():
			print("[clean_export] " + line)
#endregion
