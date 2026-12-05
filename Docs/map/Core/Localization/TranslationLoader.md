<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Localization/TranslationLoader.gd` — `class_name TranslationLoader` extends `RefCounted`

`188` lines · [back to the map](../../../CODEBASE_MAP.md)

> Registers the catalogs in `Data/Localization/` with Godot's `TranslationServer`. The catalogs are GNU gettext `.po` files: the format Weblate and Crowdin both s…

Sections: Constants · Private Variables · Public Methods · Private Methods

Constants:
- L18 `DEFAULT_DIR: String = "res://Data/Localization"`
- L19 `PO_EXTENSION: String = ".po"`
- L21 `KEYWORDS: Array[String] = ["msgctxt", "msgid", "msgstr"]` — The three gettext keywords an entry is built from, in the order a reader may meet them.
- L24 `BOM: String = "\uFEFF"` — A byte-order mark a Windows editor may leave in front of the file. `strip_edges()` does not treat it as whitespace, so left in place it makes the first line unr…
- L27 `ESCAPES: Dictionary` — The escapes a `.po` file may carry. A backslash that is not one of these is passed through rather than swallowing the character after it.

State:
- L31 `_directory: String = ""`
- L32 `_catalog_count: int = 0`

Public API:
- L40-57 `static load_all(dir_path: String = DEFAULT_DIR, locales: PackedStringArray = PackedStringArray()) -> int` — Registers every catalog for `locales` (or the shipped list) under `dir_path`. Returns how many catalogs carried at least one translation, so a caller can tell "…
- L65-71 `static translate_key(key: String, source: String) -> String` — The translation of `source` under `key`, or `source` when there is none. `key` is the catalog's `msgctxt`, which is what lets two identical English strings tran…
- L75-77 `static reset() -> void` — Forgets the catalog set, so the next `load_all` re-reads it. For tests and tooling.

Private:
- L81-89 `_load_catalog`
- L92-100 `_to_translation`
- L105-109 `_as_bool`
- L118-152 `_parse`
- L155-159 `_keyword`
- L162-167 `_append`
- L170-171 `_unquote`
- L174-186 `_unescape`

Uses: LanguageSettings
Used by: Core/Inventory/StoneEffect.gd, Core/Save/RunSaveSerializer.gd, GDTest/TranslationLoaderTest.gd, Scenes/BattleScene/GeneralOptionBinding.gd, Scenes/BattleScene/InventoryBinding.gd, Scenes/BattleScene/RunSaveBinding.gd, Scenes/HUD/InventoryItemVisuals.gd, Scenes/HUD/PauseMenuOverlay.gd, Scenes/HUD/PileViewerPopup.gd, Scenes/HUD/ResumeRunPrompt.gd, Skills/KeywordGlossary.gd, Skills/SkillPreviewFormatter.gd
Loads: res://Data/Localization

