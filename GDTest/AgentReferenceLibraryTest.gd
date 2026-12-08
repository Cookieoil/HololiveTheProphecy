class_name AgentReferenceLibraryTest
extends GdUnitTestSuite
## Locks the agent reference library: `GLOSSARY.md` and the `.agents/` folders the steering
## files route into, plus the `.cline/` slash commands and path-scoped rules.
##
## The library is deliberately invisible to every gate - `Tools/gen_code_index.gd` parses
## only `.gd`/`.tscn` and `Tools/line_godot_slop.py` scans only first-party `.gd` - so a
## document that is renamed, moved or deleted breaks agent routing with no compiler error and
## no red gate. These cases are the only thing that fails when a pointer goes stale.

const LIBRARY_DIR: String = "res://.agents"
const LIBRARY_PREFIX: String = ".agents/"
## Cline's project layer: the workflows a slash command runs, and the rules that must stay
## path-scoped so they cost nothing on a turn that does not touch their paths.
const CLINE_PREFIX: String = ".cline/"
const WORKFLOW_DIR: String = "res://.cline/workflows"
const RULE_DIR: String = "res://.cline/rules"
const TOOL_PREFIX: String = "Tools/"
## A backticked recipe may name a path (`Tools/preflight.ps1`) or a command that contains one
## (`pwsh -File Tools/run_test.ps1 -Suite X`). Only the bare path is resolvable here, so a
## token carrying a space or a `<placeholder>` is prose and is skipped.
const UNRESOLVABLE_MARKERS: Array[String] = [" ", "<", ">", "$"]
## The pages a fresh agent is told to read first. Each one has to exist and carry text.
const ENTRY_PATHS: Array[String] = [
	"res://GLOSSARY.md",
	"res://AGENTS.md",
	"res://.clinerules",
	"res://.agents/README.md",
	"res://.agents/adr/README.md",
	"res://.agents/skills/README.md",
]
## The documents that hand a reader a pointer into the library: the two steering files and
## the adversarial review brief. A backticked path in one of them has to resolve.
const POINTER_SOURCES: Array[String] = [
	"res://AGENTS.md",
	"res://.clinerules",
	"res://Tools/DiffReviewFormatter.gd",
]
## Repo-root documents the briefs name without a path prefix.
const ROOT_DOCS: Array[String] = ["GLOSSARY.md", "AGENTS.md"]
## The one entry point of the library; every other page has to be linked from somewhere.
const ROOT_INDEXES: Array[String] = ["res://.agents/README.md"]
const MARKDOWN_LINK: String = "\\]\\(([^)]+)\\)"
const BACKTICK_SPAN: String = "`([^`]+)`"


func _read(path_value: String) -> String:
	return FileAccess.get_file_as_string(path_value)


func _exists(path_value: String) -> bool:
	if FileAccess.file_exists(path_value):
		return true
	return DirAccess.open(path_value) != null


# The opening `---` line, checked on the line rather than on the raw prefix: the checks out
# and the files they read do not agree on CRLF versus LF.
func _has_frontmatter(text_value: String) -> bool:
	var lines: PackedStringArray = text_value.split("\n")
	return lines.size() > 1 and lines[0].strip_edges() == "---"


func _match(text: String, pattern: String) -> PackedStringArray:
	var spans: PackedStringArray = PackedStringArray()
	var regex: RegEx = RegEx.new()
	regex.compile(pattern)
	for found: RegExMatch in regex.search_all(text):
		spans.append(found.get_string(1))
	return spans


func _markdown_files() -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	_collect_markdown(LIBRARY_DIR, found)
	found.sort()
	return found


# The markdown files of the Cline layer, walked in one place so a new workflow or rule is
# covered by the pointer case the moment it lands rather than when someone remembers.
func _cline_documents() -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	_collect_markdown(WORKFLOW_DIR, found)
	_collect_markdown(RULE_DIR, found)
	found.sort()
	return found


func _collect_markdown(dir_path: String, found: PackedStringArray) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	for entry_name: String in dir.get_files():
		if entry_name.ends_with(".md"):
			found.append(dir_path.path_join(entry_name))
	for entry_name: String in dir.get_directories():
		_collect_markdown(dir_path.path_join(entry_name), found)


# A link target as an absolute `res://` path, or "" for an external URL, a bare anchor or a
# blank target: only a relative file path is this test's business.
func _resolve(base_dir: String, target: String) -> String:
	var clean: String = target.split("#")[0].strip_edges()
	if clean.is_empty() or clean.contains("://") or clean.begins_with("mailto:"):
		return ""
	return base_dir.path_join(clean).simplify_path()


# A backticked token as an absolute `res://` path when it names the library, the Cline
# layer, a tool or a root document, or "" when it is prose (`Docs/map/`, `Scenes/`) this
# test does not own.
func _pointer_target(token: String) -> String:
	var trimmed: String = token.strip_edges()
	for marker: String in UNRESOLVABLE_MARKERS:
		if trimmed.contains(marker):
			return ""
	if trimmed.begins_with(LIBRARY_PREFIX) or trimmed.begins_with(CLINE_PREFIX) or trimmed.begins_with(TOOL_PREFIX):
		return ("res://" + trimmed).simplify_path().trim_suffix("/")
	if ROOT_DOCS.has(trimmed):
		return "res://" + trimmed
	return ""


