<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/UnitInspectorChrome.gd` — `class_name UnitInspectorChrome` extends `RefCounted`

`163` lines · [back to the map](../../../CODEBASE_MAP.md)

> The flat chrome the docked unit frame draws: the panel box, a skill card, a stat chip, the close button, the divider, and the palette they all share. Self-conta…

Sections: Constants · Public Methods

Constants:
- L12 `PADDING: int = 14`
- L13 `CORNER_RADIUS: int = 0`
- L14 `BORDER_WIDTH: int = 2`
- L15 `FACTION_RULE_WIDTH: int = 4`
- L16 `CLOSE_BUTTON_SIZE: Vector2 = Vector2(24.0, 24.0)`
- L18 `PANEL_BG: Color = Color(0.07, 0.08, 0.11, 1.0)`
- L19 `TITLE_COLOR: Color = Color(0.55, 0.86, 1.0)`
- L20 `SECTION_COLOR: Color = Color(0.62, 0.72, 0.85)`
- L21 `READOUT_COLOR: Color = Color(0.80, 0.85, 0.93)`
- L22 `MUTED_COLOR: Color = Color(0.60, 0.66, 0.76)`
- L23 `DIVIDER_COLOR: Color = Color(1.0, 1.0, 1.0, 0.10)`
- L24 `CARD_BG: Color = Color(0.10, 0.12, 0.16, 1.0)`
- L25 `CHIP_BG: Color = Color(0.13, 0.16, 0.21, 1.0)`
- L27 `ALLY_INK: Color = Color(0.43, 0.91, 0.72)` — The row's own ink: the emerald an ally wears and the coral an enemy does.
- L28 `ENEMY_INK: Color = Color(0.98, 0.55, 0.52)`
- L29 `THIS_TURN_INK: Color = Color(1.0, 0.78, 0.36)`
- L32 `MOXIE_INK: Color = Color(0.78, 0.49, 1.0)` — The gauge inks the battlefield already taught: Moxie is purple, Shield is blue, health is green for the squad and red for the wave.
- L33 `SHIELD_INK: Color = Color(0.52, 0.76, 1.0)`
- L34 `HP_ALLY_INK: Color = Color(0.30, 0.78, 0.42)`
- L35 `HP_ENEMY_INK: Color = Color(0.80, 0.32, 0.30)`
- L36 `HP_LOW_INK: Color = Color(0.86, 0.36, 0.30)`

Public API:
- L42-43 `static faction_ink(ally: bool) -> Color` — The faction ink, so the frame never answers "ally or enemy" by text alone.
- L48-58 `static panel_box(ally: bool) -> StyleBoxFlat` — The frame itself: one flat opaque surface, an accent border in the faction ink, and the border lifted in weight for a high-contrast reader.
- L63-74 `static card_box(ally: bool, intended: bool) -> StyleBoxFlat` — One skill of the kit: an inset card with a neutral hairline and a faction-ink rule down its left edge, or the amber of a rolled intent when this is the skill th…
- L78-84 `static card_rule(ally: bool, intended: bool) -> ColorRect` — The 3 px rule the card wears, in the frame's faction ink or the intent's amber.
- L88-98 `static chip_box(ink: Color) -> StyleBoxFlat` — A small readout pill - the shield count, a status badge - in the ink its number owns.
- L102-117 `static style_close_button(button: Button) -> void` — The close button: no default engine chrome, an inline glyph that only lights on hover.
- L122-128 `static portrait_box(ally: bool) -> StyleBoxFlat` — The portrait well: a dark slab ringed in the faction's ink, so the same face wears the same frame on either row and the ink alone tells a beginner whose kit the…
- L133-139 `static divider() -> ColorRect` — A one-pixel hairline rule, ignored by the mouse so it never swallows a click meant for the row it separates.
- L144-149 `static label(font_size: int, color: Color) -> Label` — A bare label the caller sizes and tints, never the theme, so a caption matches the card it sits in rather than the global default.
- L154-161 `static portrait_of(unit: Unit, portraits: Dictionary[Unit, Texture2D]) -> Texture2D` — A unit's portrait, from the board extractor first and its own data second, so a row tile and the frame header always draw the same face for the same unit.

Uses: Unit, UnitUI
Used by: Scenes/HUD/UnitInspectorPanel.gd, Scenes/HUD/UnitInspectorVitals.gd
Loads: —

