<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/UnitInspectorChrome.gd` — `class_name UnitInspectorChrome` extends `RefCounted`

`204` lines · [back to the map](../../../CODEBASE_MAP.md)

> The flat chrome the unit frame draws: the rounded panel, its faction accent, one skill row, the parity pill, the chip, the close button and the palette they sha…

Sections: Constants · Public Methods

Constants:
- L13 `PADDING: int = 16`
- L14 `CORNER_RADIUS: int = 6`
- L15 `BORDER_WIDTH: int = 1`
- L16 `ACCENT_HEIGHT: float = 3.0`
- L17 `CLOSE_BUTTON_SIZE: Vector2 = Vector2(26.0, 26.0)`
- L18 `ROW_CORNER_RADIUS: int = 4`
- L19 `PILL_RADIUS: int = 3`
- L20 `ROW_PAD_X: float = 8.0`
- L21 `ROW_PAD_TOP: float = 7.0`
- L22 `ROW_PAD_BOTTOM: float = 8.0`
- L25 `PANEL_BG: Color = Color(0.078, 0.072, 0.102, 0.97)` — A plum-slate surface, the sky's own shadow tone rather than a blue-grey console slab.
- L26 `PANEL_RIM: Color = Color(1.0, 1.0, 1.0, 0.13)`
- L27 `PANEL_SHADOW: Color = Color(0.0, 0.0, 0.0, 0.42)`
- L28 `TITLE_COLOR: Color = Color(0.96, 0.97, 1.0)`
- L29 `SECTION_COLOR: Color = Color(0.66, 0.74, 0.88)`
- L30 `READOUT_COLOR: Color = Color(0.86, 0.90, 0.97)`
- L31 `MUTED_COLOR: Color = Color(0.62, 0.68, 0.79)`
- L32 `DIVIDER_COLOR: Color = Color(1.0, 1.0, 1.0, 0.07)`
- L33 `CHIP_BG: Color = Color(1.0, 1.0, 1.0, 0.05)`
- L35 `ALLY_INK: Color = Color(0.43, 0.91, 0.72)` — The row's own ink: the emerald an ally wears and the coral an enemy does.
- L36 `ENEMY_INK: Color = Color(0.98, 0.55, 0.52)`
- L37 `THIS_TURN_INK: Color = Color(1.0, 0.78, 0.36)`
- L40 `MOXIE_INK: Color = Color(0.78, 0.49, 1.0)` — The gauge inks the battlefield already taught: Moxie is purple, Shield is blue, health is green for the squad and red for the wave.
- L41 `SHIELD_INK: Color = Color(0.52, 0.76, 1.0)`
- L42 `HP_ALLY_INK: Color = Color(0.30, 0.78, 0.42)`
- L43 `HP_ENEMY_INK: Color = Color(0.80, 0.32, 0.30)`
- L44 `HP_LOW_INK: Color = Color(0.86, 0.36, 0.30)`
- L46 `ULTIMATE_INK: Color = Color(0.84, 0.72, 1.0)` — The Ultimate wears the Moxie gauge's violet, the ink that charged it.

Public API:
- L52-53 `static faction_ink(ally: bool) -> Color` — The faction ink, so the frame never answers "ally or enemy" by text alone.
- L59-72 `static panel_box() -> StyleBoxFlat` — The frame itself: one rounded surface with a hairline rim and a soft drop shadow, so it reads as a slab lifted off the town instead of a panel pasted onto it. T…
- L77-83 `static accent_bar(ally: bool) -> StyleBoxFlat` — The one faction accent: a 3 px bar along the frame's top edge, rounded to meet the frame's own corners, in the emerald an ally wears or the coral an enemy does.
- L89-100 `static row_box(intended: bool, last: bool) -> StyleBoxFlat` — One skill of the kit: a row separated from its neighbours by a hairline, never a second box. The skill a rolled intent names this turn wears a warm wash instead…
- L105-113 `static pill_box(ink: Color) -> StyleBoxFlat` — A badge short enough to sit beside a title - a parity word, "This turn", "Ready" - in the ink its rule owns, with no outline of its own.
- L117-127 `static chip_box(ink: Color) -> StyleBoxFlat` — A small readout pill - the shield count, a status badge - in the ink its number owns.
- L131-146 `static style_close_button(button: Button) -> void` — The close button: no default engine chrome, an inline glyph that only lights on hover.
- L152-159 `static portrait_box(ally: bool) -> StyleBoxFlat` — The portrait well: a dark slab ringed in the faction's ink at hairline weight, so the same face wears the same frame on either row and the ink alone tells a beg…
- L164-170 `static divider() -> ColorRect` — A one-pixel hairline rule, ignored by the mouse so it never swallows a click meant for the row it separates.
- L175-180 `static label(font_size: int, color: Color) -> Label` — A bare label the caller sizes and tints, never the theme, so a caption matches the card it sits in rather than the global default.
- L185-192 `static portrait_of(unit: Unit, portraits: Dictionary[Unit, Texture2D]) -> Texture2D` — A unit's portrait, from the board extractor first and its own data second, so a row tile and the frame header always draw the same face for the same unit.
- L197-202 `static keyword_icon(catalog: TooltipIconCatalog, id: String) -> Texture2D` — The glyph a keyword wears elsewhere in the game, so a readout in the frame speaks the same picture language as the tooltip prose that names it. Falls back to th…

Uses: TooltipIconCatalog, TooltipIconEntry, Unit, UnitUI
Used by: Scenes/HUD/UnitInspectorPanel.gd, Scenes/HUD/UnitInspectorSkillRow.gd, Scenes/HUD/UnitInspectorVitals.gd
Loads: —

