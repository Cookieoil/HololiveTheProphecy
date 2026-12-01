<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Tools/gen_ui_theme.gd` extends `SceneTree`

`148` lines · [back to the map](../../CODEBASE_MAP.md)

> Writes `res://Scenes/HUD/UiTheme.tres`: the project theme, which is the interface's font chain plus the tooltip slab chrome. Usage: godot --headless --path . --…

Sections: Constants · Lifecycle Methods · Private Methods

Constants:
- L16 `THEME_PATH: String = "res://Scenes/HUD/UiTheme.tres"`
- L20 `TOOLTIP_TYPE: StringName = &"TooltipPanel"` — The engine tooltip popup's background entry, which is the slab `HudTooltipOverlay` draws. Its fill, square corners and even padding are the debug palette's chro…
- L21 `TOOLTIP_ITEM: StringName = &"panel"`
- L22 `TOOLTIP_PADDING: float = 10.0`
- L23 `TOOLTIP_BORDER_WIDTH: int = 2`
- L24 `TOOLTIP_BG: Color = Color(0.07, 0.08, 0.11, 0.97)`
- L25 `TOOLTIP_BORDER: Color = Color(0.26, 0.43, 0.53, 1.0)`
- L28 `HEADER_LINES: PackedStringArray = [` — The comment block the saved theme opens with, so a reader who opens the .tres knows it is generated and where the face and the scripts are decided.

Private:
- L41-53 `_initialize`
- L57-67 `_write_header`
- L69-93 `_build_theme`
- L98-106 `_chain_for`
- L111-114 `_system_weight`
- L117-126 `_fallbacks`
- L129-133 `_load_face`
- L136-146 `_tooltip_panel`

Uses: FontFallbackPlan
Used by: —
Loads: res://Scenes/HUD/UiTheme.tres

