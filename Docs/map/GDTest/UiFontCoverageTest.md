<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/UiFontCoverageTest.gd` — `class_name UiFontCoverageTest` extends `GdUnitTestSuite`

`163` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the interface's font chain: the project theme must draw every script the translations will bring, and the saved theme must still be the one `Core/Localiza…

Constants:
- L18 `THEME_PATH: String = "res://Scenes/HUD/UiTheme.tres"`
- L19 `THEME_SETTING: String = "gui/theme/custom"`
- L20 `BASE_FACE_NAME: String = "Noto Sans"`

Public API:
- L49-53 `test_the_project_theme_is_the_saved_ui_theme() -> void` — The theme the game ships is the theme the project setting points at, and it is the one the running tree draws with - a saved theme nobody assigned changes nothi…
- L58-71 `test_every_text_type_draws_with_the_bundled_face() -> void` — Every type that draws text carries the chain itself. The built-in theme gives each of these its own `font` item, so a project theme that skips one silently keep…
- L76-85 `test_every_rich_text_item_is_filled() -> void` — A translated string with a `[b]` in it needs a bold font of its own, and a `[i]`, a `[s]` or a mono run resolves through items a theme can forget to fill.
- L92-109 `test_the_bundled_faces_cover_every_script_they_carry() -> void` — The two bundled faces carry the scripts they are shipped for, read from the assets themselves: a face that silently lost its Vietnamese or symbol coverage fails…
- L115-133 `test_the_chain_draws_every_script_the_ui_ships() -> void` — The chain a translation is drawn with covers every script once the platform's own CJK families are consulted. A script this machine has no family for is reporte…
- L138-162 `test_every_cjk_script_declares_its_platform_families() -> void` — The chain's fallback layers are the ones the plan names, so a theme saved before a family was added to the plan fails instead of quietly drawing one script shor…

Private:
- L25-28 `_theme`
- L31-32 `_rich_text_font`
- L36-44 `_weight_of`

Uses: FontFallbackPlan
Used by: —
Loads: res://Scenes/HUD/UiTheme.tres

