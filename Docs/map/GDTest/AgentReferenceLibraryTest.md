<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/AgentReferenceLibraryTest.gd` — `class_name AgentReferenceLibraryTest` extends `GdUnitTestSuite`

`303` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the agent reference library: `GLOSSARY.md` and the `.agents/` folders the steering files route into, plus the `.cline/` slash commands, path-scoped rules…

Constants:
- L11 `LIBRARY_DIR: String = "res://.agents"`
- L12 `LIBRARY_PREFIX: String = ".agents/"`
- L15 `CLINE_PREFIX: String = ".cline/"` — Cline's project layer: the workflows a slash command runs, and the rules that must stay path-scoped so they cost nothing on a turn that does not touch their pat…
- L16 `WORKFLOW_DIR: String = "res://.cline/workflows"`
- L17 `RULE_DIR: String = "res://.cline/rules"`
- L20 `SKILL_DIR: String = "res://.cline/skills"`
- L21 `SKILL_FILE: String = "SKILL.md"`
- L22 `LIBRARY_SKILL_DIR: String = "res://.agents/skills"`
- L23 `LIBRARY_SKILL_INDEX: String = "README.md"`
- L25 `MAX_SKILL_DESCRIPTION: int = 1024`
- L26 `TOOL_PREFIX: String = "Tools/"`
- L30 `UNRESOLVABLE_MARKERS: Array[String] = [" ", "<", ">", "$"]` — A backticked recipe may name a path (`Tools/preflight.ps1`) or a command that contains one (`pwsh -File Tools/run_test.ps1 -Suite X`). Only the bare path is res…
- L32 `ENTRY_PATHS: Array[String] = [` — The pages a fresh agent is told to read first. Each one has to exist and carry text.
- L42 `POINTER_SOURCES: Array[String] = [` — The documents that hand a reader a pointer into the library: the two steering files and the adversarial review brief. A backticked path in one of them has to re…
- L48 `ROOT_DOCS: Array[String] = ["GLOSSARY.md", "AGENTS.md"]` — Repo-root documents the briefs name without a path prefix.
- L50 `ROOT_INDEXES: Array[String] = ["res://.agents/README.md"]` — The one entry point of the library; every other page has to be linked from somewhere.
- L51 `MARKDOWN_LINK: String = "\\]\\(([^)]+)\\)"`
- L52 `BACKTICK_SPAN: String = "`([^`]+)`"`

Public API:
- L144-151 `test_the_entry_documents_exist_and_carry_text() -> void`
- L154-168 `test_every_link_in_the_library_resolves() -> void`
- L171-184 `test_every_agents_pointer_in_the_steering_files_resolves() -> void`
- L189-205 `test_every_library_document_is_reached_from_the_index() -> void` — Progressive disclosure routes by pointer, so a page nothing links to is a page no reader is sent to: it may as well not be in the library.
- L210-224 `test_every_slash_command_workflow_is_discoverable() -> void` — A slash command with no frontmatter is a file the command menu cannot offer, and an empty one is a command that does nothing when it fires.
- L229-242 `test_every_project_rule_is_path_scoped() -> void` — A rule without `paths:` is loaded on every turn, which is the cost the `.clinerules` byte cap exists to prevent. Path scoping is what makes a rule free until it…
- L249-284 `test_every_cline_skill_matches_its_library_page() -> void` — A native skill only fires when its frontmatter names the folder and describes when to use it, and the procedure lives in the library so it has exactly one home.…
- L289-302 `test_every_pointer_in_the_cline_layer_resolves() -> void` — The Cline layer points into the library rather than restating it, so the same stale-pointer failure applies: a skill renamed out from under a workflow breaks th…

Private:
- L55-56 `_read`
- L59-62 `_exists`
- L67-69 `_has_frontmatter`
- L74-79 `_frontmatter_value`
- L82-88 `_match`
- L91-95 `_markdown_files`
- L100-106 `_cline_documents`
- L109-117 `_collect_markdown`
- L122-126 `_resolve`
- L132-141 `_pointer_target`

Uses: —
Used by: —
Loads: res://.agents, res://.cline/workflows, res://.cline/rules, res://.cline/skills, res://.agents/skills, res://GLOSSARY.md, res://AGENTS.md, res://.clinerules, res://.agents/README.md, res://.agents/adr/README.md, res://.agents/skills/README.md, res://Tools/DiffReviewFormatter.gd, res://

