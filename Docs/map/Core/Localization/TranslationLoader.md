<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Localization/TranslationLoader.gd` — `class_name TranslationLoader` extends `RefCounted`

`181` lines · [back to the map](../../../CODEBASE_MAP.md)

> Registers the catalogs in `Data/Localization/` with Godot's `TranslationServer`. The catalogs are GNU gettext `.po` files: the format Weblate and Crowdin both s…

Sections: Constants · Private Variables · Public Methods · Private Methods

Constants:
- L18 `DEFAULT_DIR: String = "res://Data/Localization"`
- L19 `PO_EXTENSION: String = ".po"`
- L21 `KEYWORDS: Array[String] = ["msgctxt", "msgid", "msgstr"]` — The three gettext keywords an entry is built from, in the order a reader may meet them.
- L24 `ESCAPES: Dictionary` — The escapes a `.po` file may carry. A backslash that is not one of these is passed through rather than swallowing the character after it.

State:
- L28 `_directory: String = ""`
- L29 `_catalog_count: int = 0`

Public API:
- L37-54 `static load_all(dir_path: String = DEFAULT_DIR, locales: PackedStringArray = PackedStringArray()) -> int` — Registers every catalog for `locales` (or the shipped list) under `dir_path`. Returns how many catalogs carried at least one translation, so a caller can tell "…
- L62-68 `static translate_key(key: String, source: String) -> String` — The translation of `source` under `key`, or `source` when there is none. `key` is the catalog's `msgctxt`, which is what lets two identical English strings tran…
- L72-74 `static reset() -> void` — Forgets the catalog set, so the next `load_all` re-reads it. For tests and tooling.

Private:
- L78-86 `_load_catalog`
- L89-97 `_to_translation`
- L102-106 `_as_bool`
- L112-145 `_parse`
- L148-152 `_keyword`
- L155-160 `_append`
- L163-164 `_unquote`
- L167-179 `_unescape`

Uses: LanguageSettings
Used by: GDTest/TranslationLoaderTest.gd, Scenes/BattleScene/GeneralOptionBinding.gd, Skills/SkillPreviewFormatter.gd
Loads: res://Data/Localization

