class_name HudTooltip
extends Control
## Marks a top-bar widget (or the Debug button) as one that describes itself on hover.
##
## Every icon in the top bar is the same placeholder logo, so the icon alone cannot say what
## the number beside it means. Instead of printing a word inside the widget, each stat and each
## icon-only button carries a short `tooltip_text`:
##
## [codeblock]
## tooltip_text = "End Turn\nPass the turn to the enemy."
## [endcodeblock]
##
## `build_tooltip_content()` turns that payload into the slab `HudTooltipOverlay` draws. The
## first line becomes the title (accent colour), every following line the short description, which
## wraps at MAX_LINE_WIDTH once the interface font draws it wider than that.
##
## Godot's own tooltip popup is an embedded Window whose render target is resampled onto the
## board, so its label is soft at every scale (`Scenes/HUD/HudTooltipOverlay.gd` carries the
## measurements). The engine is therefore out of the path for every control, and the overlay
## finds these widgets by following the pointer - which is why this script holds no state and no
## connections, only the payload it was handed.

#region Constants
const TITLE_FONT_SIZE: int = 13
const BODY_FONT_SIZE: int = 12
## Space between the title and the description.
const LINE_SEPARATION: int = 2
## Widest a tooltip line may draw before it wraps, in canvas pixels. Measured with the interface
## font rather than counted in characters: a 30-character Japanese line is already wider than this,
## and a 50-character line of narrow glyphs is not.
const MAX_LINE_WIDTH: float = 280.0
## Break opportunities the wrap honours: a word boundary first, then any character once a single
## word - or a CJK run, which has no spaces at all - is wider than the slab. These are the flags
## `AUTOWRAP_WORD_SMART` draws with, so the height measured here is the height drawn.
const WRAP_BREAK_FLAGS: int = (
	TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
)
## Text colours. The slab itself is the tooltip theme's (HudTooltipTheme.tres).
const TITLE_COLOR: Color = Color(0.55, 0.86, 1.0)
const BODY_COLOR: Color = Color(0.80, 0.85, 0.93)
## The same two for a high-contrast reader: both lines are lifted to near-white so the
## description no longer sits close to the slab's own value.
const TITLE_COLOR_CONTRAST: Color = Color(0.74, 0.96, 1.0)
const BODY_COLOR_CONTRAST: Color = Color(1.0, 1.0, 1.0)
#endregion


#region Lifecycle Methods
# LOCK: empty answer; second lock after the engine delay in project.godot.
func _get_tooltip(_at_position: Vector2) -> String:
	return ""
#endregion


#region Public Methods
## Builds the tooltip content for one `tooltip_text` payload: the first line is the
## title, every following line the description. A payload without a line break renders
## as a description only. Static so the layout can be checked without a scene tree.
## @param for_text - the widget's `tooltip_text`
## @return a display-only Control for the slab `HudTooltipOverlay` draws
static func build_tooltip_content(for_text: String) -> Control:
	var body: String = for_text.strip_edges()
	var title: String = ""
	var line_break: int = body.find("\n")
	if line_break >= 0:
		title = body.substr(0, line_break).strip_edges()
		body = body.substr(line_break + 1).strip_edges()

	var column := VBoxContainer.new()
	column.name = "HudTooltipContent"
	# Display-only: the tooltip must never steal the hover it was opened for.
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", LINE_SEPARATION)

	var high_contrast: bool = AccessibilityProfile.high_contrast_text
	var title_color: Color = TITLE_COLOR_CONTRAST if high_contrast else TITLE_COLOR
	var body_color: Color = BODY_COLOR_CONTRAST if high_contrast else BODY_COLOR
	if not title.is_empty():
		column.add_child(_build_label(title, TITLE_FONT_SIZE, title_color))
	if not body.is_empty():
		column.add_child(_build_label(body, BODY_FONT_SIZE, body_color))
	return column
#endregion


#region Private Methods
static func _build_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	_fit_line(label, text, font_size)
	return label


# GODOT: autowrap Labels report a one-line minimum height, so the measured height is set.
static func _fit_line(label: Label, text: String, font_size: int) -> void:
	var font: Font = interface_font()
	if font == null or measure_line_width(text, font_size) <= MAX_LINE_WIDTH:
		return
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_constant_override("line_spacing", 0)
	label.custom_minimum_size = Vector2(MAX_LINE_WIDTH, font.get_multiline_string_size(
		text, HORIZONTAL_ALIGNMENT_LEFT, MAX_LINE_WIDTH, font_size, -1, WRAP_BREAK_FLAGS
	).y)


## Widest line of `text` as the interface font draws it at `font_size`, in canvas pixels. The wrap
## decision reads this instead of a character count, because the two disagree exactly where it
## matters: a short line of CJK glyphs is wide, and a long line of narrow ones is not.
## @param text - the label's whole text, line breaks included
## @param font_size - the size the label draws it at
## @return the widest line's width, or 0.0 when no font could be resolved
static func measure_line_width(text: String, font_size: int) -> float:
	var font: Font = interface_font()
	if font == null:
		return 0.0
	var widest: float = 0.0
	for line: String in text.split("\n"):
		widest = maxf(widest, font.get_string_size(
			line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size
		).x)
	return widest


## The font every label in the slab draws with: the project theme's `Label` font (UiTheme.tres
## carries the interface chain and its CJK fallbacks), or the engine fallback before it loads.
## @return the font to measure with, never null in a running game
static func interface_font() -> Font:
	var project_theme: Theme = ThemeDB.get_project_theme()
	if project_theme != null and project_theme.has_font("font", "Label"):
		return project_theme.get_font("font", "Label")
	return ThemeDB.get_fallback_font()
#endregion
