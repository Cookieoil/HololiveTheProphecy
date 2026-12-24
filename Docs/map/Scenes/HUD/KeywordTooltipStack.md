<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/KeywordTooltipStack.gd` — `class_name KeywordTooltipStack` extends `Control`

`375` lines · [back to the map](../../../CODEBASE_MAP.md)

> The glossary cards chained beside an open skill callout. One card per inspected term, stacked in reading order: the term the pointer is on first, then the term…

Sections: Signals · Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods

Signals:
- L25 `keyword_hover_started(keyword_id: String, depth: int)` — The pointer landed on a linked term inside one of the cards, `depth` hops from the skill.
- L27 `keyword_hover_ended(keyword_id: String, depth: int)` — The pointer left that term.
- L29 `keyword_clicked(keyword_id: String, depth: int)` — That term was clicked or tapped.

Constants:
- L33 `CARD_WIDTH: float = 236.0`
- L34 `MIN_CARD_HEIGHT: float = 44.0`
- L35 `CARD_SEPARATION: float = 6.0`
- L39 `GAP_FROM_CALLOUT: float = 12.0` — Space between the callout's visible panel edge and the stack, in canvas pixels. Wider than the 8 px the callout leaves its own anchor: two borders 8 px apart st…
- L41 `SCREEN_MARGIN: float = 12.0` — The stack is kept this far inside the window's edge, matching the callout's own margin.
- L42 `PAD_X: int = 10`
- L43 `PAD_Y: int = 8`
- L44 `TITLE_FONT_SIZE: int = 13`
- L45 `BODY_FONT_SIZE: int = 12`
- L46 `LINE_SEPARATION: int = 2`
- L47 `ICON_SIZE: int = 16`
- L48 `FADE_TIME: float = 0.09`
- L52 `CARD_RADIUS: int = 0` — The card wears the unit frame's own geometry - square corners, one soft shadow - and spends its term's ink on a stripe down the left edge rather than on a rim,…
- L53 `STRIPE_WIDTH: int = 3`
- L55 `STRIPE_GAP: int = 3` — The stripe never touches its own text, or the two read as one smeared edge.
- L57 `BODY_WIDTH: float` — The prose column, already inset by the stripe, so the card's own width is what it claims.
- L58 `RIM_COLOR: Color = Color(1.0, 1.0, 1.0, 0.13)`
- L59 `CARD_SHADOW: Color = Color(0.0, 0.0, 0.0, 0.42)`
- L62 `DEBUFF_INK: Color = Color(0.75, 0.52, 0.98)` — A debuff's card frame is amethyst, a buff's emerald, so the two read as the badge strip beside the portrait does.
- L63 `BUFF_INK: Color = Color(0.43, 0.91, 0.72)`
- L64 `TITLE_COLOR: Color = Color(0.86, 0.92, 1.0)`
- L65 `BODY_COLOR: Color = Color(0.80, 0.85, 0.93)`
- L66 `TITLE_COLOR_CONTRAST: Color = Color(1.0, 1.0, 1.0)`
- L67 `BODY_COLOR_CONTRAST: Color = Color(1.0, 1.0, 1.0)`
- L70 `PANEL_COLOR: Color = Color(0.078, 0.072, 0.102, 0.97)` — The unit frame's plum-slate surface, so an open inspector and the card it opened share one material rather than two dialects of dark.
- L71 `PANEL_COLOR_CONTRAST: Color = Color(0.05, 0.05, 0.07, 1.0)`

State:
- L76 `icon_catalog: TooltipIconCatalog` — Resolves a card's glyph. Optional: a stack with no catalog still draws its text.
- L80 `_column: VBoxContainer`
- L81 `_fade_tween: Tween`
- L82 `_card_count: int = 0`
- L83 `_interactive: bool = false`
- L84 `_shown_ids: PackedStringArray = PackedStringArray()`

Public API:
- L109-133 `show_keywords(cards: Array, callout_rect: Rect2, callout_on_right: bool) -> int` — Draws one card per entry of `cards`, docked beside `callout_rect`. belongs on its far side
- L137-140 `hide_keywords() -> void` — Takes the stack off screen and frees its cards, so the next hover starts clean.
- L144-145 `is_open() -> bool` — Whether the stack is on screen right now.
- L149-150 `card_count() -> int` — How many cards the open stack is showing.
- L154-155 `showing_ids() -> PackedStringArray` — The term ids the open stack is showing, in reading order.
- L160-167 `set_interactive(enabled: bool) -> void` — Lets the cards take the pointer so a term inside a definition can be hovered or tapped. Off while the stack is hidden, and off for the whole of a card drag.
- L172-173 `get_stack_rect() -> Rect2` — The rect the open stack covers, so a pointer test can ask whether the callout's card is under the hand without reaching into the node tree.

Private:
- L89-98 `_init`
- L178-190 `_build_card`
- L194-209 `_card_style`
- L212-237 `_build_title_row`
- L240-263 `_build_body`
- L266-271 `_accent_of`
- L274-279 `_flag_of`
- L282-290 `_int_of`
- L293-296 `_body_of`
- L299-303 `_icon_texture`
- L307-323 `_place`
- L326-336 `_open`
- L339-346 `_clear_cards`
- L349-352 `_kill_tween`
- L355-359 `_on_meta_hover_started`
- L362-366 `_on_meta_hover_ended`
- L369-373 `_on_meta_clicked`

Uses: AccessibilityProfile, KeywordGlossary, TooltipIconCatalog, TooltipIconEntry
Used by: GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/HudTooltipTest.gd, GDTest/KeywordInspectionTest.gd, GDTest/TooltipInspectionPlaytestTest.gd, GDTest/UnitInspectorPlaytestTest.gd, GDTest/UnitInspectorStyleTest.gd, Scenes/BattleScene/UnitInspectorBinding.gd, Scenes/HUD/BattleOverlayController.gd
Loads: —

