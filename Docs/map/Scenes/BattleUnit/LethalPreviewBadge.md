<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/BattleUnit/LethalPreviewBadge.gd` — `class_name LethalPreviewBadge` extends `RefCounted`

`80` lines · [back to the map](../../../CODEBASE_MAP.md)

> The pill a health bar wears while a damage preview is on it. "-7" says what the hit would take, "LETHAL" says it would end the unit, and a trailing "+" says the…

Sections: Constants · Public Methods

Constants:
- L11 `HEIGHT: float = 15.0`
- L12 `PAD_X: float = 5.0`
- L13 `FONT_SIZE: int = 11`
- L14 `OUTLINE_SIZE: int = 3`
- L15 `TOP_GAP: float = 4.0`
- L16 `LETHAL_FILL: Color = Color(0.86, 0.13, 0.16, 0.96)`
- L17 `LETHAL_BORDER: Color = Color(1.0, 0.72, 0.70, 0.95)`
- L18 `DAMAGE_FILL: Color = Color(0.07, 0.08, 0.12, 0.94)`
- L19 `DAMAGE_BORDER: Color = Color(0.95, 0.55, 0.45, 0.92)`
- L20 `INK: Color = Color(1.0, 0.95, 0.95, 1.0)`

Public API:
- L26-32 `static label(row: Dictionary) -> String` — The text the badge draws, or "" when the preview takes nothing.
- L37-57 `static draw(canvas: Control, inner: Rect2, row: Dictionary) -> void` — Draws the pill above `inner`'s right end. The canvas is the bar, so it clips nothing the caller has not already measured.
- L62-67 `static flag_of(row: Dictionary, key: String) -> bool` — True when `row` carries `key` set to true. Variants are narrowed here rather than cast, so a row built by hand in a test can never crash the badge.

Private:
- L70-78 `_int_of`

Uses: TranslationLoader
Used by: GDTest/CombatPreviewAndGlossaryPlaytestTest.gd, GDTest/UnitHealthBarTest.gd, Scenes/BattleUnit/UnitHealthBar.gd, Scenes/HUD/KeywordTooltipStack.gd
Loads: —

