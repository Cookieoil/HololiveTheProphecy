<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/HudTooltipOverlay.gd` — `class_name HudTooltipOverlay` extends `Control`

`237` lines · [back to the map](../../../CODEBASE_MAP.md)

> Draws every hover tooltip in the game on the board's own canvas instead of inside the engine's embedded tooltip popup. `Viewport::_gui_show_tooltip()` puts a to…

Sections: Constants · Private Variables · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L34 `SLAB_NAME: String = "HudTooltipSlab"` — Node name the slab is given, so tooling can find it without knowing the child order.
- L39 `ENGINE_TOOLTIP_DELAY_SEC: float = 3600.0` — How long the engine waits before building its own tooltip popup, in seconds. Long enough that it never fires inside a session: this slab *is* the tooltip, and a…
- L43 `THEME_TYPE: String = "TooltipPanel"` — Theme type and item the project theme (Scenes/HUD/HudTooltipTheme.tres) paints the slab with. It is the same entry the engine's tooltip popup asked for, so the…
- L44 `THEME_ITEM: String = "panel"`
- L46 `ANCHOR_GAP: float = 6.0` — Space between the widget and the slab, in canvas pixels.
- L50 `TOOLTIP_BUILDER_META: StringName = &"tooltip_builder"` — Metadata key a control carries to hand the slab a richer payload than its `tooltip_text` string - the recipe card's name-plus-icons header. The value is a `Call…
- L53 `SCREEN_MARGIN: float = 8.0` — The slab is kept this far inside the window's edge, so a tooltip on a corner widget is never half off the screen.

State:
- L58 `_slab: PanelContainer`
- L59 `_anchor: Control`
- L62 `_payload: String = ""`
- L65 `_button_held: bool = false`
- L68 `_pointer: Vector2 = Vector2.ZERO`

Public API:
- L116-140 `show_for(anchor: Control) -> void` — Opens the slab for `anchor`'s `tooltip_text`, below the widget and clamped inside the window. An anchor that is gone, hidden or carries no payload closes the sl…
- L144-151 `static builder_of(anchor: Control) -> Callable` — The custom content builder a control carries, or an invalid `Callable` when it has none.
- L157-161 `hide_tooltip() -> void` — Closes the slab. Its content is left in place and replaced on the next request, so a hover that ends with the scene being torn down (a wave rebuild, the battle…
- L165-166 `is_open() -> bool` — Whether a tooltip is on screen right now.
- L170-171 `current_anchor() -> Control` — The widget the open tooltip belongs to, or null when nothing is open.
- L175-176 `slab() -> PanelContainer` — The slab itself, so a test or the playtest runner can read what a hover produced.

Private:
- L73-76 `_ready`
- L79-95 `_input`
- L100-107 `_process`
- L181-189 `_build_slab`
- L192-197 `_clear_content`
- L200-208 `_build_custom`
- L213-219 `_resolve_hovered`
- L226-235 `_place_near`

Uses: HudTooltip
Used by: GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/HudTooltipTest.gd, GDTest/InventoryWindowPlaytestTest.gd, Scenes/HUD/InventoryBenchView.gd, Tools/PlaytestRunner.gd, Tools/PlaytestTooltips.gd
Loads: —

