<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/HudTooltip.gd` — `class_name HudTooltip` extends `Control`

`136` lines · [back to the map](../../../CODEBASE_MAP.md)

> Marks a top-bar widget (or the Debug button) as one that describes itself on hover. Every icon in the top bar is the same placeholder logo, so the icon alone ca…

Sections: Constants · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L24 `TITLE_FONT_SIZE: int = 13`
- L25 `BODY_FONT_SIZE: int = 12`
- L27 `LINE_SEPARATION: int = 2` — Space between the title and the description.
- L31 `MAX_LINE_WIDTH: float = 280.0` — Widest a tooltip line may draw before it wraps, in canvas pixels. Measured with the interface font rather than counted in characters: a 30-character Japanese li…
- L35 `WRAP_BREAK_FLAGS: int = (` — Break opportunities the wrap honours: a word boundary first, then any character once a single word - or a CJK run, which has no spaces at all - is wider than th…
- L39 `TITLE_COLOR: Color = UiPalette.TITLE_COLOR` — Text colours. The slab itself is the tooltip theme's (HudTooltipTheme.tres).
- L40 `BODY_COLOR: Color = UiPalette.READOUT_COLOR`
- L43 `TITLE_COLOR_CONTRAST: Color = Color(0.74, 0.96, 1.0)` — The same two for a high-contrast reader: both lines are lifted to near-white so the description no longer sits close to the slab's own value.
- L44 `BODY_COLOR_CONTRAST: Color = Color(1.0, 1.0, 1.0)`

Public API:
- L61-82 `static build_tooltip_content(for_text: String) -> Control` — Builds the tooltip content for one `tooltip_text` payload: the first line is the title, every following line the description. A payload without a line break ren…
- L115-124 `static measure_line_width(text: String, font_size: int) -> float` — Widest line of `text` as the interface font draws it at `font_size`, in canvas pixels. The wrap decision reads this instead of a character count, because the tw…
- L130-134 `static interface_font() -> Font` — The font every label in the slab draws with: the project theme's `Label` font (UiTheme.tres carries the interface chain and its CJK fallbacks), or the engine fa…

Private:
- L50-51 `_get_tooltip`
- L87-94 `_build_label`
- L98-106 `_fit_line`

Uses: AccessibilityProfile, UiPalette
Used by: GDTest/AccessibilityProfileCoverageTest.gd, GDTest/ConvertButtonTest.gd, GDTest/EndTurnButtonTest.gd, GDTest/HudTooltipTest.gd, GDTest/UiTokensTest.gd, Scenes/HUD/HudTooltipOverlay.gd
Loads: —

