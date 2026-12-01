<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/LanguageSettingsTest.gd` — `class_name LanguageSettingsTest` extends `GdUnitTestSuite`

`149` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the language record: the ten shipped locales, the sample copy the General page previews, and the fallback a corrupt file gets. The failure this exists for…

Constants:
- L12 `THEME_PATH: String = "res://Scenes/HUD/UiTheme.tres"`
- L13 `STORAGE_PATH: String = "user://_language_settings_test.json"`
- L16 `LOCALE_SCRIPTS: Dictionary` — The scripts the sample copy has to draw that a machine may have no family for: the platform owns those, so a missing one is reported rather than failed.

Public API:
- L19-21 `after_test() -> void`
- L26-33 `test_the_selector_offers_the_ten_shipped_languages() -> void` — The ten languages the window offers, in the order it lists them: five Latin (with their own diacritics), Russian, two CJK and Vietnamese.
- L39-56 `test_every_locale_carries_preview_copy() -> void` — Every locale carries its own sample copy - a name, a title, a row of labels and a sentence - and the sentence keeps a `[b]` run, because the bold font is one of…
- L62-81 `test_every_sample_is_drawable_by_the_project_theme() -> void` — The sample copy of every locale is drawn by the project theme's own chain. A bundled script must be covered outright; a CJK one is reported when the machine shi…
- L86-92 `test_an_unknown_locale_falls_back_to_the_shipped_one() -> void` — A locale the file names but this build does not know reads as the shipped one, so a hand-edited or future-locale file cannot leave the selector on an empty row.
- L97-118 `test_the_choice_round_trips_through_its_file() -> void` — Apply writes the choice and the next launch reads it back; a corrupt file leaves the shipped language in place instead of taking the record down with it.

Private:
- L121-126 `_script_for`
- L129-137 `_sample_text`
- L140-148 `_missing`

Uses: FontFallbackPlan, LanguageSettings
Used by: —
Loads: res://Scenes/HUD/UiTheme.tres

