<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/KeywordTooltipStack.gd` — `class_name KeywordTooltipStack` extends `Control`

`273` lines · [back to the map](../../../CODEBASE_MAP.md)

> The glossary cards chained beside an open skill callout. One card per keyword, stacked in reading order: the skill's own terms first, then the terms their defin…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L19 `CARD_WIDTH: float = 236.0`
- L20 `MIN_CARD_HEIGHT: float = 44.0`
- L21 `CARD_SEPARATION: float = 6.0`
- L25 `GAP_FROM_CALLOUT: float = 12.0` — Space between the callout's visible panel edge and the stack, in canvas pixels. Wider than the 8 px the callout leaves its own anchor: two borders 8 px apart st…
- L27 `SCREEN_MARGIN: float = 12.0` — The stack is kept this far inside the window's edge, matching the callout's own margin.
- L28 `PAD_X: int = 10`
- L29 `PAD_Y: int = 8`
- L30 `TITLE_FONT_SIZE: int = 13`
- L31 `BODY_FONT_SIZE: int = 12`
- L32 `LINE_SEPARATION: int = 2`
- L33 `ICON_SIZE: int = 16`
- L34 `FADE_TIME: float = 0.09`
- L37 `DEBUFF_INK: Color = Color(0.75, 0.52, 0.98)` — A debuff's card frame is amethyst, a buff's emerald, so the two read as the badge strip beside the portrait does.
- L38 `BUFF_INK: Color = Color(0.43, 0.91, 0.72)`
- L39 `TITLE_COLOR: Color = Color(0.86, 0.92, 1.0)`
- L40 `BODY_COLOR: Color = Color(0.80, 0.85, 0.93)`
- L41 `TITLE_COLOR_CONTRAST: Color = Color(1.0, 1.0, 1.0)`
- L42 `BODY_COLOR_CONTRAST: Color = Color(1.0, 1.0, 1.0)`
- L43 `PANEL_COLOR: Color = Color(0.08, 0.09, 0.13, 0.97)`
- L44 `PANEL_COLOR_CONTRAST: Color = Color(0.05, 0.05, 0.07, 1.0)`

State:
- L49 `icon_catalog: TooltipIconCatalog` — Resolves a card's glyph. Optional: a stack with no catalog still draws its text.
- L53 `_column: VBoxContainer`
- L54 `_fade_tween: Tween`
- L55 `_card_count: int = 0`

Public API:
- L80-105 `show_keywords(cards: Array, callout_rect: Rect2, callout_on_right: bool) -> int` — Draws one card per entry of `cards`, docked beside `callout_rect`. belongs on its far side
- L109-112 `hide_keywords() -> void` — Takes the stack off screen and frees its cards, so the next hover starts clean.
- L116-117 `is_open() -> bool` — Whether the stack is on screen right now.
- L121-122 `card_count() -> int` — How many cards the open stack is showing.

Private:
- L60-69 `_init`
- L127-139 `_build_card`
- L144-158 `_card_style`
- L161-186 `_build_title_row`
- L191-207 `_build_body`
- L210-215 `_accent_of`
- L218-222 `_icon_texture`
- L227-243 `_place`
- L246-256 `_open`
- L259-265 `_clear_cards`
- L268-271 `_kill_tween`

Uses: AccessibilityProfile, LethalPreviewBadge, TooltipIconCatalog, TooltipIconEntry
Used by: GDTest/CombatPreviewAndGlossaryPlaytestTest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/HudTooltipTest.gd, Scenes/HUD/BattleOverlayController.gd
Loads: —

