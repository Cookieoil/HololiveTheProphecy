<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Localization/LanguageSettings.gd` — `class_name LanguageSettings` extends `RefCounted`

`206` lines · [back to the map](../../../CODEBASE_MAP.md)

> The player's interface language and the sample copy the General page previews. Pure on purpose, like AccessibilitySettings: the record is text in and plain Dict…

Sections: Constants · Public Variables · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L18 `SCHEMA_VERSION: int = 1`
- L19 `DEFAULT_PATH: String = "user://language_settings.json"`
- L20 `DEFAULT_LOCALE: String = "en"`
- L22 `ALL_LOCALES: Array[String] = [` — Every locale the selector offers, in the order its list shows them.
- L27 `LANGUAGE_TITLES: Dictionary = {` — The English name of each locale - what the selector reads out, because a player scanning the list reads the interface in the language they are looking at.
- L43 `SAMPLES: Dictionary = {` — The preview copy per locale. `name` is the language's own name, so the preview switches scripts inside one label the way a translated sentence will; `body` carr…

State:
- L109 `storage_path: String = DEFAULT_PATH` — Where the record is saved. Injectable so tooling never overwrites a real answer.
- L111 `locale: String = DEFAULT_LOCALE` — The chosen language: a locale id from `ALL_LOCALES`.

Public API:
- L125-128 `static locale_at(row_index: int) -> String` — The language the selector draws at `row_index`, or the shipped one for an index that is not in the list. The dropdown reports a position and the record stores a…
- L133-139 `static title_for(value: String) -> String` — The English name of a locale, so a hand-edited file cannot make the selector read out an empty row.
- L144-150 `static samples_for(value: String) -> Dictionary` — The preview copy of a locale: its own name, a title, a row of labels and a sentence. An unknown locale reads the shipped copy rather than an empty block.
- L154-155 `restore_defaults() -> void` — Puts the language back where it shipped.
- L159-160 `to_dict() -> Dictionary` — A plain snapshot for the Cancel rollback and for the JSON file.
- L165-166 `apply_dict(snapshot: Dictionary) -> void` — Restores a snapshot. A missing or unknown locale falls back to the shipped one instead of leaving the selector on a row that does not exist.
- L170-171 `set_locale(value: String) -> void` — Selects a locale, falling back to the shipped one for anything not in the list.
- L175-179 `index() -> int` — The position of the current locale in the selector's list.
- L183-188 `load_from_path(path: String = "") -> void` — Loads the record from disk. A missing or corrupt file leaves the defaults in place.
- L192-194 `save_to_path(path: String = "") -> bool` — Saves the record. Returns false when the file cannot be written.

Private:
- L115-117 `_init`
- L199-204 `_read_locale`

Uses: SettingsStorage
Used by: Core/Localization/TranslationLoader.gd, GDTest/GeneralTabPlaytestTest.gd, GDTest/LanguageSettingsTest.gd, GDTest/TranslationLoaderTest.gd, GDTest/UnitHudPlaytestTest.gd, Scenes/BattleScene/GeneralOptionBinding.gd, Scenes/HUD/GeneralTabView.gd, Scenes/HUD/SettingsPopup.gd, Tools/SnapshotRunner.gd
Loads: —

