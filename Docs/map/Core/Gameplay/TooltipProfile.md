<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Gameplay/TooltipProfile.gd` — `class_name TooltipProfile` extends `RefCounted`

`46` lines · [back to the map](../../../CODEBASE_MAP.md)

> The tooltip comfort in force, published as static state so the one overlay that draws a hover slab can honour it without being handed the record. AccessibilityP…

Sections: Public Variables · Public Methods

State:
- L17 `hover_delay_sec: float = TooltipSettings.DEFAULT_DELAY` — How long the pointer rests on a control before its hover slab opens, in seconds. Zero opens at once, which is how the interface shipped before the setting exist…
- L20 `minimal: bool = TooltipSettings.DEFAULT_MINIMAL` — True when non-essential hover hints stay shut. The overlay still opens a tooltip that carries hidden state - a status definition, a recipe, a disabled reason.

Public API:
- L26-28 `static apply(settings: TooltipSettings) -> void` — Mirrors a record into the static fields. Called after every apply, so a preview and a saved change look the same to the overlay.
- L32-33 `static set_hover_delay(sec: float) -> void` — Sets the dwell directly, for the callers that hold a number rather than a record.
- L37-38 `static set_minimal(value: bool) -> void` — Sets minimal mode directly.
- L42-44 `static reset() -> void` — Puts the comfort back to what shipped.

Uses: TooltipSettings
Used by: GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/HudTooltipTest.gd, GDTest/TooltipDisciplineTest.gd, GDTest/TooltipInspectionPlaytestTest.gd, GDTest/TooltipSettingsTest.gd, Scenes/BattleScene/GeneralOptionBinding.gd, Scenes/HUD/BattleOverlayController.gd, Scenes/HUD/HudTooltipOverlay.gd
Loads: —

