class_name HudOptionsChrome
extends RefCounted
## The chrome the options surfaces share: the heading band above a group of rows, the tab
## strip above a page, and the handle on a slider.
##
## Self-contained on purpose. Every caller is either an options page or the tester palette
## those pages borrow their palette from, so a tone read from one of them would close that
## loop into a cyclic reference; the tones are literals here instead. They are the debug
## palette's - the accent is the keycap border the pages already draw, and the heading fill
## is one step above the panel.
##
## The band exists because a bare label in the row captions' own colour read as one more
## option: Vision and Reading ran together on Accessibility, Display and Rendering on
## Graphics, and the Hotkeys and Controller pages' groups each were lines of the same small
## grey text. The tab strip and the slider handle are here for the same reason - each is
## chrome three pages have to agree on, and each was wrong in its own way when the built-in
## theme drew it.

#region Constants
const ACCENT: Color = Color(0.34, 0.62, 0.80, 0.9)
const ACCENT_BRIGHT: Color = Color(0.62, 0.88, 1.0)
const CLEAR: Color = Color(0.0, 0.0, 0.0, 0.0)

## The heading band. Its fill is a step above the panel and its underline is the accent, so a
## heading is a different kind of thing from the rows under it rather than a dimmer row.
const SECTION_FONT_SIZE: int = 13
const SECTION_TEXT: Color = Color(0.74, 0.86, 0.97)
const SECTION_BG: Color = Color(0.13, 0.19, 0.26, 1.0)
const SECTION_ACCENT_WIDTH: int = 2
## Vertical space above a heading that does not open the page. A VBoxContainer has one
## separation for every child, so the wider gap between groups is its own node - and
## `PAGE_SEPARATION` is that child's own separation, which is why the gap is measured on top
## of it rather than instead of it.
const SECTION_GAP: int = 4
## The gap between the bands, rows and switches on one options page.
const PAGE_SEPARATION: int = 4
const SECTION_PAD_H: float = 6.0
const SECTION_PAD_V: float = 2.0

## The tab strip. Every state shares one geometry, because a strip that changes shape as the
## player clicks through it makes the line under it look like it moved.
const TAB_STATES: Array[String] = ["tab_selected", "tab_unselected", "tab_hovered", "tab_disabled"]
const TAB_PADDING: float = 10.0
const TAB_PAD_V: float = 3.0
const TAB_ACCENT_WIDTH: int = 2
const TAB_BG: Color = Color(0.03, 0.035, 0.05, 1.0)
const TAB_HOVER_BG: Color = Color(0.07, 0.09, 0.13, 1.0)
const TAB_DISABLED_BG: Color = Color(0.05, 0.055, 0.07, 1.0)
## The surface behind the pages: the selected tab wears this fill too, so it joins the page it
## opened instead of floating above it.
const PAGE_BG: Color = Color(0.086, 0.09, 0.102, 1.0)
const TAB_SEPARATOR: Color = Color(0.22, 0.27, 0.34, 1.0)
const TAB_SEPARATOR_WIDTH: int = 1
## The gap between the strip and the page's first heading, and the inset that keeps a row off
## the surface's own edge.
const TAB_GAP: float = 8.0
const TAB_INSET: float = 8.0
const TAB_PAD_BOTTOM: float = 4.0

## The slider handle. A disc drawn at full alpha: the engine's own grabber art is
## semi-transparent, so the handle sat on the track like a smudge with the panel showing
## through the one control the player is meant to grab.
const GRABBER_RADIUS: float = 6.5
const GRABBER_COLOR: Color = Color(0.80, 0.85, 0.93)
const GRABBER_HIGHLIGHT: Color = Color(1.0, 1.0, 1.0)
const GRABBER_DISABLED: Color = Color(0.42, 0.47, 0.54)
const GRABBER_RIM: Color = Color(0.05, 0.07, 0.10)
#endregion

#region Private Variables
static var _grabber_textures: Dictionary = {}
#endregion


#region Public Methods
## Opens a group under a heading band on `page`, and returns the band's label so a caller can
## retitle it later.
static func add_section(page: VBoxContainer, title: String) -> Label:
	if page.get_child_count() > 0:
		page.add_child(make_gap())
	var band := PanelContainer.new()
	band.name = "Section" + node_suffix(title)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.add_theme_stylebox_override("panel", _section_box())
	page.add_child(band)

	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", SECTION_FONT_SIZE)
	label.add_theme_color_override("font_color", SECTION_TEXT)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.add_child(label)
	return label


