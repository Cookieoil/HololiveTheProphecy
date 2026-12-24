<!-- GENERATED FILE: do not edit by hand. Produced by Tools/gen_code_index.gd. -->
# `Scenes/HUD/UnitInspectorChrome.gd` — `class_name UnitInspectorChrome` extends `RefCounted`

`231` lines · [back to the map](../../../CODEBASE_MAP.md)

> The flat chrome the unit frame draws: the square panel, its faction accent, one skill row, the parity pill, the chip, the close button and the palette they shar…

Sections: Constants · Public Methods

Constants:
- L16 `PADDING: int = 16`
- L17 `CORNER_RADIUS: int = 0`
- L18 `BORDER_WIDTH: int = 1`
- L19 `ACCENT_HEIGHT: float = 3.0`
- L21 `CLOSE_BUTTON_SIZE: Vector2 = Vector2(20.0, 20.0)` — A bare glyph needs only a hit target, and its own edge is the grid the readouts end on.
- L22 `PILL_RADIUS: int = 0`
- L25 `ROW_PAD_X: float = 0.0` — An ordinary row adds no inset, so its pill and prose start on the frame's own padding - the same pixel column the portrait and the status chips start on.
- L27 `ROW_PAD_X_INTENDED: float = 8.0` — The row a rolled intent names steps forward instead: a stripe and an inset, never a border.
- L28 `INTENT_STRIPE_WIDTH: int = 2`
- L30 `ROW_TEXT_INSET: float` — The widest inset any row leaves, so the prose minimum size fits the narrowest row.
- L31 `ROW_PAD_TOP: float = 7.0`
- L32 `ROW_PAD_BOTTOM: float = 8.0`
- L35 `PANEL_BG: Color = Color(0.078, 0.072, 0.102, 0.97)` — A plum-slate surface, the sky's own shadow tone rather than a blue-grey console slab.
- L36 `PANEL_RIM: Color = Color(1.0, 1.0, 1.0, 0.13)`
- L37 `PANEL_SHADOW: Color = Color(0.0, 0.0, 0.0, 0.42)`
- L40 `SHADOW_SIZE: int = 7` — Blur and lift of the frame's drop shadow: a halo wide enough to lift the slab off the town, narrow enough that it stays an edge instead of a fog around the fram…
- L41 `SHADOW_LIFT: float = 2.0`
- L42 `TITLE_COLOR: Color = Color(0.96, 0.97, 1.0)`
- L43 `SECTION_COLOR: Color = Color(0.66, 0.74, 0.88)`
- L44 `READOUT_COLOR: Color = Color(0.86, 0.90, 0.97)`
- L45 `MUTED_COLOR: Color = Color(0.62, 0.68, 0.79)`
- L46 `DIVIDER_COLOR: Color = Color(1.0, 1.0, 1.0, 0.07)`
- L48 `ALLY_INK: Color = Color(0.43, 0.91, 0.72)` — The row's own ink: the emerald an ally wears and the coral an enemy does.
- L49 `ENEMY_INK: Color = Color(0.98, 0.55, 0.52)`
- L50 `THIS_TURN_INK: Color = Color(1.0, 0.78, 0.36)`
- L53 `MOXIE_INK: Color = Color(0.78, 0.49, 1.0)` — The gauge inks the battlefield already taught: Moxie is purple, Shield is blue, health is green for the squad and red for the wave.
- L54 `SHIELD_INK: Color = Color(0.52, 0.76, 1.0)`
- L55 `HP_ALLY_INK: Color = Color(0.30, 0.78, 0.42)`
- L56 `HP_ENEMY_INK: Color = Color(0.80, 0.32, 0.30)`
- L57 `HP_LOW_INK: Color = Color(0.86, 0.36, 0.30)`
- L59 `ULTIMATE_INK: Color = Color(0.84, 0.72, 1.0)` — The Ultimate wears the Moxie gauge's violet, the ink that charged it.

Public API:
- L65-66 `static faction_ink(ally: bool) -> Color` — The faction ink, so the frame never answers "ally or enemy" by text alone.
- L72-85 `static panel_box() -> StyleBoxFlat` — The frame itself: one square surface with a hairline rim and a soft drop shadow, so it reads as a slab lifted off the town instead of a panel pasted onto it. Th…
- L90-95 `static accent_bar(ally: bool) -> StyleBoxFlat` — The one faction accent: a 3 px bar along the frame's top edge, square like the frame, in the emerald an ally wears or the coral an enemy does.
- L102-118 `static row_box(intended: bool, last: bool) -> StyleBoxFlat` — One skill of the kit: a row separated from its neighbours by a hairline, never a second box. The skill a rolled intent names this turn wears a warm wash and a s…
- L123-131 `static pill_box(ink: Color) -> StyleBoxFlat` — A badge short enough to sit beside a title - a parity word, "This turn", "Ready" - in the ink its rule owns, with no outline of its own.
- L137-145 `static chip_box(ink: Color) -> StyleBoxFlat` — A small readout pill - the shield count, a status badge, the close button's hover - tinted in the ink its number owns and left unoutlined: the frame already dra…
- L150-166 `static style_close_button(button: Button) -> void` — The close button: no default engine chrome, a glyph pinned to the frame's own right edge so it shares one column with the Moxie readout, and a flat square tint…
- L171-176 `static glyph_tint(ink: Color, alpha: float) -> StyleBoxFlat` — The square tint a bare glyph wears under the pointer. No content margin, so a right-aligned glyph stays on its own pixel instead of shifting when the hover box…
- L182-186 `static portrait_box() -> StyleBoxFlat` — The portrait well: a dark square slab the face sits in, with no perimeter border of its own. The faction ink is already spent by `accent_bar`, and a second outl…
- L191-197 `static divider() -> ColorRect` — A one-pixel hairline rule, ignored by the mouse so it never swallows a click meant for the row it separates.
- L202-207 `static label(font_size: int, color: Color) -> Label` — A bare label the caller sizes and tints, never the theme, so a caption matches the card it sits in rather than the global default.
- L212-219 `static portrait_of(unit: Unit, portraits: Dictionary[Unit, Texture2D]) -> Texture2D` — A unit's portrait, from the board extractor first and its own data second, so a row tile and the frame header always draw the same face for the same unit.
- L224-229 `static keyword_icon(catalog: TooltipIconCatalog, id: String) -> Texture2D` — The glyph a keyword wears elsewhere in the game, so a readout in the frame speaks the same picture language as the tooltip prose that names it. Falls back to th…

Uses: TooltipIconCatalog, TooltipIconEntry, Unit, UnitUI
Used by: GDTest/UnitInspectorPlaytestTest.gd, GDTest/UnitInspectorStyleTest.gd, Scenes/HUD/UnitInspectorPanel.gd, Scenes/HUD/UnitInspectorSkillRow.gd, Scenes/HUD/UnitInspectorVitals.gd
Loads: —

