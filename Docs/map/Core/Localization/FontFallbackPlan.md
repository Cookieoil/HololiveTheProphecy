<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Localization/FontFallbackPlan.gd` — `class_name FontFallbackPlan` extends `RefCounted`

`147` lines · [back to the map](../../../CODEBASE_MAP.md)

> The scripts the interface has to draw, and the font layers that carry them. The audience is the languages Steam players actually read, plus Vietnamese: English,…

Sections: Constants · Public Methods

Constants:
- L28 `BASE_FONT_PATH: String = "res://Data/Fonts/NotoSans-Variable.ttf"` — The bundled face every Latin, Greek, Cyrillic and Vietnamese glyph starts from.
- L34 `MARK_FONT_PATH: String` — The bundled face for the punctuation and symbols the game's own copy uses: the star a merged card wears, the arrow in a Moxie readout, "at least" in a threshold…
- L37 `UI_WEIGHT: int = 600` — The weight the interface draws at. 600 is the engine's own SemiBold reading, so the bundled placeholder keeps the face's weight unchanged.
- L39 `BOLD_WEIGHT: int = 700` — The weight a `[b]` run draws at, because a bold run is a separate font in a theme.
- L42 `BUNDLED_SCRIPTS: Array[StringName] = [&"latin_vi", &"cyrillic", &"symbols"]` — Script ids of every bundled face's own coverage, in the order the coverage test checks them.
- L44 `SYSTEM_SCRIPTS: Array[StringName] = [&"ja", &"ko", &"sc", &"tc"]` — Script ids carried by a system family, in the order the fallback chain tries them.
- L48 `SYSTEM_FAMILIES: Dictionary = {` — One family list per script, the platform's own names first. An entry that resolves to nothing is skipped rather than fatal: a player whose machine has no Korean…
- L66 `SCRIPT_SAMPLES: Dictionary = {` — One sample per script. The coverage test asks the theme's font to draw every character of these, so a face that silently lost its Vietnamese or Korean coverage…
- L77 `TEXT_TYPES: Array[StringName] = [` — The theme types that draw text. Each one owns a `font` item in the built-in theme, so the project theme has to override every one of them.
- L83 `RICH_TEXT_TYPE: StringName = &"RichTextLabel"` — The one text type that also owns a family of weight and style items, so a `[b]` or a `[i]` run is a separate font the theme has to supply.
- L85 `RICH_TEXT_ITEMS: Array[StringName] = [` — The rich-text items, in the order the theme fills them.

Public API:
- L94-95 `static bundled_paths() -> PackedStringArray` — Every bundled face the theme needs, so a missing asset fails before a theme is saved that would quietly fall back to the engine's face.
- L99-105 `static scripts() -> PackedStringArray` — Every script the plan declares, bundled first and system-carried after.
- L109-119 `static families_for(script_id: StringName) -> PackedStringArray` — The platform family names a script is carried by, most specific first.
- L124-128 `static system_layer(script_id: StringName) -> SystemFont` — A ready fallback layer for one script: a `SystemFont` the engine resolves against the platform, so the theme carries no CJK bytes of its own.
- L133-145 `static missing_codepoints(font: Font, script_id: StringName) -> PackedStringArray` — The characters of `script_id`'s sample that `font` cannot draw. An empty answer means the face covers that script.

Uses: —
Used by: GDTest/LanguageSettingsTest.gd, GDTest/UiFontCoverageTest.gd, Tools/gen_ui_theme.gd
Loads: res://Data/Fonts/NotoSans-Variable.ttf, res://Data/Fonts/NotoSansMath-Regular.ttf