## The gap that separates one group from the group above it.
static func make_gap() -> Control:
	var gap := Control.new()
	gap.name = "SectionGap"
	gap.custom_minimum_size = Vector2(0.0, float(SECTION_GAP))
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return gap


## A stable node suffix for a heading, so tooling can name the group a row sits in.
static func node_suffix(title: String) -> String:
	return title.replace(" ", "").replace("&", "")


## Gives a TabContainer the window's flat chrome: square tab boxes of one fixed size, a single
## separator line under the strip that is the full width of the container whatever tab is
## selected, and the gap between that strip and the page's first heading.
##
## `tab_padding` is the horizontal padding inside one tab. The tester palette fits five tabs
## into 336 px and needs less of it than the options window does.
static func style_tabs(tabs: TabContainer, tab_padding: float = TAB_PADDING) -> void:
	tabs.add_theme_constant_override("side_margin", 0)
	tabs.add_theme_stylebox_override("panel", _page_box())
	for state: String in TAB_STATES:
		tabs.add_theme_stylebox_override(state, _tab_box(state, tab_padding))


## Swaps a slider's grabber for a fully opaque disc, and pairs it with a hover and a disabled
## disc drawn by the same routine so the handle keeps one size as the pointer finds it.
static func style_slider(slider: HSlider) -> void:
	slider.add_theme_icon_override("grabber", grabber_texture(GRABBER_COLOR))
	slider.add_theme_icon_override("grabber_highlight", grabber_texture(GRABBER_HIGHLIGHT))
	slider.add_theme_icon_override("grabber_disabled", grabber_texture(GRABBER_DISABLED))


## A filled disc for a slider handle, cached so every slider in the window shares one upload
## per tone. The edge is anti-aliased and the interior is fully opaque.
static func grabber_texture(color: Color) -> ImageTexture:
	var cached: Variant = _grabber_textures.get(color)
	if cached is ImageTexture:
		var texture: ImageTexture = cached
		return texture
	var radius: float = GRABBER_RADIUS
	var side: int = int(radius * 2.0) + 1
	var image: Image = Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	var centre := Vector2(radius, radius)
	for y: int in range(side):
		for x: int in range(side):
			var distance: float = (Vector2(float(x), float(y)) - centre).length()
			var coverage: float = clampf(radius + 0.5 - distance, 0.0, 1.0)
			if coverage <= 0.0:
				continue
			var pixel: Color = GRABBER_RIM if distance > radius - 1.5 else color
			pixel.a = coverage
			image.set_pixel(x, y, pixel)
	var made: ImageTexture = ImageTexture.create_from_image(image)
	_grabber_textures[color] = made
	return made
#endregion

#region Private Methods
static func _section_box() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = SECTION_BG
	box.border_color = ACCENT
	box.border_width_bottom = SECTION_ACCENT_WIDTH
	box.set_corner_radius_all(0)
	box.content_margin_left = SECTION_PAD_H
	box.content_margin_right = SECTION_PAD_H
	box.content_margin_top = SECTION_PAD_V
	box.content_margin_bottom = SECTION_PAD_V
	return box


static func _page_box() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = PAGE_BG
	box.border_color = TAB_SEPARATOR
	box.border_width_top = TAB_SEPARATOR_WIDTH
	box.set_corner_radius_all(0)
	box.content_margin_left = TAB_INSET
	box.content_margin_right = TAB_INSET
	box.content_margin_top = TAB_GAP
	box.content_margin_bottom = TAB_PAD_BOTTOM
	return box


static func _tab_box(state: String, padding: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = _tab_fill(state)
	box.border_color = ACCENT_BRIGHT if state == "tab_selected" else CLEAR
	# The accent sits on every tab so the strip's height cannot depend on which one is
	# selected; only its colour changes.
	box.set_border_width_all(0)
	box.border_width_top = TAB_ACCENT_WIDTH
	box.set_corner_radius_all(0)
	box.content_margin_left = padding
	box.content_margin_right = padding
	box.content_margin_top = TAB_PAD_V
	box.content_margin_bottom = TAB_PAD_V
	return box


static func _tab_fill(state: String) -> Color:
	if state == "tab_selected":
		return PAGE_BG
	if state == "tab_hovered":
		return TAB_HOVER_BG
	if state == "tab_disabled":
		return TAB_DISABLED_BG
	return TAB_BG
#endregion
