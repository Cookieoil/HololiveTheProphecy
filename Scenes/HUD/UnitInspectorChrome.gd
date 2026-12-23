class_name UnitInspectorChrome
extends RefCounted
## The flat chrome the docked unit frame draws: the panel box, a skill card, a stat chip, the
## close button, the divider, and the palette they all share.
##
## Self-contained like `HudOptionsChrome`: the tones are literals lifted from the debug palette
## rather than a read through another panel, so the frame and that palette cannot form a cycle.
## The faction ink is the one tone that changes per unit - emerald for an ally, coral for an
## enemy - so a glance answers whose numbers are on screen.

#region Constants
const PADDING: int = 14
const CORNER_RADIUS: int = 0
const BORDER_WIDTH: int = 2
const FACTION_RULE_WIDTH: int = 4
const CLOSE_BUTTON_SIZE: Vector2 = Vector2(24.0, 24.0)

const PANEL_BG: Color = Color(0.07, 0.08, 0.11, 1.0)
const TITLE_COLOR: Color = Color(0.55, 0.86, 1.0)
const SECTION_COLOR: Color = Color(0.62, 0.72, 0.85)
const READOUT_COLOR: Color = Color(0.80, 0.85, 0.93)
const MUTED_COLOR: Color = Color(0.60, 0.66, 0.76)
const DIVIDER_COLOR: Color = Color(1.0, 1.0, 1.0, 0.10)
const CARD_BG: Color = Color(0.10, 0.12, 0.16, 1.0)
const CHIP_BG: Color = Color(0.13, 0.16, 0.21, 1.0)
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
#endregion


#region Public Methods
## The faction ink, so the frame never answers "ally or enemy" by text alone.
static func faction_ink(ally: bool) -> Color:
	return ALLY_INK if ally else ENEMY_INK


## The frame itself: one flat opaque surface, an accent border in the faction ink, and the
## border lifted in weight for a high-contrast reader.
static func panel_box(ally: bool) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = PANEL_BG
	box.border_color = faction_ink(ally)
	box.set_border_width_all(BORDER_WIDTH)
	box.set_corner_radius_all(CORNER_RADIUS)
	box.content_margin_left = float(PADDING)
	box.content_margin_right = float(PADDING)
	box.content_margin_top = float(PADDING)
	box.content_margin_bottom = float(PADDING)
	return box


## One skill of the kit: an inset card with a neutral hairline and a faction-ink rule down its
## left edge, or the amber of a rolled intent when this is the skill the unit uses this turn.
static func card_box(ally: bool, intended: bool) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = CARD_BG
	box.border_color = Color(1.0, 1.0, 1.0, 0.07) if not intended \
		else Color(THIS_TURN_INK.r, THIS_TURN_INK.g, THIS_TURN_INK.b, 0.45)
	box.set_border_width_all(1)
	box.set_corner_radius_all(CORNER_RADIUS)
	box.content_margin_left = 2.0
	box.content_margin_right = 8.0
	box.content_margin_top = 5.0
	box.content_margin_bottom = 5.0
	return box


## The 3 px rule the card wears, in the frame's faction ink or the intent's amber.
static func card_rule(ally: bool, intended: bool) -> ColorRect:
	var rule: ColorRect = ColorRect.new()
	rule.name = "Rule"
	rule.color = THIS_TURN_INK if intended else faction_ink(ally)
	rule.custom_minimum_size = Vector2(3.0, 0.0)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rule


## A small readout pill - the shield count, a status badge - in the ink its number owns.
static func chip_box(ink: Color) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = CHIP_BG
	box.border_color = Color(ink.r, ink.g, ink.b, 0.35)
	box.set_border_width_all(1)
	box.set_corner_radius_all(CORNER_RADIUS)
	box.content_margin_left = 6.0
	box.content_margin_right = 6.0
	box.content_margin_top = 1.0
	box.content_margin_bottom = 1.0
	return box


## The close button: no default engine chrome, an inline glyph that only lights on hover.
static func style_close_button(button: Button) -> void:
	if button == null or not is_instance_valid(button):
		return
	button.custom_minimum_size = CLOSE_BUTTON_SIZE
	button.size_flags_horizontal = Control.SIZE_SHRINK_END
	button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_color_override("font_color", SECTION_COLOR)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_focus_color", Color.WHITE)
	var idle: StyleBoxEmpty = StyleBoxEmpty.new()
	button.add_theme_stylebox_override("normal", idle)
	button.add_theme_stylebox_override("focus", idle)
	button.add_theme_stylebox_override("hover", chip_box(SECTION_COLOR))
	button.add_theme_stylebox_override("pressed", chip_box(TITLE_COLOR))


## The portrait well: a dark slab ringed in the faction's ink, so the same face wears the same
## frame on either row and the ink alone tells a beginner whose kit they are reading.
static func portrait_box(ally: bool) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(0.05, 0.06, 0.08, 1.0)
	box.border_color = faction_ink(ally)
	box.set_border_width_all(2)
	box.set_corner_radius_all(CORNER_RADIUS)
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
#endregion
