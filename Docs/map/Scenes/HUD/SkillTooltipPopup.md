<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/SkillTooltipPopup.gd` — `class_name SkillTooltipPopup` extends `Control`

`332` lines · [back to the map](../../../CODEBASE_MAP.md)

> extends Control, 18 function(s)

Constants:
- L4 `CARD_WIDTH: float = 310.0`
- L5 `MIN_CARD_HEIGHT: float = 88.0`
- L6 `ARROW_SIZE: float = 11.0`
- L7 `PAD_X: int = 14`
- L8 `PAD_Y: int = 11`
- L9 `SCREEN_MARGIN: float = 12.0`
- L11 `SHOW_CATEGORY_ICONS: bool = false` — Temporary toggle: category icon row in the tooltip header.
- L15 `NORMAL_SUBTITLE: Color = Color(0.75, 0.80, 0.90)` — Shipped text colours. Kept as constants so the high-contrast pair below reads as a deliberate second palette rather than a stray literal.
- L16 `NORMAL_BODY: Color = Color(0.93, 0.95, 0.98)`
- L17 `HIGH_CONTRAST_SUBTITLE: Color = Color(0.60, 0.96, 1.00)`
- L18 `HIGH_CONTRAST_BODY: Color = Color(1.00, 1.00, 1.00)`
- L21 `PANEL_ALPHA: float = 0.97` — The slate's own alpha, lifted to fully opaque for a high-contrast reader so the board behind the callout cannot tint the text.
- L22 `PANEL_ALPHA_HIGH_CONTRAST: float = 1.0`

State:
- L24 `icon_catalog: CardIconCatalog`
- L26 `_accent_color: Color = Color(0.49, 0.83, 0.99)`
- L27 `_arrow_on_left: bool = true`
- L28 `_arrow_local_y: float = 40.0`
- L29 `_open_tween: Tween`
- L31 `_margin: MarginContainer`
- L32 `_vbox: VBoxContainer`
- L33 `_header_label: Label`
- L34 `_icons_box: HBoxContainer`
- L35 `_subtitle_label: Label`
- L36 `_body_rtl: RichTextLabel`
- L37 `_footer_sep: ColorRect`
- L38 `_footer_rtl: RichTextLabel`

Public API:
- L163-225 `show_callout(data: Dictionary, anchor_rect: Rect2) -> void`
- L228-230 `hide_callout() -> void`
- L235-236 `get_callout_rect() -> Rect2` — The rect the callout currently covers on the board, so a second slab (the chained keyword stack) can dock beside it instead of guessing the same geometry.
- L241-242 `is_arrow_on_left() -> bool` — True while the callout sits to the right of its anchor, i.e. its beak is on the left edge and anything chained to it belongs on the right.

Private:
- L41-46 `_init`
- L49-67 `_build_ui`
- L72-89 `_build_header_row`
- L92-100 `_build_subtitle`
- L103-108 `_make_separator`
- L111-126 `_build_body`
- L129-140 `_build_footer`
- L143-151 `_apply_side_margins`
- L154-160 `_sync_wrap_widths`
- L248-263 `_apply_text_contrast`
- L266-269 `_kill_open_tween`
- L272-273 `_panel_alpha`
- L276-294 `_rebuild_category_icons`
- L297-331 `_draw`

Uses: AccessibilityProfile, CardIconCatalog
Used by: GDTest/AccessibilityProfileCoverageTest.gd, GDTest/CombatPreviewAndGlossaryPlaytestTest.gd, GDTest/HudTooltipTest.gd, Scenes/BattleScene/BattleControllerInput.gd, Scenes/BattleScene/BattleHotkeyController.gd, Scenes/HUD/BattleOverlayController.gd
Loads: —

