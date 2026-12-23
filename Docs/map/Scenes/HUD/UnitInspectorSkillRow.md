<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/UnitInspectorSkillRow.gd` — `class_name UnitInspectorSkillRow` extends `PanelContainer`

`121` lines · [back to the map](../../../CODEBASE_MAP.md)

> One skill of the kit as a hairline-separated row rather than a box inside a box. The parity badge opens the row in the word and ink the hand already taught, the…

Sections: Constants · Public Variables · Private Variables · Public Methods · Private Methods

Constants:
- L14 `TITLE_FONT_SIZE: int = 12`
- L15 `BODY_FONT_SIZE: int = 13`
- L16 `MUTED_FONT_SIZE: int = 12`

State:
- L21 `slot: String = ""` — The slot the row draws, in the shipped kit order.
- L22 `body: RichTextLabel`
- L23 `bonus: RichTextLabel`
- L25 `texts: Array[RichTextLabel] = []` — Every prose label the row carries, so its owner repaints or links them in one pass.
- L29 `_column: VBoxContainer`
- L30 `_title_row: HBoxContainer`

Public API:
- L36-45 `setup(p_slot: String, intended: bool, last: bool) -> void` — Lays the row down: its own chrome, the title line and the column the prose lands in.
- L49-50 `add_parity(text: String, ink: Color) -> void` — The parity badge, drawn before the title so the rule reads first.
- L53-58 `add_title(text: String, ink: Color) -> void`
- L62-63 `add_badge(text: String, pill_name: String, label_name: String, ink: Color) -> void` — A badge on the right of the title line - this turn's skill, or a charged Ultimate.
- L66-72 `add_subtitle(text: String) -> void`
- L75-81 `add_body(bbcode: String, width: float, color: Color) -> void`
- L84-90 `add_bonus(bbcode: String, width: float) -> void`

Private:
- L95-105 `_pill`
- L108-120 `_rich`

Uses: UnitInspectorChrome
Used by: Scenes/HUD/UnitInspectorPanel.gd
Loads: —

