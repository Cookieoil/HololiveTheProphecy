<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/UnitInspectorChrome.gd` — `class_name UnitInspectorChrome` extends `RefCounted`

`148` lines · [back to the map](../../../CODEBASE_MAP.md)

> The flat chrome the docked unit frame and its parts draw: the panel box, the chip and portrait-tile states, the divider, and the palette they all share. Self-co…

Sections: Constants · Public Methods

Constants:
- L11 `PADDING: int = 14`
- L12 `CORNER_RADIUS: int = 0`
- L13 `BORDER_WIDTH: int = 2`
- L15 `PANEL_BG: Color = Color(0.07, 0.08, 0.11, 0.97)`
- L16 `PANEL_BORDER: Color = Color(0.45, 0.78, 0.95, 0.5)`
- L17 `TITLE_COLOR: Color = Color(0.55, 0.86, 1.0)`
- L18 `SECTION_COLOR: Color = Color(0.62, 0.72, 0.85)`
- L19 `READOUT_COLOR: Color = Color(0.80, 0.85, 0.93)`
- L20 `ACCENT: Color = Color(0.34, 0.62, 0.80, 0.9)`
- L21 `DIVIDER_COLOR: Color = Color(1.0, 1.0, 1.0, 0.10)`
- L22 `TILE_BORDER_IDLE: Color = Color(1.0, 1.0, 1.0, 0.16)`
- L23 `TILE_BG_IDLE: Color = Color(0.06, 0.07, 0.09, 1.0)`
- L24 `CHIP_BG_ACTIVE: Color = Color(0.13, 0.19, 0.26, 1.0)`
- L25 `CHIP_BG_HOVER: Color = Color(0.12, 0.16, 0.22, 1.0)`
- L26 `CHIP_BG_IDLE: Color = Color(0.0, 0.0, 0.0, 0.0)`
- L28 `ALLY_INK: Color = Color(0.43, 0.91, 0.72)` — The row's own ink: the emerald an ally buff wears and the coral an enemy debuff does.
- L29 `ENEMY_INK: Color = Color(0.98, 0.55, 0.52)`
- L30 `THIS_TURN_INK: Color = Color(1.0, 0.78, 0.36)`

Public API:
- L37-49 `static panel_box() -> StyleBoxFlat` — The frame itself: one flat surface, an accent border, and fully opaque for a high-contrast reader so the board behind it cannot tint the prose.
- L54-66 `static chip_box(lit: bool, hovered: bool) -> StyleBoxFlat` — A skill chip or a side tab: transparent until chosen, then the section fill under an accent rule, so the open one reads as joined to the prose beneath it.
- L69-81 `static style_chip(button: Button, lit: bool) -> void`
- L86-99 `static tile_box(lit: bool, hovered: bool) -> StyleBoxFlat` — A roster portrait tile: the portrait is the label, so the chosen one wears the frame instead of a fill - the same accent the orb and the health rail use for "th…
- L102-108 `static style_tile(button: Button, lit: bool) -> void`
- L111-117 `static portrait_box() -> StyleBoxFlat`
- L120-126 `static divider() -> ColorRect`
- L129-134 `static label(font_size: int, color: Color) -> Label`
- L139-146 `static portrait_of(unit: Unit, portraits: Dictionary[Unit, Texture2D]) -> Texture2D` — A unit's portrait, from the board extractor first and its own data second, so a row tile and the frame header always draw the same face for the same unit.

Uses: AccessibilityProfile, Unit, UnitUI
Used by: Scenes/HUD/UnitInspectorPanel.gd, Scenes/HUD/UnitInspectorRoster.gd, Scenes/HUD/UnitInspectorVitals.gd
Loads: —

