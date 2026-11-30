<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/HudTooltipOverlay.gd` — `class_name HudTooltipOverlay` extends `Control`

`203` lines · [back to the map](../../../CODEBASE_MAP.md)

> Draws every hover tooltip in the game on the board's own canvas instead of inside the engine's embedded tooltip popup. `Viewport::_gui_show_tooltip()` puts a to…

Sections: Constants · Private Variables · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L34 `SLAB_NAME: String = "HudTooltipSlab"` — Node name the slab is given, so tooling can find it without knowing the child order.
- L39 `ENGINE_TOOLTIP_DELAY_SEC: float = 3600.0` — How long the engine waits before building its own tooltip popup, in seconds. Long enough that it never fires inside a session: this slab *is* the tooltip, and a…
- L43 `THEME_TYPE: String = "TooltipPanel"` — Theme type and item the project theme (Scenes/HUD/HudTooltipTheme.tres) paints the slab with. It is the same entry the engine's tooltip popup asked for, so the…
- L44 `THEME_ITEM: String = "panel"`
- L46 `ANCHOR_GAP: float = 6.0` — Space between the widget and the slab, in canvas pixels.
- L49 `SCREEN_MARGIN: float = 8.0` — The slab is kept this far inside the window's edge, so a tooltip on a corner widget is never half off the screen.

State:
- L54 `_slab: PanelContainer`
- L55 `_anchor: Control`
- L58 `_payload: String = ""`
- L61 `_button_held: bool = false`
- L64 `_pointer: Vector2 = Vector2.ZERO`

Public API:
- L111-128 `show_for(anchor: Control) -> void` — Opens the slab for `anchor`'s `tooltip_text`, below the widget and clamped inside the window. An anchor that is gone, hidden or carries no payload closes the sl…
- L134-138 `hide_tooltip() -> void` — Closes the slab. Its content is left in place and replaced on the next request, so a hover that ends with the scene being torn down (a wave rebuild, the battle…
- L142-143 `is_open() -> bool` — Whether a tooltip is on screen right now.
- L147-148 `current_anchor() -> Control` — The widget the open tooltip belongs to, or null when nothing is open.
- L152-153 `slab() -> PanelContainer` — The slab itself, so a test or the playtest runner can read what a hover produced.

Private:
- L69-72 `_ready`
- L75-91 `_input`
- L96-103 `_process`
- L158-166 `_build_slab`
- L169-174 `_clear_content`
- L179-185 `_resolve_hovered`
- L192-201 `_place_near`

Uses: HudTooltip
Used by: GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/HudTooltipTest.gd, Tools/PlaytestRunner.gd
Loads: —

