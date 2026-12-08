<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/AgentReferenceLibraryTest.gd` — `class_name AgentReferenceLibraryTest` extends `GdUnitTestSuite`

`242` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the agent reference library: `GLOSSARY.md` and the `.agents/` folders the steering files route into, plus the `.cline/` slash commands and path-scoped rul…

Constants:
- L11 `LIBRARY_DIR: String = "res://.agents"`
- L12 `LIBRARY_PREFIX: String = ".agents/"`
- L15 `CLINE_PREFIX: String = ".cline/"` — Cline's project layer: the workflows a slash command runs, and the rules that must stay path-scoped so they cost nothing on a turn that does not touch their pat…
- L16 `WORKFLOW_DIR: String = "res://.cline/workflows"`
- L17 `RULE_DIR: String = "res://.cline/rules"`
- L18 `TOOL_PREFIX: String = "Tools/"`
- L22 `UNRESOLVABLE_MARKERS: Array[String] = [" ", "<", ">", "$"]` — A backticked recipe may name a path (`Tools/preflight.ps1`) or a command that contains one (`pwsh -File Tools/run_test.ps1 -Suite X`). Only the bare path is res…
- L24 `ENTRY_PATHS: Array[String] = [` — The pages a fresh agent is told to read first. Each one has to exist and carry text.
- L34 `POINTER_SOURCES: Array[String] = [` — The documents that hand a reader a pointer into the library: the two steering files and the adversarial review brief. A backticked path in one of them has to re…
- L40 `ROOT_DOCS: Array[String] = ["GLOSSARY.md", "AGENTS.md"]` — Repo-root documents the briefs name without a path prefix.
- L42 `ROOT_INDEXES: Array[String] = ["res://.agents/README.md"]` — The one entry point of the library; every other page has to be linked from somewhere.
- L43 `MARKDOWN_LINK: String = "\\]\\(([^)]+)\\)"`
- L44 `BACKTICK_SPAN: String = "`([^`]+)`"`

Public API:
- L125-132 `test_the_entry_documents_exist_and_carry_text() -> void`
- L135-149 `test_every_link_in_the_library_resolves() -> void`
- L152-165 `test_every_agents_pointer_in_the_steering_files_resolves() -> void`
- L170-186 `test_every_library_document_is_reached_from_the_index() -> void` — Progressive disclosure routes by pointer, so a page nothing links to is a page no reader is sent to: it may as well not be in the library.
- L191-205 `test_every_slash_command_workflow_is_discoverable() -> void` — A slash command with no frontmatter is a file the command menu cannot offer, and an empty one is a command that does nothing when it fires.
- L210-223 `test_every_project_rule_is_path_scoped() -> void` — A rule without `paths:` is loaded on every turn, which is the cost the `.clinerules` byte cap exists to prevent. Path scoping is what makes a rule free until it…
- L228-241 `test_every_pointer_in_the_cline_layer_resolves() -> void` — The Cline layer points into the library rather than restating it, so the same stale-pointer failure applies: a skill renamed out from under a workflow breaks th…

Private:
- L47-48 `_read`
- L51-54 `_exists`
- L59-61 `_has_frontmatter`
- L64-70 `_match`
- L73-77 `_markdown_files`
- L82-87 `_cline_documents`
- L90-98 `_collect_markdown`
- L103-107 `_resolve`
- L113-122 `_pointer_target`

Uses: —
Used by: —
Loads: res://.agents, res://.cline/workflows, res://.cline/rules, res://GLOSSARY.md, res://AGENTS.md, res://.clinerules, res://.agents/README.md, res://.agents/adr/README.md, res://.agents/skills/README.md, res://Tools/DiffReviewFormatter.gd, res://

