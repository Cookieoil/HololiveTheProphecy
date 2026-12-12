<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `GDTest/UiFontCoverageTest.gd` — `class_name UiFontCoverageTest` extends `GdUnitTestSuite`

`284` lines · [back to the map](../../CODEBASE_MAP.md)

> Locks the interface's font chain: the project theme must draw every script the translations will bring, and the saved theme must still be the one `Core/Localiza…

Constants:
- L18 `THEME_PATH: String = "res://Scenes/HUD/UiTheme.tres"`
- L19 `THEME_SETTING: String = "gui/theme/custom"`
- L20 `BASE_FACE_NAME: String = "Noto Sans"`
- L23 `SHARED_HANZI: int = 0x4F53` — `体`, one codepoint that every CJK script draws as a different glyph: Han unification is why the chain has to lead with the language's own face instead of always…

Public API:
- L49-53 `test_the_project_theme_is_the_saved_ui_theme() -> void` — The theme the game ships is the theme the project setting points at, and it is the one the running tree draws with - a saved theme nobody assigned changes nothi…
- L58-71 `test_every_text_type_draws_with_the_bundled_face() -> void` — Every type that draws text carries the chain itself. The built-in theme gives each of these its own `font` item, so a project theme that skips one silently keep…
- L76-85 `test_every_rich_text_item_is_filled() -> void` — A translated string with a `[b]` in it needs a bold font of its own, and a `[i]`, a `[s]` or a mono run resolves through items a theme can forget to fill.
- L92-109 `test_the_bundled_faces_cover_every_script_they_carry() -> void` — The two bundled faces carry the scripts they are shipped for, read from the assets themselves: a face that silently lost its Vietnamese or symbol coverage fails…
- L115-133 `test_the_chain_draws_every_script_the_ui_ships() -> void` — The chain a translation is drawn with covers every script once the platform's own CJK families are consulted. A script this machine has no family for is reporte…
- L138-162 `test_every_cjk_script_declares_its_platform_families() -> void` — The chain's fallback layers are the ones the plan names, so a theme saved before a family was added to the plan fails instead of quietly drawing one script shor…
- L169-189 `test_every_cjk_layer_asks_for_the_weight_of_its_chain() -> void` — Every CJK layer asks the platform for the weight of the chain it sits in. A layer that asked for nothing drew at its own 400 default, so `[b]偶像[/b]` came out ex…
- L194-212 `test_a_locale_leads_with_its_own_face_and_keeps_every_other() -> void` — A locale puts its own face first and keeps every other layer behind it, so the result is the same chain in a different order and no script can lose its family t…
- L219-251 `test_the_ordered_copy_leads_with_the_locale_and_leaves_the_original_alone() -> void` — A copy of the chain leads with the locale's own face, and the chain it came from is left exactly as it was. That second half is the load-bearing one: `体` has to…

Private:
- L26-29 `_theme`
- L32-33 `_rich_text_font`
- L36-44 `_weight_of`
- L254-260 `_chain_order`
- L263-267 `_planned_order`
- L270-274 `_layer_for`
- L279-283 `_drawer_of`

Uses: FontFallbackPlan
Used by: —
Loads: res://Scenes/HUD/UiTheme.tres

