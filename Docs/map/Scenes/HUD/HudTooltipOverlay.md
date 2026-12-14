<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/HudTooltipOverlay.gd` — `class_name HudTooltipOverlay` extends `Control`

`224` lines · [back to the map](../../../CODEBASE_MAP.md)

> Draws every hover tooltip in the game on the board's own canvas instead of inside the engine's embedded tooltip popup. `Viewport::_gui_show_tooltip()` uses a `P…

Sections: Constants · Private Variables · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L19 `SLAB_NAME: String = "HudTooltipSlab"` — Node name the slab is given, so tooling can find it without knowing the child order.
- L24 `ENGINE_TOOLTIP_DELAY_SEC: float = 3600.0` — How long the engine waits before building its own tooltip popup, in seconds. Long enough that it never fires inside a session: this slab *is* the tooltip, and a…
- L28 `THEME_TYPE: String = "TooltipPanel"` — Theme type and item the project theme (Scenes/HUD/HudTooltipTheme.tres) paints the slab with. It is the same entry the engine's tooltip popup asked for, so the…
- L29 `THEME_ITEM: String = "panel"`
- L31 `ANCHOR_GAP: float = 6.0` — Space between the widget and the slab, in canvas pixels.
- L35 `TOOLTIP_BUILDER_META: StringName = &"tooltip_builder"` — Metadata key a control carries to hand the slab a richer payload than its `tooltip_text` string - the recipe card's name-plus-icons header. The value is a `Call…
- L38 `SCREEN_MARGIN: float = 8.0` — The slab is kept this far inside the window's edge, so a tooltip on a corner widget is never half off the screen.

State:
- L43 `_slab: PanelContainer`
- L44 `_anchor: Control`
- L45 `_payload: String = ""`
- L46 `_button_held: bool = false`
- L47 `_suppressed: bool = false`
- L48 `_pointer: Vector2 = Vector2.ZERO`

Public API:
- L91-116 `show_for(anchor: Control) -> void` — Opens the slab for `anchor`'s `tooltip_text`, below the widget and clamped inside the window. An anchor that is gone, hidden or carries no payload closes the sl…
- L120-127 `static builder_of(anchor: Control) -> Callable` — The custom content builder a control carries, or an invalid `Callable` when it has none.
- L133-137 `hide_tooltip() -> void` — Closes the slab. Its content is left in place and replaced on the next request, so a hover that ends with the scene being torn down (a wave rebuild, the battle…
- L143-148 `set_suppressed(suppressed: bool) -> void` — Holds every hover tooltip shut until the caller releases it: a piece in the hand has to travel to its drop without a slab opening over the cells it aims at, and…
- L152-153 `is_suppressed() -> bool` — True while an owner keeps the slab shut, whatever the pointer is over.
- L157-158 `is_open() -> bool` — Whether a tooltip is on screen right now.
- L162-163 `current_anchor() -> Control` — The widget the open tooltip belongs to, or null when nothing is open.
- L167-168 `slab() -> PanelContainer` — The slab itself, so a test or the playtest runner can read what a hover produced.

Private:
- L53-56 `_ready`
- L59-72 `_input`
- L75-82 `_process`
- L173-181 `_build_slab`
- L184-189 `_clear_content`
- L192-200 `_build_custom`
- L204-210 `_resolve_hovered`
- L213-222 `_place_near`

Uses: HudTooltip
Used by: GDTest/EndTurnButtonTest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/HudTooltipTest.gd, GDTest/InventoryWindowPlaytestTest.gd, Scenes/BattleScene/InventoryBinding.gd, Scenes/HUD/InventoryBenchView.gd, Scenes/HUD/InventoryGridCanvas.gd, Scenes/HUD/InventoryPopup.gd, Scenes/HUD/InventoryStashView.gd, Tools/PlaytestRunner.gd, Tools/PlaytestTooltips.gd
Loads: —

