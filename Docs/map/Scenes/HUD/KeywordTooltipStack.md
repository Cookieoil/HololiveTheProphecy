<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/KeywordTooltipStack.gd` — `class_name KeywordTooltipStack` extends `Control`

`271` lines · [back to the map](../../../CODEBASE_MAP.md)

> The glossary cards chained beside an open skill callout. One card per keyword, stacked in reading order: the skill's own terms first, then the terms their defin…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L19 `CARD_WIDTH: float = 236.0`
- L20 `MIN_CARD_HEIGHT: float = 44.0`
- L21 `CARD_SEPARATION: float = 6.0`
- L23 `GAP_FROM_CALLOUT: float = 8.0` — Space between the callout's edge and the stack, in canvas pixels.
- L25 `SCREEN_MARGIN: float = 12.0` — The stack is kept this far inside the window's edge, matching the callout's own margin.
- L26 `PAD_X: int = 10`
- L27 `PAD_Y: int = 8`
- L28 `TITLE_FONT_SIZE: int = 13`
- L29 `BODY_FONT_SIZE: int = 12`
- L30 `LINE_SEPARATION: int = 2`
- L31 `ICON_SIZE: int = 16`
- L32 `FADE_TIME: float = 0.09`
- L35 `DEBUFF_INK: Color = Color(0.75, 0.52, 0.98)` — A debuff's card frame is amethyst, a buff's emerald, so the two read as the badge strip beside the portrait does.
- L36 `BUFF_INK: Color = Color(0.43, 0.91, 0.72)`
- L37 `TITLE_COLOR: Color = Color(0.86, 0.92, 1.0)`
- L38 `BODY_COLOR: Color = Color(0.80, 0.85, 0.93)`
- L39 `TITLE_COLOR_CONTRAST: Color = Color(1.0, 1.0, 1.0)`
- L40 `BODY_COLOR_CONTRAST: Color = Color(1.0, 1.0, 1.0)`
- L41 `PANEL_COLOR: Color = Color(0.08, 0.09, 0.13, 0.97)`
- L42 `PANEL_COLOR_CONTRAST: Color = Color(0.05, 0.05, 0.07, 1.0)`

State:
- L47 `icon_catalog: TooltipIconCatalog` — Resolves a card's glyph. Optional: a stack with no catalog still draws its text.
- L51 `_column: VBoxContainer`
- L52 `_fade_tween: Tween`
- L53 `_card_count: int = 0`

Public API:
- L78-103 `show_keywords(cards: Array, callout_rect: Rect2, callout_on_right: bool) -> int` — Draws one card per entry of `cards`, docked beside `callout_rect`. belongs on its far side
- L107-110 `hide_keywords() -> void` — Takes the stack off screen and frees its cards, so the next hover starts clean.
- L114-115 `is_open() -> bool` — Whether the stack is on screen right now.
- L119-120 `card_count() -> int` — How many cards the open stack is showing.

Private:
- L58-67 `_init`
- L125-137 `_build_card`
- L142-156 `_card_style`
- L159-184 `_build_title_row`
- L189-205 `_build_body`
- L208-213 `_accent_of`
- L216-220 `_icon_texture`
- L225-241 `_place`
- L244-254 `_open`
- L257-263 `_clear_cards`
- L266-269 `_kill_tween`

Uses: AccessibilityProfile, LethalPreviewBadge, TooltipIconCatalog, TooltipIconEntry
Used by: GDTest/CombatPreviewAndGlossaryPlaytestTest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/HudTooltipTest.gd, Scenes/HUD/BattleOverlayController.gd
Loads: —

