<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/UnitInspectorVitals.gd` — `class_name UnitInspectorVitals` extends `VBoxContainer`

`299` lines · [back to the map](../../../CODEBASE_MAP.md)

> The HP / Shield / Moxie block of the unit frame. One slim HP rail with the numbers drawn over it, the Shield count beside it and the Moxie rail underneath: the…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods
- L44 `class HpBar extends ` (members are not indexed)
- L71 `class MoxieRail extends ` (members are not indexed)

Constants:
- L14 `ROW_SEPARATION: int = 3`
- L15 `HP_BAR_HEIGHT: float = 16.0`
- L16 `MOXIE_RAIL_HEIGHT: float = 6.0`
- L17 `CAPTION_FONT_SIZE: int = 11`
- L18 `MUTED_FONT_SIZE: int = 12`
- L19 `SHIELD_FONT_SIZE: int = 12`
- L20 `SHIELD_ICON_SIZE: float = 14.0`
- L22 `MOXIE_TICKS: int = 5` — Five quintile marks, so a 20 Moxie gauge reads as five steps instead of twenty hairlines.
- L25 `CAPTION_WIDTH: float = 36.0` — Both captions claim one column, so the two rails start on the same pixel column, and both are right-aligned so the word sits against its rail instead of leaving…
- L28 `SLOT_WIDTH: float = 54.0` — Both readouts end in one slot, so the rails also stop on the same pixel column whether or not a Shield chip is on screen - a bar that resizes under a hit is a b…
- L29 `KEY_HP: String = "ui.unit_inspector.stat.hp"`
- L30 `SOURCE_HP: String = "HP"`
- L31 `KEY_MOXIE: String = "ui.unit_inspector.stat.moxie"`
- L32 `SOURCE_MOXIE: String = "Moxie"`
- L33 `KEY_SHIELD: String = "ui.unit_inspector.stat.shield"`
- L34 `SOURCE_SHIELD: String = "Shield"`
- L35 `KEY_HP_BODY: String = "ui.unit_inspector.stat.hp_body"`
- L36 `SOURCE_HP_BODY: String = "Unit health. Defeated at 0."`
- L37 `KEY_SHIELD_BODY: String = "ui.unit_inspector.stat.shield_body"`
- L38 `SOURCE_SHIELD_BODY: String = "Absorbs damage before HP."`
- L39 `KEY_MOXIE_BODY: String = "ui.unit_inspector.stat.moxie_body"`
- L40 `SOURCE_MOXIE_BODY: String = "Charges the Ultimate. Full at max."`

State:
- L101 `hp_bar: HpBar`
- L102 `hp_value: Label`
- L103 `shield_chip: PanelContainer`
- L104 `shield_value: Label`
- L105 `shield_icon: TextureRect`
- L106 `moxie_rail: MoxieRail`
- L107 `moxie_value: Label`
- L109 `captions: Array[Label] = []` — The `HP` / `Moxie` words, so a proof can read the label a beginner reads.
- L114 `_tooltip_catalog: TooltipIconCatalog`

Public API:
- L129-132 `set_icon_catalog(catalog: TooltipIconCatalog) -> void` — Hands the block the catalog its Shield glyph resolves through, so the readout and the prose that names Shield draw the same picture.
- L136-153 `show_unit(unit: Unit) -> void` — Draws `unit`'s HP, shield and Moxie, and blanks every rail for a null unit.
- L158-162 `refresh_accessibility() -> void` — Repaints the captions from the accessibility profile, so a low-vision reader gets the same bright ink as the prose beside them instead of a muted label.

Private:
- L119-122 `_init`
- L167-169 `_build`
- L172-181 `_build_hp_row`
- L184-200 `_build_hp_bar`
- L203-211 `_build_shield_slot`
- L214-245 `_build_shield_chip`
- L248-272 `_build_moxie_row`
- L276-286 `_caption`
- L290-293 `_hint`
- L296-297 `_copy`

Uses: AccessibilityProfile, TooltipIconCatalog, TranslationLoader, Unit, UnitInspectorChrome
Used by: GDTest/UnitInspectorPlaytestTest.gd, Scenes/HUD/UnitInspectorPanel.gd
Loads: —

