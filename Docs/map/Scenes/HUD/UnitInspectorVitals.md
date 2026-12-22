<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/UnitInspectorVitals.gd` — `class_name UnitInspectorVitals` extends `VBoxContainer`

`176` lines · [back to the map](../../../CODEBASE_MAP.md)

> The HP / Shield / Moxie block of the docked unit frame. One filled HP bar with the numbers drawn over it, the shield count beside the bar and the Moxie pips und…

Sections: Constants · Public Variables · Lifecycle Methods · Public Methods · Private Methods
- L28 `class HpBar extends ` (members are not indexed)
- L61 `class MoxiePips extends ` (members are not indexed)

Constants:
- L13 `ROW_SEPARATION: int = 6`
- L14 `HP_BAR_HEIGHT: float = 22.0`
- L15 `PIP_HEIGHT: float = 8.0`
- L16 `BODY_FONT_SIZE: int = 13`
- L17 `MUTED_FONT_SIZE: int = 12`
- L19 `KEY_STAT_HP: String = "ui.unit_inspector.stat.hp"`
- L20 `SOURCE_STAT_HP: String = "HP"`
- L21 `KEY_SHIELD: String = "ui.keyword.shield.title"`
- L22 `SOURCE_SHIELD: String = "Shield"`
- L23 `KEY_MOXIE: String = "ui.keyword.moxie.title"`
- L24 `SOURCE_MOXIE: String = "Moxie"`

State:
- L87 `hp_bar: HpBar`
- L88 `hp_value: Label`
- L89 `shield_label: Label`
- L90 `pips: MoxiePips`
- L91 `moxie_value: Label`

Public API:
- L105-117 `show_unit(unit: Unit) -> void` — Draws `unit`'s HP, shield and Moxie, and blanks every rail for a null unit.

Private:
- L96-99 `_init`
- L122-170 `_build`
- L173-174 `_copy`

Uses: TranslationLoader, Unit, UnitInspectorChrome
Used by: Scenes/HUD/UnitInspectorPanel.gd
Loads: —

