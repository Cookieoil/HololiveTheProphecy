class_name UnitInspectorChrome
extends RefCounted
## The flat chrome the unit frame draws: the square panel, its faction accent, one skill row,
## the parity pill, the chip, the close button and the palette they share.
##
## Self-contained like `HudOptionsChrome`: the tones are literals lifted from the board palette
## rather than a read through another panel, so the frame and that palette cannot form a cycle.
## The faction ink is the one tone that changes per unit - emerald for an ally, coral for an
## enemy - and it is spent on the frame's top accent and the skills' labels, never on a second
## perimeter border: a box inside a box is what made the frame read as a console, not a card.
##
## Every corner is square, like the rest of the HUD (`EndTurnButton`, `HudOptionsChrome`, the
## tooltip slab): one geometry across the surface, so this frame cannot read as a guest panel.

#region Constants
const PADDING: int = 16
const CORNER_RADIUS: int = 0
const BORDER_WIDTH: int = 1
const ACCENT_HEIGHT: float = 3.0
## A bare glyph needs only a hit target, and its own edge is the grid the readouts end on.
const CLOSE_BUTTON_SIZE: Vector2 = Vector2(20.0, 20.0)
const PILL_RADIUS: int = 0
## An ordinary row adds no inset, so its pill and prose start on the frame's own padding - the
## same pixel column the portrait and the status chips start on.
const ROW_PAD_X: float = 0.0
## The row a rolled intent names steps forward instead: a stripe and an inset, never a border.
const ROW_PAD_X_INTENDED: float = 8.0
const INTENT_STRIPE_WIDTH: int = 2
## The widest inset any row leaves, so the prose minimum size fits the narrowest row.
const ROW_TEXT_INSET: float = (ROW_PAD_X_INTENDED + float(INTENT_STRIPE_WIDTH)) * 2.0
const ROW_PAD_TOP: float = 7.0
const ROW_PAD_BOTTOM: float = 8.0

## A plum-slate surface, the sky's own shadow tone rather than a blue-grey console slab.
const PANEL_BG: Color = Color(0.078, 0.072, 0.102, 0.97)
const PANEL_RIM: Color = Color(1.0, 1.0, 1.0, 0.13)
const PANEL_SHADOW: Color = Color(0.0, 0.0, 0.0, 0.42)
## Blur and lift of the frame's drop shadow: a halo wide enough to lift the slab off the town,
## narrow enough that it stays an edge instead of a fog around the frame.
const SHADOW_SIZE: int = 7
const SHADOW_LIFT: float = 2.0
const TITLE_COLOR: Color = Color(0.96, 0.97, 1.0)
const SECTION_COLOR: Color = Color(0.66, 0.74, 0.88)
const READOUT_COLOR: Color = Color(0.86, 0.90, 0.97)
const MUTED_COLOR: Color = Color(0.62, 0.68, 0.79)
const DIVIDER_COLOR: Color = Color(1.0, 1.0, 1.0, 0.07)
## The row's own ink: the emerald an ally wears and the coral an enemy does.
const ALLY_INK: Color = Color(0.43, 0.91, 0.72)
const ENEMY_INK: Color = Color(0.98, 0.55, 0.52)
const THIS_TURN_INK: Color = Color(1.0, 0.78, 0.36)
## The gauge inks the battlefield already taught: Moxie is purple, Shield is blue, health is
## green for the squad and red for the wave.
const MOXIE_INK: Color = Color(0.78, 0.49, 1.0)
const SHIELD_INK: Color = Color(0.52, 0.76, 1.0)
const HP_ALLY_INK: Color = Color(0.30, 0.78, 0.42)
const HP_ENEMY_INK: Color = Color(0.80, 0.32, 0.30)
const HP_LOW_INK: Color = Color(0.86, 0.36, 0.30)
## The Ultimate wears the Moxie gauge's violet, the ink that charged it.
const ULTIMATE_INK: Color = Color(0.84, 0.72, 1.0)
#endregion


#region Public Methods
## The faction ink, so the frame never answers "ally or enemy" by text alone.
static func faction_ink(ally: bool) -> Color:
	return ALLY_INK if ally else ENEMY_INK


## The frame itself: one square surface with a hairline rim and a soft drop shadow, so it reads
## as a slab lifted off the town instead of a panel pasted onto it. The faction ink is spent by
## `accent_bar` and by the skills' own labels, never by a second perimeter border.
static func panel_box() -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = PANEL_BG
	box.border_color = PANEL_RIM
	box.set_border_width_all(BORDER_WIDTH)
	box.set_corner_radius_all(CORNER_RADIUS)
	box.shadow_color = PANEL_SHADOW
	box.shadow_size = SHADOW_SIZE
	box.shadow_offset = Vector2(0.0, SHADOW_LIFT)
	box.content_margin_left = float(PADDING)
	box.content_margin_right = float(PADDING)
	box.content_margin_top = float(PADDING)
	box.content_margin_bottom = float(PADDING)
	return box


## The one faction accent: a 3 px bar along the frame's top edge, square like the frame, in the
## emerald an ally wears or the coral an enemy does.
static func accent_bar(ally: bool) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	var ink: Color = faction_ink(ally)
	box.bg_color = Color(ink.r, ink.g, ink.b, 0.85)
	box.set_corner_radius_all(CORNER_RADIUS)
	return box


