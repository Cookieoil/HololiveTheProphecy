<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/UnitInspectorVitals.gd` — `class_name UnitInspectorVitals` extends `VBoxContainer`

`303` lines · [back to the map](../../../CODEBASE_MAP.md)

> The HP / Shield / Moxie block of the unit frame. One slim HP rail with the numbers drawn over it, the Shield count beside it and the Moxie rail underneath: the…

Sections: Constants · Public Variables · Private Variables · Lifecycle Methods · Public Methods · Private Methods
- L47 `class HpBar extends ` (members are not indexed)
- L74 `class MoxieRail extends ` (members are not indexed)

Constants:
- L14 `ROW_SEPARATION: int = 3`
- L15 `HP_BAR_HEIGHT: float = 16.0`
- L16 `MOXIE_RAIL_HEIGHT: float = 6.0`
- L17 `CAPTION_FONT_SIZE: int = 11`
- L18 `MUTED_FONT_SIZE: int = 12`
- L19 `SHIELD_FONT_SIZE: int = 12`
- L20 `SHIELD_ICON_SIZE: float = 14.0`
- L22 `MOXIE_TICKS: int = 5` — Five quintile marks, so a 20 Moxie gauge reads as five steps instead of twenty hairlines.
- L26 `CAPTION_WIDTH: float = 38.0` — Both captions claim one column and both start on its left pixel, so `HP` and `Moxie` sit on the same axis as the unit's name above them while the two rails stil…
- L31 `SLOT_WIDTH: float = 44.0` — Both readouts end in one slot, so the rails also stop on the same pixel column whether or not a Shield chip is on screen - a bar that resizes under a hit is a b…
- L32 `KEY_HP: String = "ui.unit_inspector.stat.hp"`
- L33 `SOURCE_HP: String = "HP"`
- L34 `KEY_MOXIE: String = "ui.unit_inspector.stat.moxie"`
- L35 `SOURCE_MOXIE: String = "Moxie"`
- L36 `KEY_SHIELD: String = "ui.unit_inspector.stat.shield"`
- L37 `SOURCE_SHIELD: String = "Shield"`
- L38 `KEY_HP_BODY: String = "ui.unit_inspector.stat.hp_body"`
- L39 `SOURCE_HP_BODY: String = "Unit health. Defeated at 0."`
- L40 `KEY_SHIELD_BODY: String = "ui.unit_inspector.stat.shield_body"`
- L41 `SOURCE_SHIELD_BODY: String = "Absorbs damage before HP."`
- L42 `KEY_MOXIE_BODY: String = "ui.unit_inspector.stat.moxie_body"`
- L43 `SOURCE_MOXIE_BODY: String = "Charges the Ultimate. Full at max."`

State:
- L104 `hp_bar: HpBar`
- L105 `hp_value: Label`
- L106 `shield_chip: PanelContainer`
- L107 `shield_value: Label`
- L108 `shield_icon: TextureRect`
- L109 `moxie_rail: MoxieRail`
- L110 `moxie_value: Label`
- L112 `captions: Array[Label] = []` — The `HP` / `Moxie` words, so a proof can read the label a beginner reads.
- L117 `_tooltip_catalog: TooltipIconCatalog`

Public API:
- L132-135 `set_icon_catalog(catalog: TooltipIconCatalog) -> void` — Hands the block the catalog its Shield glyph resolves through, so the readout and the prose that names Shield draw the same picture.
- L139-156 `show_unit(unit: Unit) -> void` — Draws `unit`'s HP, shield and Moxie, and blanks every rail for a null unit.
- L161-165 `refresh_accessibility() -> void` — Repaints the captions from the accessibility profile, so a low-vision reader gets the same bright ink as the prose beside them instead of a muted label.

Private:
- L122-125 `_init`
- L170-172 `_build`
- L175-183 `_build_hp_row`
- L186-202 `_build_hp_bar`
- L205-213 `_build_shield_slot`
- L216-248 `_build_shield_chip`
- L251-276 `_build_moxie_row`
- L280-290 `_caption`
- L294-297 `_hint`
- L300-301 `_copy`

Uses: AccessibilityProfile, HudTooltipOverlay, TooltipIconCatalog, TranslationLoader, Unit, UnitInspectorChrome
Used by: GDTest/UnitInspectorPlaytestTest.gd, GDTest/UnitInspectorStyleTest.gd, Scenes/HUD/UnitInspectorPanel.gd
Loads: —

