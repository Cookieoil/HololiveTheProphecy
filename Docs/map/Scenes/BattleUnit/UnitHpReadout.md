<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleUnit/UnitHpReadout.gd` — `class_name UnitHpReadout` extends `RefCounted`

`98` lines · [back to the map](../../../CODEBASE_MAP.md)

> Owns the numeric HP / shield line above one `UnitUI`'s bar: the `current/max` reading and the `+N` shield beside it. The reading sits *above* the rail instead o…

Sections: Constants · Private Variables · Public Methods · Private Methods

Constants:
- L12 `FONT_SIZE: int = 12`
- L15 `SHIELD_COLOR: Color = Color(0.90, 0.96, 1.0, 1.0)` — SYNC: the bar's silver-white shield cap (UnitHealthBar.SHIELD_FILL), so the reading and the segment it reports read as one substance.
- L16 `HP_COLOR: Color = Color(0.98, 0.99, 1.0, 1.0)`
- L18 `HP_CONTRAST: Color = Color(1.0, 1.0, 1.0, 1.0)` — The same two for a low-vision player: pure ink and a thicker dark outline.
- L19 `SHIELD_CONTRAST: Color = Color(1.0, 1.0, 1.0, 1.0)`
- L20 `OUTLINE_COLOR: Color = Color(0.0, 0.0, 0.0, 0.92)`
- L22 `OUTLINE_SIZE: int = 2` — The outline is drawn outside the glyph, so 12px ink + 2px each side has to fit the row height.
- L23 `OUTLINE_SIZE_CONTRAST: int = 3`
- L26 `SHADOW_COLOR: Color = Color(0.0, 0.0, 0.0, 0.55)` — The reading floats over the stage art, so a 1px shadow under the outline keeps it crisp on a pale sky as well as on the dark town.
- L27 `SHADOW_OFFSET: int = 1`

State:
- L31 `_row: Control`
- L32 `_hp_label: Label`
- L33 `_shield_label: Label`
- L34 `_last_hp: int = -1`
- L35 `_last_max: int = -1`
- L36 `_last_shield: int = -1`

Public API:
- L42-49 `bind(row: Control, hp_label: Label, shield_label: Label) -> void` — Hands the readout the row it shows and the labels it writes into. Called from `UnitUI._ready()`, once the scene is in the tree.
- L56-72 `refresh(hp: int, max_hp: int, shield: int, visible_now: bool) -> void` — Repaints the readout from the values the bar reports: `hp` and `shield` are the model totals behind the rail, so a number is exact on the impact frame while the…
- L77-83 `refresh_accessibility() -> void` — Repaints the ink from the accessibility profile. The options window calls it after an apply, so High-Contrast Text reaches a unit already on screen.

Private:
- L87-96 `_style`

Uses: AccessibilityProfile
Used by: GDTest/UnitHudReadabilityTest.gd, Scenes/BattleUnit/UnitUI.gd
Loads: —

