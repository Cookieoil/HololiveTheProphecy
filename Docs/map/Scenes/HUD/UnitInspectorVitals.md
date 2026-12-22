<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/UnitInspectorVitals.gd` — `class_name UnitInspectorVitals` extends `VBoxContainer`

`207` lines · [back to the map](../../../CODEBASE_MAP.md)

> The HP / Shield / Moxie block of the docked unit frame. One filled HP bar with the numbers drawn over it, the shield count beside the bar and the Moxie pips und…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods
- L29 `class HpBar extends ` (members are not indexed)
- L66 `class MoxiePips extends ` (members are not indexed)

Constants:
- L14 `ROW_SEPARATION: int = 6`
- L15 `HP_BAR_HEIGHT: float = 22.0`
- L16 `PIP_HEIGHT: float = 8.0`
- L17 `MUTED_FONT_SIZE: int = 12`
- L20 `READOUT_WIDTH: float = 76.0` — The right-hand readout column, shared by the shield pill and the Moxie count so both rows end on the same x.
- L22 `KEY_SHIELD: String = "ui.keyword.shield.title"`
- L23 `SOURCE_SHIELD: String = "Shield"`
- L24 `KEY_MOXIE: String = "ui.keyword.moxie.title"`
- L25 `SOURCE_MOXIE: String = "Moxie"`

State:
- L92 `hp_bar: HpBar`
- L93 `hp_value: Label`
- L94 `shield_chip: PanelContainer`
- L95 `shield_value: Label`
- L96 `pips: MoxiePips`
- L97 `moxie_value: Label`
- L102 `_moxie_caption: Label`

Public API:
- L116-137 `show_unit(unit: Unit) -> void` — Draws `unit`'s HP, shield and Moxie, and blanks every rail for a null unit.

Private:
- L107-110 `_init`
- L142-201 `_build`
- L204-205 `_copy`

Uses: TranslationLoader, Unit, UnitInspectorChrome
Used by: Scenes/HUD/UnitInspectorPanel.gd
Loads: —

