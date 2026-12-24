<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/UnitInspectorSkillRow.gd` — `class_name UnitInspectorSkillRow` extends `PanelContainer`

`124` lines · [back to the map](../../../CODEBASE_MAP.md)

> One skill of the kit as a hairline-separated row rather than a box inside a box. The parity badge opens the row in the word and ink the hand already taught, the…

Sections: Constants · Public Variables · Private Variables · Public Methods · Private Methods

Constants:
- L14 `TITLE_FONT_SIZE: int = 13`
- L15 `BODY_FONT_SIZE: int = 13`
- L16 `MUTED_FONT_SIZE: int = 12`
- L18 `PILL_FONT_SIZE: int = 11` — The badge type is a step under its row's title, so ODD / EVEN / ULT / Ready read as tags.

State:
- L23 `slot: String = ""` — The slot the row draws, in the shipped kit order.
- L24 `body: RichTextLabel`
- L25 `bonus: RichTextLabel`
- L27 `texts: Array[RichTextLabel] = []` — Every prose label the row carries, so its owner repaints or links them in one pass.
- L31 `_column: VBoxContainer`
- L32 `_title_row: HBoxContainer`

Public API:
- L38-47 `setup(p_slot: String, intended: bool, last: bool) -> void` — Lays the row down: its own chrome, the title line and the column the prose lands in.
- L51-52 `add_parity(text: String, ink: Color) -> void` — The parity badge, drawn before the title so the rule reads first.
- L55-60 `add_title(text: String, ink: Color) -> void`
- L64-65 `add_badge(text: String, pill_name: String, label_name: String, ink: Color) -> void` — A badge on the right of the title line - this turn's skill, or a charged Ultimate.
- L68-74 `add_subtitle(text: String) -> void`
- L77-83 `add_body(bbcode: String, width: float, color: Color) -> void`
- L86-92 `add_bonus(bbcode: String, width: float) -> void`

Private:
- L97-107 `_pill`
- L110-123 `_rich`

Uses: UnitInspectorChrome
Used by: GDTest/UnitInspectorStyleTest.gd, Scenes/HUD/UnitInspectorPanel.gd
Loads: —

