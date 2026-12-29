<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Core/Gameplay/TooltipProfile.gd` — `class_name TooltipProfile` extends `RefCounted`

`60` lines · [back to the map](../../../CODEBASE_MAP.md)

> The tooltip comfort in force, published as static state so the one overlay that draws a hover slab can honour it without being handed the record. AccessibilityP…

Sections: Public Variables · Public Methods

State:
- L17 `hover_delay_sec: float = TooltipSettings.DEFAULT_DELAY` — How long the pointer rests on a control before its hover slab opens, in seconds. Zero opens at once, which is how the interface shipped before the setting exist…
- L20 `minimal: bool = TooltipSettings.DEFAULT_MINIMAL` — True when non-essential hover hints stay shut. The overlay still opens a tooltip that carries hidden state - a status definition, a recipe, a disabled reason.
- L23 `strip_help_off: bool` — True while the kill switch has turned description-strip routing off, so a settings row opens the board's floating slab again as it shipped.

Public API:
- L29-31 `static apply(settings: TooltipSettings) -> void` — Mirrors a record into the static fields. Called after every apply, so a preview and a saved change look the same to the overlay.
- L35-36 `static set_hover_delay(sec: float) -> void` — Sets the dwell directly, for the callers that hold a number rather than a record.
- L40-41 `static set_minimal(value: bool) -> void` — Sets minimal mode directly.
- L45-46 `static set_strip_help(value: bool) -> void` — Sets the description-strip routing directly.
- L50-51 `static strip_help() -> bool` — True while a settings row's help reads in the description strip instead of a slab.
- L55-58 `static reset() -> void` — Puts the comfort back to what shipped.

Uses: TooltipSettings
Used by: GDTest/HudTooltipOverlayPlaytestTest.gd, GDTest/HudTooltipTest.gd, GDTest/TooltipDisciplineTest.gd, GDTest/TooltipInspectionPlaytestTest.gd, GDTest/TooltipSettingsTest.gd, Scenes/BattleScene/GeneralOptionBinding.gd, Scenes/HUD/BattleOverlayController.gd, Scenes/HUD/HudTooltipOverlay.gd
Loads: —