## One skill of the kit: a row separated from its neighbours by a hairline, never a second box.
## The skill a rolled intent names this turn wears a warm wash and a stripe down its left edge
## instead, and the last row drops its hairline so the frame does not rule a line into its own
## padding.
static func row_box(intended: bool, last: bool) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(THIS_TURN_INK.r, THIS_TURN_INK.g, THIS_TURN_INK.b, 0.09) if intended \
		else Color(0.0, 0.0, 0.0, 0.0)
	box.set_corner_radius_all(0)
	if intended:
		box.border_color = Color(THIS_TURN_INK.r, THIS_TURN_INK.g, THIS_TURN_INK.b, 0.55)
		box.border_width_left = INTENT_STRIPE_WIDTH
	else:
		box.border_color = DIVIDER_COLOR
		box.border_width_bottom = 0 if last else 1
	var pad: float = ROW_PAD_X_INTENDED if intended else ROW_PAD_X
	box.content_margin_left = pad
	box.content_margin_right = pad
	box.content_margin_top = ROW_PAD_TOP
	box.content_margin_bottom = 0.0 if last else ROW_PAD_BOTTOM
	return box


## A badge short enough to sit beside a title - a parity word, "This turn", "Ready" - in the ink
## its rule owns, with no outline of its own.
static func pill_box(ink: Color) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(ink.r, ink.g, ink.b, 0.16)
	box.set_corner_radius_all(PILL_RADIUS)
	box.content_margin_left = 5.0
	box.content_margin_right = 5.0
	box.content_margin_top = 1.0
	box.content_margin_bottom = 1.0
	return box


## A small readout pill - the shield count, a status badge, the close button's hover - tinted
## in the ink its number owns and left unoutlined: the frame already draws one rim, and a
## second border around a three-character tag reads as a text field, not a badge.
static func chip_box(ink: Color) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(ink.r, ink.g, ink.b, 0.14)
	box.set_corner_radius_all(PILL_RADIUS)
	box.content_margin_left = 6.0
	box.content_margin_right = 6.0
	box.content_margin_top = 1.0
	box.content_margin_bottom = 1.0
	return box


## The close button: no default engine chrome, a glyph pinned to the frame's own right edge so
## it shares one column with the Moxie readout, and a flat square tint that only lights on hover.
static func style_close_button(button: Button) -> void:
	if button == null or not is_instance_valid(button):
		return
	button.custom_minimum_size = CLOSE_BUTTON_SIZE
	button.size_flags_horizontal = Control.SIZE_SHRINK_END
	button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	button.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", SECTION_COLOR)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_focus_color", Color.WHITE)
	var idle: StyleBoxEmpty = StyleBoxEmpty.new()
	button.add_theme_stylebox_override("normal", idle)
	button.add_theme_stylebox_override("focus", idle)
	button.add_theme_stylebox_override("hover", glyph_tint(SECTION_COLOR, 0.16))
	button.add_theme_stylebox_override("pressed", glyph_tint(TITLE_COLOR, 0.22))


## The square tint a bare glyph wears under the pointer. No content margin, so a right-aligned
## glyph stays on its own pixel instead of shifting when the hover box appears.
static func glyph_tint(ink: Color, alpha: float) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(ink.r, ink.g, ink.b, alpha)
	box.set_corner_radius_all(0)
	box.set_content_margin_all(0.0)
	return box


## The portrait well: a dark square slab the face sits in, with no perimeter border of its own.
## The faction ink is already spent by `accent_bar`, and a second outline around a 56 px tile is
## the box-inside-a-box the frame was rebuilt to lose.
static func portrait_box() -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(0.05, 0.05, 0.07, 1.0)
	box.set_corner_radius_all(0)
	return box


## A one-pixel hairline rule, ignored by the mouse so it never swallows a click meant for the
## row it separates.
static func divider() -> ColorRect:
	var line: ColorRect = ColorRect.new()
	line.name = "Divider"
	line.custom_minimum_size = Vector2(0.0, 1.0)
	line.color = DIVIDER_COLOR
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


## A bare label the caller sizes and tints, never the theme, so a caption matches the card it
## sits in rather than the global default.
static func label(font_size: int, color: Color) -> Label:
	var text: Label = Label.new()
	text.add_theme_font_size_override("font_size", font_size)
	text.add_theme_color_override("font_color", color)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return text


## A unit's portrait, from the board extractor first and its own data second, so a row tile
## and the frame header always draw the same face for the same unit.
static func portrait_of(unit: Unit, portraits: Dictionary[Unit, Texture2D]) -> Texture2D:
	var raw: Variant = portraits.get(unit)
	if raw is Texture2D:
		var texture: Texture2D = raw
		return texture
	if unit != null and unit.data != null and unit.data.portrait != null:
		return unit.data.portrait
	return UnitUI.PLACEHOLDER_ICON


## The glyph a keyword wears elsewhere in the game, so a readout in the frame speaks the same
## picture language as the tooltip prose that names it. Falls back to the placeholder art.
static func keyword_icon(catalog: TooltipIconCatalog, id: String) -> Texture2D:
	if catalog != null:
		var entry: TooltipIconEntry = catalog.find_entry(id)
		if entry != null and entry.icon != null:
			return entry.icon
	return UnitUI.PLACEHOLDER_ICON
#endregion
