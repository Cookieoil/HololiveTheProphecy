<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/HudTooltipOverlay.gd` — `class_name HudTooltipOverlay` extends `Control`

`140` lines · [back to the map](../../../CODEBASE_MAP.md)

> Draws the top bar's hover tooltips on the board's own canvas instead of inside the engine's embedded tooltip popup. `Viewport::_gui_show_tooltip()` puts a toolt…

Sections: Constants · Private Variables · Lifecycle Methods · Public Methods · Private Methods · Signal Handlers

Constants:
- L22 `SLAB_NAME: String = "HudTooltipSlab"` — Node name the slab is given, so tooling can find it without knowing the child order.
- L26 `THEME_TYPE: String = "TooltipPanel"` — Theme type and item the project theme (Scenes/HUD/HudTooltipTheme.tres) paints the slab with. It is the same entry the engine's tooltip popup asked for, so the…
- L27 `THEME_ITEM: String = "panel"`
- L29 `ANCHOR_GAP: float = 6.0` — Space between the widget and the slab, in canvas pixels.
- L32 `SCREEN_MARGIN: float = 8.0` — The slab is kept this far inside the window's edge, so a tooltip on a corner widget is never half off the screen.

State:
- L37 `_slab: PanelContainer`
- L38 `_anchor: Control`

Public API:
- L56-68 `show_for(anchor: Control) -> void` — Opens the slab for `anchor`'s `tooltip_text`, below the widget and clamped inside the window. An anchor that is gone, hidden or carries no payload closes the sl…
- L74-77 `hide_tooltip() -> void` — Closes the slab. Its content is left in place and replaced on the next request, so a hover that ends with the scene being torn down (a wave rebuild, the battle…
- L81-82 `is_open() -> bool` — Whether a tooltip is on screen right now.
- L86-87 `current_anchor() -> Control` — The widget the open tooltip belongs to, or null when nothing is open.
- L91-92 `slab() -> PanelContainer` — The slab itself, so a test or the playtest runner can read what a hover produced.

Private:
- L43-48 `_ready`
- L97-105 `_build_slab`
- L108-113 `_clear_content`
- L118-127 `_place_near`
- L132-133 `_on_tooltip_requested`
- L136-138 `_on_tooltip_dismissed`

Uses: HudTooltip
Used by: GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/HudTooltipTest.gd, Tools/PlaytestRunner.gd
Loads: —

