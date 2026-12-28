<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/SkillTooltipPopup.gd` — `class_name SkillTooltipPopup` extends `Control`

`413` lines · [back to the map](../../../CODEBASE_MAP.md)

> A term the player pointed at inside the body, so its card can be opened beside the callout.

Signals:
- L5 `keyword_hover_started(keyword_id: String)`
- L7 `keyword_hover_ended(keyword_id: String)` — The pointer left that term; the card closes once the grace window runs out.
- L9 `keyword_clicked(keyword_id: String)` — A term was clicked or tapped, which is how the same card is reached without a hover.

Constants:
- L11 `CARD_WIDTH: float = 310.0`
- L12 `MIN_CARD_HEIGHT: float = 88.0`
- L13 `ARROW_SIZE: float = 11.0`
- L14 `PAD_X: int = 14`
- L15 `PAD_Y: int = 11`
- L16 `SCREEN_MARGIN: float = 12.0`
- L18 `SHOW_CATEGORY_ICONS: bool = false` — Temporary toggle: category icon row in the tooltip header.
- L22 `NORMAL_SUBTITLE: Color = Color(0.75, 0.80, 0.90)` — Shipped text colours. Kept as constants so the high-contrast pair below reads as a deliberate second palette rather than a stray literal.
- L23 `NORMAL_BODY: Color = Color(0.93, 0.95, 0.98)`
- L24 `HIGH_CONTRAST_SUBTITLE: Color = Color(0.60, 0.96, 1.00)`
- L25 `HIGH_CONTRAST_BODY: Color = Color(1.00, 1.00, 1.00)`
- L28 `PANEL_ALPHA: float = 0.97` — The slate's own alpha, lifted to fully opaque for a high-contrast reader so the board behind the callout cannot tint the text.
- L29 `PANEL_ALPHA_HIGH_CONTRAST: float = 1.0`

State:
- L31 `icon_catalog: CardIconCatalog`
- L33 `_accent_color: Color = Color(0.49, 0.83, 0.99)`
- L34 `_arrow_on_left: bool = true`
- L35 `_arrow_local_y: float = 40.0`
- L36 `_open_tween: Tween`
- L37 `_target_position: Vector2 = Vector2.ZERO`
- L39 `_margin: MarginContainer`
- L40 `_vbox: VBoxContainer`
- L41 `_header_label: Label`
- L42 `_icons_box: HBoxContainer`
- L43 `_subtitle_label: Label`
- L44 `_body_rtl: RichTextLabel`
- L45 `_footer_sep: ColorRect`
- L46 `_footer_rtl: RichTextLabel`
- L47 `_locked: bool = false`

Public API:
- L174-235 `show_callout(data: Dictionary, anchor_rect: Rect2) -> void`
- L238-242 `hide_callout() -> void`
- L249-253 `set_interactive(enabled: bool) -> void` — Lets the callout take the pointer so a linked term can be hovered or tapped. Off while the callout is hidden, and off for the whole of a card drag: the drag hol…
- L259-263 `set_locked_visual(locked: bool) -> void` — Marks the callout as pinned. A player who tapped to lock it needs to see that it will stay on screen until they tap outside, which a frame drawn identically to…
- L267-268 `is_locked() -> bool` — Whether the callout is pinned right now.
- L273-274 `is_interactive() -> bool` — Whether the body currently takes the pointer. False while the callout is hidden and for the whole of a card drag, and a test reads it to prove a drop is never b…
- L280-283 `is_pointer_on_body(point: Vector2) -> bool` — True while `point` is over the words themselves. A linked term only exists inside them, so this is what tells a reader that has wandered off the prose from one…
- L294-295 `get_callout_rect() -> Rect2` — The rect the callout settles on, so a second slab (the chained keyword stack) can dock beside it instead of guessing the same geometry. Not a live `get_global_r…
- L300-301 `is_arrow_on_left() -> bool` — True while the callout sits to the right of its anchor, i.e. its beak is on the left edge and anything chained to it belongs on the right.

Private:
- L50-55 `_init`
- L58-77 `_build_ui`
- L80-97 `_build_header_row`
- L100-108 `_build_subtitle`
- L111-116 `_make_separator`
- L119-136 `_build_body`
- L139-151 `_build_footer`
- L154-162 `_apply_side_margins`
- L165-171 `_sync_wrap_widths`
- L304-319 `_apply_text_contrast`
- L322-325 `_kill_open_tween`
- L328-329 `_panel_alpha`
- L332-350 `_rebuild_category_icons`
- L353-391 `_draw`
- L394-398 `_on_meta_hover_started`
- L401-405 `_on_meta_hover_ended`
- L408-412 `_on_meta_clicked`

Uses: AccessibilityProfile, CardIconCatalog, KeywordGlossary
Used by: GDTest/AccessibilityProfileCoverageTest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/HudTooltipTest.gd, GDTest/InventoryModalPlaytestTest.gd, GDTest/KeywordInspectionTest.gd, GDTest/TooltipInspectionPlaytestTest.gd, GDTest/UnitInspectorPlaytestTest.gd, Scenes/HUD/BattleOverlayController.gd
Loads: —

