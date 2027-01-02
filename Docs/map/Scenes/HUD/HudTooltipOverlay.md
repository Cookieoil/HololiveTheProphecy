<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/HudTooltipOverlay.gd` — `class_name HudTooltipOverlay` extends `Control`

`373` lines · [back to the map](../../../CODEBASE_MAP.md)

> Draws every hover tooltip in the game on the board's own canvas instead of inside the engine's embedded tooltip popup. `Viewport::_gui_show_tooltip()` uses a `P…

Sections: Constants · Private Variables · Lifecycle Methods · Public Methods · Private Methods

Constants:
- L21 `SLAB_NAME: String = "HudTooltipSlab"` — Node name the slab is given, so tooling can find it without knowing the child order.
- L26 `ENGINE_TOOLTIP_DELAY_SEC: float = 3600.0` — How long the engine waits before building its own tooltip popup, in seconds. Long enough that it never fires inside a session: this slab *is* the tooltip, and a…
- L30 `THEME_TYPE: String = "TooltipPanel"` — Theme type and item the project theme (Scenes/HUD/HudTooltipTheme.tres) paints the slab with. It is the same entry the engine's tooltip popup asked for, so the…
- L31 `THEME_ITEM: String = "panel"`
- L33 `ANCHOR_GAP: float = 6.0` — Space between the widget and the slab, in canvas pixels.
- L37 `TOOLTIP_BUILDER_META: StringName = &"tooltip_builder"` — Metadata key a control carries to hand the slab a richer payload than its `tooltip_text` string - the recipe card's name-plus-icons header. The value is a `Call…
- L40 `SCREEN_MARGIN: float = 8.0` — The slab is kept this far inside the window's edge, so a tooltip on a corner widget is never half off the screen.
- L44 `WARM_HANDOFF_SEC: float = 0.12` — The longest a hand-off between two controls waits. The slab the pointer just left is already open, so sweeping across a row of icons changes its text after this…
- L47 `WARM_GRACE_SEC: float = 0.18` — How long an open slab survives the pointer crossing a gap between two widgets. Without it a one-pixel gutter resets the dwell and the slab flashes on every swee…
- L50 `ESSENTIAL_MAX_DELAY_SEC: float = 0.15` — The longest a tooltip carrying hidden state may wait, whatever delay the player picked. A status definition or a disabled reason is read mid-decision, so Relaxe…
- L53 `FADE_IN_SEC: float = 0.08` — How long the slab takes to arrive. Short enough to feel attached to the pointer, long enough that it does not snap; a reduced-motion player gets it at once.
- L56 `TOOLTIP_ESSENTIAL_META: StringName = &"tooltip_essential"` — Metadata flag: a control whose tooltip carries hidden state (a status definition, a recipe, a disabled reason) opens even when the player asked for minimal tool…
- L59 `TOOLTIP_FOOTER_META: StringName = &"tooltip_footer"` — Metadata flag: the control's help copy is read in the options window's description strip instead of a floating slab, so the overlay leaves it alone.

State:
- L64 `_slab: PanelContainer`
- L65 `_anchor: Control`
- L66 `_payload: String = ""`
- L67 `_button_held: bool = false`
- L68 `_suppressed: bool = false`
- L69 `_pointer: Vector2 = Vector2.ZERO`
- L70 `_candidate: Control`
- L71 `_dwell: float = 0.0`
- L72 `_warm_grace: float = 0.0`
- L73 `_dismissed: Control`
- L74 `_fade: Tween`

Public API:
- L152-183 `show_for(anchor: Control) -> void` — Opens the slab for `anchor`'s `tooltip_text`, below the widget and clamped inside the window. An anchor that is gone, hidden or carries no payload closes the sl…
- L187-194 `static builder_of(anchor: Control) -> Callable` — The custom content builder a control carries, or an invalid `Callable` when it has none.
- L199-204 `static is_essential(anchor: Control) -> bool` — True when a control's tooltip carries hidden state a player cannot read off the screen - a status definition, a recipe, or a disabled reason. Minimal mode keeps…
- L211-215 `static delay_for(anchor: Control) -> float` — The dwell a control's slab must earn: the player's stop, except that a tip carrying hidden state (a definition or a disabled reason, read mid-decision) never wa…
- L221-229 `hide_tooltip() -> void` — Closes the slab. Its content is left in place and replaced on the next request, so a hover that ends with the scene being torn down (a wave rebuild, the battle…
- L235-240 `set_suppressed(suppressed: bool) -> void` — Holds every hover tooltip shut until the caller releases it: a piece in the hand has to travel to its drop without a slab opening over the cells it aims at, and…
- L244-245 `is_suppressed() -> bool` — True while an owner keeps the slab shut, whatever the pointer is over.
- L249-250 `is_open() -> bool` — Whether a tooltip is on screen right now.
- L254-255 `current_anchor() -> Control` — The widget the open tooltip belongs to, or null when nothing is open.
- L259-260 `slab() -> PanelContainer` — The slab itself, so a test or the playtest runner can read what a hover produced.

Private:
- L79-82 `_ready`
- L85-105 `_input`
- L108-143 `_process`
- L265-273 `_build_slab`
- L276-281 `_clear_content`
- L284-292 `_build_custom`
- L296-308 `_fade_in`
- L312-320 `_resolve_hovered`
- L323-334 `_place_near`
- L338-345 `_snap_size`
- L348-359 `_snap_origin`
- L362-371 `_screen_snap`

Uses: AccessibilityProfile, HudTooltip, TooltipProfile
Used by: GDTest/ConvertButtonTest.gd, GDTest/EndTurnButtonTest.gd, GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/HudTooltipTest.gd, GDTest/InventoryModalPlaytestTest.gd, GDTest/InventoryWindowPlaytestTest.gd, GDTest/TooltipDisciplineTest.gd, GDTest/TooltipInspectionPlaytestTest.gd, GDTest/UnitHudPlaytestTest.gd, GDTest/UnitInspectorPlaytestTest.gd, Scenes/BattleScene/InventoryBinding.gd, Scenes/BattleUnit/UnitStatusStrip.gd, Scenes/HUD/InventoryBenchView.gd, Scenes/HUD/InventoryGridCanvas.gd, Scenes/HUD/InventoryPopup.gd, Scenes/HUD/InventoryStashView.gd, Scenes/HUD/SettingsRowChrome.gd, Scenes/HUD/UnitInspectorPanel.gd, Scenes/HUD/UnitInspectorVitals.gd, Tools/PlaytestRunner.gd, Tools/PlaytestTooltips.gd
Loads: —

