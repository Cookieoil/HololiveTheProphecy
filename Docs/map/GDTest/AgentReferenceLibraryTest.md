<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/AgentReferenceLibraryTest.gd` — `class_name AgentReferenceLibraryTest` extends `GdUnitTestSuite`

`330` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the agent reference library: `GLOSSARY.md` and the `.agents/` folders the steering files route into, plus the `.cline/` slash commands, path-scoped rules…

Constants:
- L11 `LIBRARY_DIR: String = "res://.agents"`
- L12 `LIBRARY_PREFIX: String = ".agents/"`
- L15 `CLINE_PREFIX: String = ".cline/"` — Cline's project layer: the workflows a slash command runs, and the rules that must stay path-scoped so they cost nothing on a turn that does not touch their pat…
- L16 `WORKFLOW_DIR: String = "res://.cline/workflows"`
- L20 `RESERVED_WORKFLOW_NAMES: Array[String] = [` — Slash commands Cline binds itself. A workflow file with one of these names is shadowed by the built-in, which fires instead: `/compact` runs Cline's summariser…
- L28 `RULE_DIR: String = "res://.cline/rules"`
- L31 `SKILL_DIR: String = "res://.cline/skills"`
- L32 `SKILL_FILE: String = "SKILL.md"`
- L33 `LIBRARY_SKILL_DIR: String = "res://.agents/skills"`
- L34 `LIBRARY_SKILL_INDEX: String = "README.md"`
- L36 `MAX_SKILL_DESCRIPTION: int = 1024`
- L37 `TOOL_PREFIX: String = "Tools/"`
- L41 `UNRESOLVABLE_MARKERS: Array[String] = [" ", "<", ">", "$"]` — A backticked recipe may name a path (`Tools/preflight.ps1`) or a command that contains one (`pwsh -File Tools/run_test.ps1 -Suite X`). Only the bare path is res…
- L43 `ENTRY_PATHS: Array[String] = [` — The pages a fresh agent is told to read first. Each one has to exist and carry text.
- L53 `POINTER_SOURCES: Array[String] = [` — The documents that hand a reader a pointer into the library: the two steering files and the adversarial review brief. A backticked path in one of them has to re…
- L59 `ROOT_DOCS: Array[String] = ["GLOSSARY.md", "AGENTS.md"]` — Repo-root documents the briefs name without a path prefix.
- L61 `ROOT_INDEXES: Array[String] = ["res://.agents/README.md"]` — The one entry point of the library; every other page has to be linked from somewhere.
- L62 `MARKDOWN_LINK: String = "\\]\\(([^)]+)\\)"`
- L63 `BACKTICK_SPAN: String = "`([^`]+)`"`

Public API:
- L155-162 `test_the_entry_documents_exist_and_carry_text() -> void`
- L165-179 `test_every_link_in_the_library_resolves() -> void`
- L182-195 `test_every_agents_pointer_in_the_steering_files_resolves() -> void`
- L200-216 `test_every_library_document_is_reached_from_the_index() -> void` — Progressive disclosure routes by pointer, so a page nothing links to is a page no reader is sent to: it may as well not be in the library.
- L221-235 `test_every_slash_command_workflow_is_discoverable() -> void` — A slash command with no frontmatter is a file the command menu cannot offer, and an empty one is a command that does nothing when it fires.
- L240-251 `test_no_workflow_is_named_after_a_cline_builtin() -> void` — A workflow named after a Cline built-in never runs: the built-in handler wins the slash command, so the file is dead weight that reads like working procedure.
- L256-269 `test_every_project_rule_is_path_scoped() -> void` — A rule without `paths:` is loaded on every turn, which is the cost the `.clinerules` byte cap exists to prevent. Path scoping is what makes a rule free until it…
- L276-311 `test_every_cline_skill_matches_its_library_page() -> void` — A native skill only fires when its frontmatter names the folder and describes when to use it, and the procedure lives in the library so it has exactly one home.…
- L316-329 `test_every_pointer_in_the_cline_layer_resolves() -> void` — The Cline layer points into the library rather than restating it, so the same stale-pointer failure applies: a skill renamed out from under a workflow breaks th…

Private:
- L66-67 `_read`
- L70-73 `_exists`
- L78-80 `_has_frontmatter`
- L85-90 `_frontmatter_value`
- L93-99 `_match`
- L102-106 `_markdown_files`
- L111-117 `_cline_documents`
- L120-128 `_collect_markdown`
- L133-137 `_resolve`
- L143-152 `_pointer_target`

Uses: —
Used by: —
Loads: res://.agents, res://.cline/workflows, res://.cline/rules, res://.cline/skills, res://.agents/skills, res://GLOSSARY.md, res://AGENTS.md, res://.clinerules, res://.agents/README.md, res://.agents/adr/README.md, res://.agents/skills/README.md, res://Tools/DiffReviewFormatter.gd, res://

