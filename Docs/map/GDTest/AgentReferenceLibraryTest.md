<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/AgentReferenceLibraryTest.gd` — `class_name AgentReferenceLibraryTest` extends `GdUnitTestSuite`

`156` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the agent reference library: `GLOSSARY.md` and the `.agents/` folders the steering files route into. The library is deliberately invisible to every gate -…

Constants:
- L11 `LIBRARY_DIR: String = "res://.agents"`
- L12 `LIBRARY_PREFIX: String = ".agents/"`
- L14 `ENTRY_PATHS: Array[String] = [` — The pages a fresh agent is told to read first. Each one has to exist and carry text.
- L24 `POINTER_SOURCES: Array[String] = [` — The documents that hand a reader a pointer into the library: the two steering files and the adversarial review brief. A backticked path in one of them has to re…
- L30 `ROOT_DOCS: Array[String] = ["GLOSSARY.md", "AGENTS.md"]` — Repo-root documents the briefs name without a path prefix.
- L32 `ROOT_INDEXES: Array[String] = ["res://.agents/README.md"]` — The one entry point of the library; every other page has to be linked from somewhere.
- L33 `MARKDOWN_LINK: String = "\\]\\(([^)]+)\\)"`
- L34 `BACKTICK_SPAN: String = "`([^`]+)`"`

Public API:
- L94-101 `test_the_entry_documents_exist_and_carry_text() -> void`
- L104-118 `test_every_link_in_the_library_resolves() -> void`
- L121-134 `test_every_agents_pointer_in_the_steering_files_resolves() -> void`
- L139-155 `test_every_library_document_is_reached_from_the_index() -> void` — Progressive disclosure routes by pointer, so a page nothing links to is a page no reader is sent to: it may as well not be in the library.

Private:
- L37-38 `_read`
- L41-44 `_exists`
- L47-53 `_match`
- L56-60 `_markdown_files`
- L63-71 `_collect_markdown`
- L76-80 `_resolve`
- L85-91 `_pointer_target`

Uses: —
Used by: —
Loads: res://.agents, res://GLOSSARY.md, res://AGENTS.md, res://.clinerules, res://.agents/README.md, res://.agents/adr/README.md, res://.agents/skills/README.md, res://Tools/DiffReviewFormatter.gd, res://

