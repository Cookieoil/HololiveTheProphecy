<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/SkillTooltipPopup.gd` — `class_name SkillTooltipPopup` extends `Control`

`279` lines · [back to the map](../../../CODEBASE_MAP.md)

> extends Control, 13 function(s)

Constants:
- L4 `CARD_WIDTH: float = 310.0`
- L5 `MIN_CARD_HEIGHT: float = 88.0`
- L6 `ARROW_SIZE: float = 11.0`
- L7 `PAD_X: int = 14`
- L8 `PAD_Y: int = 11`
- L9 `SCREEN_MARGIN: float = 12.0`
- L11 `SHOW_CATEGORY_ICONS: bool = false` — Temporary toggle: category icon row in the tooltip header.

State:
- L13 `icon_catalog: CardIconCatalog`
- L15 `_accent_color: Color = Color(0.49, 0.83, 0.99)`
- L16 `_arrow_on_left: bool = true`
- L17 `_arrow_local_y: float = 40.0`
- L18 `_open_tween: Tween`
- L20 `_margin: MarginContainer`
- L21 `_vbox: VBoxContainer`
- L22 `_header_label: Label`
- L23 `_icons_box: HBoxContainer`
- L24 `_subtitle_label: Label`
- L25 `_body_rtl: RichTextLabel`
- L26 `_footer_sep: ColorRect`
- L27 `_footer_rtl: RichTextLabel`

Public API:
- L152-214 `show_callout(data: Dictionary, anchor_rect: Rect2) -> void`
- L217-220 `hide_callout() -> void`

Private:
- L30-35 `_init`
- L38-56 `_build_ui`
- L61-78 `_build_header_row`
- L81-89 `_build_subtitle`
- L92-97 `_make_separator`
- L100-115 `_build_body`
- L118-129 `_build_footer`
- L132-140 `_apply_side_margins`
- L143-149 `_sync_wrap_widths`
- L223-241 `_rebuild_category_icons`
- L244-278 `_draw`

Uses: CardIconCatalog
Used by: GDTest/HudTooltipTest.gd, Scenes/BattleScene/BattleControllerInput.gd, Scenes/BattleScene/BattleHotkeyController.gd, Scenes/HUD/BattleOverlayController.gd
Loads: —

