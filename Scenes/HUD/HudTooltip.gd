class_name HudTooltip
extends Control
## Marks a top-bar widget (or the Debug button) as one that describes itself on hover.
##
## Every icon in the top bar is the same placeholder logo, so the icon alone cannot say what
## the number beside it means. Instead of printing a word inside the widget, each stat and each
## icon-only button carries a short `tooltip_text`:
##
## [codeblock]
## tooltip_text = "End Turn\nEnd your turn to start the enemy turn."
## [endcodeblock]
##
## `build_tooltip_content()` turns that payload into the slab `HudTooltipOverlay` draws. The
## first line becomes the title (accent colour), every following line the short description. A
## description is never wrapped, so it stays on one line that fits.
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

## Text colours. The slab itself is the tooltip theme's (HudTooltipTheme.tres).
const TITLE_COLOR: Color = Color(0.55, 0.86, 1.0)
const BODY_COLOR: Color = Color(0.80, 0.85, 0.93)
## The same two for a high-contrast reader: both lines are lifted to near-white so the
## description no longer sits close to the slab's own value.
const TITLE_COLOR_CONTRAST: Color = Color(0.74, 0.96, 1.0)
const BODY_COLOR_CONTRAST: Color = Color(1.0, 1.0, 1.0)
#endregion


#region Lifecycle Methods
# An empty answer is the second lock on the engine's tooltip popup, after the parked delay in
# project.godot: if that delay is ever shortened, this widget still never builds one.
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
# One line of the tooltip content. Deliberately not wrapped: a wrapping Label reports the wrong
# minimum height before it has been laid out, and the slab is sized from that minimum, so a long
# line would be clipped instead of wrapped.
static func _build_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
#endregion
