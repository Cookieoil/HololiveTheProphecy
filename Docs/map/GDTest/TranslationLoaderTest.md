<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/TranslationLoaderTest.gd` — `class_name TranslationLoaderTest` extends `GdUnitTestSuite`

`139` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the runtime translation loader: the `.po` parser, the registration with Godot's TranslationServer, the English fallback and the fuzzy skip. The failure th…

Constants:
- L13 `SCRATCH_DIR: String = "user://_translation_loader_test"`
- L15 `CATALOG: String = (`

Public API:
- L40-46 `after_test() -> void`
- L49-50 `before_test() -> void`
- L55-62 `test_a_multiline_catalog_round_trips() -> void` — A multi-line `msgid`/`msgstr` written as adjacent chunks reads back as one value, and the translation is reachable through `TranslationServer` once the locale i…
- L67-71 `test_the_key_is_the_context() -> void` — Two identical English strings under different keys resolve to different translations, which is the whole reason the key is the gettext context rather than the s…
- L76-80 `test_a_fuzzy_entry_is_not_registered() -> void` — An entry the merge marked `#, fuzzy` keeps its old text on disk but is not registered, so the game falls back to English instead of showing a translation nobody…
- L85-87 `test_an_untranslated_catalog_registers_nothing() -> void` — A catalog with no translations registers nothing, so `load_all` reports that honestly rather than counting ten empty files as a successful load.
- L92-93 `test_a_missing_directory_is_not_an_error() -> void` — A directory that does not exist is not an error: a build without catalogs still runs, in English, instead of failing on a missing folder.
- L98-100 `test_an_unknown_key_falls_back_to_the_source() -> void` — A key with no catalog behind it falls back to the English source, and an empty source stays empty rather than turning into a lookup of the empty string.
- L106-117 `test_the_shipped_catalogs_parse() -> void` — The shipped catalogs are what the pipeline actually produces, so they must parse. The count is not pinned - strings are added every patch - but the key names ar…

Private:
- L120-126 `_write`
- L129-138 `_untranslated`

Uses: LanguageSettings, TranslationLoader
Used by: —
Loads: —

