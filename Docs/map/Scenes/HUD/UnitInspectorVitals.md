<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/UnitInspectorVitals.gd` — `class_name UnitInspectorVitals` extends `VBoxContainer`

`209` lines · [back to the map](../../../CODEBASE_MAP.md)

> The HP / Shield / Moxie block of the unit frame. One slim HP rail with the numbers drawn over it, the Shield count beside it and the Moxie rail underneath: the…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods
- L25 `class HpBar extends ` (members are not indexed)
- L52 `class MoxieRail extends ` (members are not indexed)

Constants:
- L14 `ROW_SEPARATION: int = 3`
- L15 `HP_BAR_HEIGHT: float = 16.0`
- L16 `MOXIE_RAIL_HEIGHT: float = 6.0`
- L17 `MUTED_FONT_SIZE: int = 12`
- L18 `SHIELD_FONT_SIZE: int = 12`
- L19 `SHIELD_ICON_SIZE: float = 14.0`
- L21 `MOXIE_TICKS: int = 5` — Five quintile marks, so a 20 Moxie gauge reads as five steps instead of twenty hairlines.

State:
- L82 `hp_bar: HpBar`
- L83 `hp_value: Label`
- L84 `shield_chip: PanelContainer`
- L85 `shield_value: Label`
- L86 `shield_icon: TextureRect`
- L87 `moxie_rail: MoxieRail`
- L88 `moxie_value: Label`
- L93 `_tooltip_catalog: TooltipIconCatalog`

Public API:
- L108-111 `set_icon_catalog(catalog: TooltipIconCatalog) -> void` — Hands the block the catalog its Shield glyph resolves through, so the readout and the prose that names Shield draw the same picture.
- L115-132 `show_unit(unit: Unit) -> void` — Draws `unit`'s HP, shield and Moxie, and blanks every rail for a null unit.

Private:
- L98-101 `_init`
- L137-207 `_build`

Uses: TooltipIconCatalog, Unit, UnitInspectorChrome
Used by: Scenes/HUD/UnitInspectorPanel.gd
Loads: —

