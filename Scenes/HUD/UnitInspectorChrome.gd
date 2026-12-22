class_name UnitInspectorChrome
extends RefCounted
## The flat chrome the docked unit frame and its parts draw: the panel box, the chip and
## portrait-tile states, the divider, and the palette they all share.
##
## Self-contained like `HudOptionsChrome`: the tones are literals lifted from the debug palette
## rather than a read through another panel, so the frame and that palette cannot form a cycle,
## and every number a reviewer compares against the pile viewer sits in one file.

#region Constants
const PADDING: int = 14
const CORNER_RADIUS: int = 0
const BORDER_WIDTH: int = 2

const PANEL_BG: Color = Color(0.07, 0.08, 0.11, 0.97)
const PANEL_BORDER: Color = Color(0.45, 0.78, 0.95, 0.5)
const TITLE_COLOR: Color = Color(0.55, 0.86, 1.0)
const SECTION_COLOR: Color = Color(0.62, 0.72, 0.85)
const READOUT_COLOR: Color = Color(0.80, 0.85, 0.93)
const ACCENT: Color = Color(0.34, 0.62, 0.80, 0.9)
const DIVIDER_COLOR: Color = Color(1.0, 1.0, 1.0, 0.10)
const TILE_BORDER_IDLE: Color = Color(1.0, 1.0, 1.0, 0.16)
const TILE_BG_IDLE: Color = Color(0.06, 0.07, 0.09, 1.0)
const CHIP_BG_ACTIVE: Color = Color(0.13, 0.19, 0.26, 1.0)
const CHIP_BG_HOVER: Color = Color(0.12, 0.16, 0.22, 1.0)
const CHIP_BG_IDLE: Color = Color(0.0, 0.0, 0.0, 0.0)
## The row's own ink: the emerald an ally buff wears and the coral an enemy debuff does.
const ALLY_INK: Color = Color(0.43, 0.91, 0.72)
const ENEMY_INK: Color = Color(0.98, 0.55, 0.52)
const THIS_TURN_INK: Color = Color(1.0, 0.78, 0.36)
#endregion


#region Public Methods
## The frame itself: one flat surface, an accent border, and fully opaque for a high-contrast
## reader so the board behind it cannot tint the prose.
static func panel_box() -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = PANEL_BG
	if AccessibilityProfile.high_contrast_text:
		box.bg_color.a = 1.0
	box.border_color = PANEL_BORDER
	box.set_border_width_all(BORDER_WIDTH)
	box.set_corner_radius_all(CORNER_RADIUS)
	box.content_margin_left = float(PADDING)
	box.content_margin_right = float(PADDING)
	box.content_margin_top = float(PADDING)
	box.content_margin_bottom = float(PADDING)
	return box


## A skill chip or a side tab: transparent until chosen, then the section fill under an accent
## rule, so the open one reads as joined to the prose beneath it.
static func chip_box(lit: bool, hovered: bool) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = CHIP_BG_IDLE
	if lit:
		box.bg_color = CHIP_BG_ACTIVE
	elif hovered:
		box.bg_color = CHIP_BG_HOVER
	box.border_color = ACCENT if lit else CHIP_BG_IDLE
	box.border_width_bottom = BORDER_WIDTH if lit else 0
	box.set_corner_radius_all(CORNER_RADIUS)
	box.content_margin_left = 8.0
	box.content_margin_right = 8.0
	return box


static func style_chip(button: Button, lit: bool) -> void:
	if button == null or not is_instance_valid(button):
		return
	button.add_theme_color_override("font_color", TITLE_COLOR if lit else SECTION_COLOR)
	button.add_theme_color_override("font_hover_color", Color.WHITE if lit else TITLE_COLOR)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_focus_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", SECTION_COLOR)
	button.add_theme_stylebox_override("normal", chip_box(lit, false))
	button.add_theme_stylebox_override("hover", chip_box(lit, true))
	button.add_theme_stylebox_override("pressed", chip_box(lit, true))
	button.add_theme_stylebox_override("focus", chip_box(lit, true))
	button.add_theme_stylebox_override("disabled", chip_box(false, false))


## A roster portrait tile: the portrait is the label, so the chosen one wears the frame instead
## of a fill - the same accent the orb and the health rail use for "this is the one".
static func tile_box(lit: bool, hovered: bool) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = CHIP_BG_ACTIVE if lit else TILE_BG_IDLE
	if lit:
		box.border_color = ACCENT
	else:
		box.border_color = ACCENT if hovered else TILE_BORDER_IDLE
	box.set_border_width_all(BORDER_WIDTH if lit else 1)
	box.set_corner_radius_all(CORNER_RADIUS)
	box.content_margin_left = 2.0
	box.content_margin_right = 2.0
	box.content_margin_top = 2.0
	box.content_margin_bottom = 2.0
	return box


static func style_tile(button: Button, lit: bool) -> void:
	if button == null or not is_instance_valid(button):
		return
	button.add_theme_stylebox_override("normal", tile_box(lit, false))
	button.add_theme_stylebox_override("hover", tile_box(lit, true))
	button.add_theme_stylebox_override("pressed", tile_box(lit, true))
	button.add_theme_stylebox_override("focus", tile_box(lit, true))


static func portrait_box() -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(0.05, 0.06, 0.08, 1.0)
	box.border_color = PANEL_BORDER
	box.set_border_width_all(1)
	box.set_corner_radius_all(CORNER_RADIUS)
	return box


static func divider() -> ColorRect:
	var line: ColorRect = ColorRect.new()
	line.name = "Divider"
	line.custom_minimum_size = Vector2(0.0, 1.0)
	line.color = DIVIDER_COLOR
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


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
