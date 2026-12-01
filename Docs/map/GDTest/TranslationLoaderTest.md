<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/TranslationLoaderTest.gd` — `class_name TranslationLoaderTest` extends `GdUnitTestSuite`

`179` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the runtime translation loader: the `.po` parser, the registration with Godot's TranslationServer, the English fallback and the fuzzy skip. The failure th…

Constants:
- L13 `SCRATCH_DIR: String = "user://_translation_loader_test"`
- L15 `CATALOG: String = (`
- L48 `BOM_CATALOG: String = (` — A catalog saved by an editor that writes a byte-order mark, with no header block in front of it - so the mark sits directly on the first `msgctxt` the parser ha…

Public API:
- L56-62 `after_test() -> void`
- L65-66 `before_test() -> void`
- L71-78 `test_a_multiline_catalog_round_trips() -> void` — A multi-line `msgid`/`msgstr` written as adjacent chunks reads back as one value, and the translation is reachable through `TranslationServer` once the locale i…
- L83-87 `test_the_key_is_the_context() -> void` — Two identical English strings under different keys resolve to different translations, which is the whole reason the key is the gettext context rather than the s…
- L92-96 `test_a_fuzzy_entry_is_not_registered() -> void` — An entry the merge marked `#, fuzzy` keeps its old text on disk but is not registered, so the game falls back to English instead of showing a translation nobody…
- L102-108 `test_a_fuzzy_entry_with_a_previous_msgid_is_not_registered() -> void` — A `#, fuzzy` entry also carries a `#\| msgid` line, which is what a re-merge writes to show the source it replaced. Only a `#,` line may set the flag: letting an…
- L113-117 `test_a_byte_order_mark_does_not_hide_the_first_entry() -> void` — A byte-order mark is not whitespace to `strip_edges`, so a parser that does not drop it reads the first line as garbage and loses the entry that line belonged t…
- L122-124 `test_an_untranslated_catalog_registers_nothing() -> void` — A catalog with no translations registers nothing, so `load_all` reports that honestly rather than counting ten empty files as a successful load.
- L129-130 `test_a_missing_directory_is_not_an_error() -> void` — A directory that does not exist is not an error: a build without catalogs still runs, in English, instead of failing on a missing folder.
- L135-137 `test_an_unknown_key_falls_back_to_the_source() -> void` — A key with no catalog behind it falls back to the English source, and an empty source stays empty rather than turning into a lookup of the empty string.
- L143-154 `test_the_shipped_catalogs_parse() -> void` — The shipped catalogs are what the pipeline actually produces, so they must parse. The count is not pinned - strings are added every patch - but the key names ar…

Private:
- L157-158 `_write`
- L161-166 `_write_text`
- L169-178 `_untranslated`

Uses: LanguageSettings, TranslationLoader
Used by: —
Loads: —

