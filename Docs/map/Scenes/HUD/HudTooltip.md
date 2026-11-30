<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/HudTooltip.gd` — `class_name HudTooltip` extends `Control`

`111` lines · [back to the map](../../../CODEBASE_MAP.md)

> Hover tooltip for one top-bar widget. Every icon in the top bar is the same placeholder logo, so the icon alone cannot say what the number beside it means. Inst…

Sections: Constants · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L24 `TITLE_FONT_SIZE: int = 13`
- L25 `BODY_FONT_SIZE: int = 12`
- L27 `LINE_SEPARATION: int = 2` — Space between the title and the description.
- L30 `TITLE_COLOR: Color = Color(0.55, 0.86, 1.0)` — Text colours. The slab itself is the tooltip theme's (HudTooltipTheme.tres).
- L31 `BODY_COLOR: Color = Color(0.80, 0.85, 0.93)`
- L34 `TITLE_COLOR_CONTRAST: Color = Color(0.74, 0.96, 1.0)` — The same two for a high-contrast reader: both lines are lifted to near-white so the description no longer sits close to the slab's own value.
- L35 `BODY_COLOR_CONTRAST: Color = Color(1.0, 1.0, 1.0)`

Public API:
- L64-85 `static build_tooltip_content(for_text: String) -> Control` — Builds the tooltip content for one `tooltip_text` payload: the first line is the title, every following line the description. A payload without a line break ren…

Private:
- L40-42 `_ready`
- L47-48 `_exit_tree`
- L53-54 `_get_tooltip`
- L93-99 `_build_label`
- L104-105 `_on_mouse_entered`
- L108-109 `_on_mouse_exited`

Uses: AccessibilityProfile
Used by: GDTest/AccessibilityProfileCoverageTest.gd, GDTest/HudTooltipTest.gd, Scenes/HUD/HudTooltipOverlay.gd
Loads: —