func test_the_entry_documents_exist_and_carry_text() -> void:
	for path_value: String in ENTRY_PATHS:
		assert_bool(_exists(path_value)).override_failure_message(
			"%s is missing; an agent told to read it starts from nothing." % path_value
		).is_true()
		assert_int(_read(path_value).length()).override_failure_message(
			"%s exists but is empty." % path_value
		).is_greater(0)


func test_every_link_in_the_library_resolves() -> void:
	var checked: int = 0
	for source: String in _markdown_files():
		var base_dir: String = source.get_base_dir()
		for target: String in _match(_read(source), MARKDOWN_LINK):
			var resolved: String = _resolve(base_dir, target)
			if resolved.is_empty():
				continue
			checked += 1
			assert_bool(_exists(resolved)).override_failure_message(
				"%s links to %s, which does not exist." % [source, resolved]
			).is_true()
	assert_int(checked).override_failure_message(
		"no markdown links were walked; the file walk or the link regex is broken."
	).is_greater(0)


func test_every_agents_pointer_in_the_steering_files_resolves() -> void:
	var checked: int = 0
	for source: String in POINTER_SOURCES:
		for token: String in _match(_read(source), BACKTICK_SPAN):
			var resolved: String = _pointer_target(token)
			if resolved.is_empty():
				continue
			checked += 1
			assert_bool(_exists(resolved)).override_failure_message(
				"%s points at %s, which does not exist." % [source, token]
			).is_true()
	assert_int(checked).override_failure_message(
		"no .agents/ pointer was found in the steering files; the pointer regex is broken."
	).is_greater(0)


## Progressive disclosure routes by pointer, so a page nothing links to is a page no reader is
## sent to: it may as well not be in the library.
func test_every_library_document_is_reached_from_the_index() -> void:
	var documents: PackedStringArray = _markdown_files()
	var linked: Dictionary = {}
	for source: String in documents:
		var base_dir: String = source.get_base_dir()
		for target: String in _match(_read(source), MARKDOWN_LINK):
			var resolved: String = _resolve(base_dir, target)
			if not resolved.is_empty():
				linked[resolved] = true
	for document: String in documents:
		if ROOT_INDEXES.has(document):
			continue
		assert_bool(linked.has(document)).override_failure_message(
			"%s is in the library but no page links to it, so nothing routes a reader there."
			% document
		).is_true()
	assert_int(documents.size()).is_greater(1)


## A slash command with no frontmatter is a file the command menu cannot offer, and an empty
## one is a command that does nothing when it fires.
func test_every_slash_command_workflow_is_discoverable() -> void:
	var workflows: PackedStringArray = PackedStringArray()
	_collect_markdown(WORKFLOW_DIR, workflows)
	assert_int(workflows.size()).override_failure_message(
		"no workflow was found under %s; the slash commands are gone." % WORKFLOW_DIR
	).is_greater(0)
	for document: String in workflows:
		var text: String = _read(document)
		assert_bool(_has_frontmatter(text)).override_failure_message(
			"%s has no YAML frontmatter, so Cline cannot list it in the command menu." % document
		).is_true()
		assert_bool(text.contains("description:")).override_failure_message(
			"%s declares no `description:`, so the menu shows a name and no explanation."
			% document
		).is_true()


## A rule without `paths:` is loaded on every turn, which is the cost the `.clinerules` byte
## cap exists to prevent. Path scoping is what makes a rule free until it applies.
func test_every_project_rule_is_path_scoped() -> void:
	var rules: PackedStringArray = PackedStringArray()
	_collect_markdown(RULE_DIR, rules)
	assert_int(rules.size()).override_failure_message(
		"no path-scoped rule was found under %s." % RULE_DIR
	).is_greater(0)
	for document: String in rules:
		var text: String = _read(document)
		assert_bool(_has_frontmatter(text)).override_failure_message(
			"%s has no YAML frontmatter, so Cline loads it on every turn." % document
		).is_true()
		assert_bool(text.contains("paths:")).override_failure_message(
			"%s has frontmatter but no `paths:`, which makes it an always-on rule." % document
		).is_true()


## The Cline layer points into the library rather than restating it, so the same stale-pointer
## failure applies: a skill renamed out from under a workflow breaks the command silently.
func test_every_pointer_in_the_cline_layer_resolves() -> void:
	var checked: int = 0
	for document: String in _cline_documents():
		for token: String in _match(_read(document), BACKTICK_SPAN):
			var resolved: String = _pointer_target(token)
			if resolved.is_empty():
				continue
			checked += 1
			assert_bool(_exists(resolved)).override_failure_message(
				"%s points at %s, which does not exist." % [document, token]
			).is_true()
	assert_int(checked).override_failure_message(
		"no pointer under .cline/ was checked; the file walk or the pointer regex is broken."
	).is_greater(0)
