<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/HudTooltip.gd` — `class_name HudTooltip` extends `Control`

`94` lines · [back to the map](../../../CODEBASE_MAP.md)

> Content of the hover tooltip for one top-bar widget. Every icon in the top bar is the same placeholder logo, so the icon alone cannot say what the number beside…

Sections: Constants · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L27 `TITLE_FONT_SIZE: int = 13`
- L28 `BODY_FONT_SIZE: int = 12`
- L30 `LINE_SEPARATION: int = 2` — Space between the title and the description.
- L33 `TITLE_COLOR: Color = Color(0.55, 0.86, 1.0)` — Text colours. The slab itself is the tooltip theme's (HudTooltipTheme.tres).
- L34 `BODY_COLOR: Color = Color(0.80, 0.85, 0.93)`
- L37 `TITLE_COLOR_CONTRAST: Color = Color(0.74, 0.96, 1.0)` — The same two for a high-contrast reader: both lines are lifted to near-white so the description no longer sits close to the slab's own value.
- L38 `BODY_COLOR_CONTRAST: Color = Color(1.0, 1.0, 1.0)`

Public API:
- L57-78 `static build_tooltip_content(for_text: String) -> Control` — Builds the tooltip content for one `tooltip_text` payload: the first line is the title, every following line the description. A payload without a line break ren…

Private:
- L46-47 `_make_custom_tooltip`
- L86-92 `_build_label`

Uses: AccessibilityProfile
Used by: GDTest/AccessibilityProfileCoverageTest.gd, GDTest/HudTooltipTest.gd
Loads: —

