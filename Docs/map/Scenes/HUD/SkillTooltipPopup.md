<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/SkillTooltipPopup.gd` — `class_name SkillTooltipPopup` extends `Control`

`343` lines · [back to the map](../../../CODEBASE_MAP.md)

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
- L33 `_target_position: Vector2 = Vector2.ZERO`
- L35 `_margin: MarginContainer`
- L36 `_vbox: VBoxContainer`
- L37 `_header_label: Label`
- L38 `_icons_box: HBoxContainer`
- L39 `_subtitle_label: Label`
- L40 `_body_rtl: RichTextLabel`
- L41 `_footer_sep: ColorRect`
- L42 `_footer_rtl: RichTextLabel`

Public API:
- L167-230 `show_callout(data: Dictionary, anchor_rect: Rect2) -> void`
- L233-235 `hide_callout() -> void`
- L246-247 `get_callout_rect() -> Rect2` — The rect the callout settles on, so a second slab (the chained keyword stack) can dock beside it instead of guessing the same geometry. Not a live `get_global_r…
- L252-253 `is_arrow_on_left() -> bool` — True while the callout sits to the right of its anchor, i.e. its beak is on the left edge and anything chained to it belongs on the right.

Private:
- L45-50 `_init`
- L53-71 `_build_ui`
- L76-93 `_build_header_row`
- L96-104 `_build_subtitle`
- L107-112 `_make_separator`
- L115-130 `_build_body`
- L133-144 `_build_footer`
- L147-155 `_apply_side_margins`
- L158-164 `_sync_wrap_widths`
- L259-274 `_apply_text_contrast`
- L277-280 `_kill_open_tween`
- L283-284 `_panel_alpha`
- L287-305 `_rebuild_category_icons`
- L308-342 `_draw`

Uses: AccessibilityProfile, CardIconCatalog
Used by: GDTest/AccessibilityProfileCoverageTest.gd, GDTest/CombatPreviewAndGlossaryPlaytestTest.gd, GDTest/HudTooltipTest.gd, Scenes/BattleScene/BattleControllerInput.gd, Scenes/BattleScene/BattleHotkeyController.gd, Scenes/HUD/BattleOverlayController.gd
Loads: —

