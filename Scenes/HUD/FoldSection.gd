class_name FoldSection
extends VBoxContainer
## A headed section a player can fold away: the band is the click and the body is what it hides.
##
## The bag window needs three panels of unequal urgency - what the item under the pointer is worth,
## what is in the stash, what could be built out of it - and drawing all three at full height leaves
## most of the window empty most of the time. Folding is how that space goes to the bag instead of
## to a recipe list nobody is reading.
##
## The band is a real `Button`, not a `PanelContainer` with a label, so the fold is reachable with a
## pointer and a keyboard and reads as a target to `UiInteractionDriver.interactable()` - the one
## question this window keeps failing: whether a control can be reached at all. The chevron is part
## of the button's text rather than an icon, so the state of the section is in the label a
## translator already owns.

#region Signals
## The player folded or unfolded the section. `open` is the state it is in now.
signal toggled(open: bool)
#endregion

#region Constants
const TITLE_FONT_SIZE: int = 13
const TITLE_COLOR: Color = HudOptionsChrome.SECTION_TEXT
const ACCENT: Color = HudOptionsChrome.ACCENT
const BAND_BG: Color = HudOptionsChrome.SECTION_BG
const BORDER_WIDTH: int = 2
const BAND_PAD_H: float = 6.0
const BAND_PAD_V: float = 3.0
## The gap between the band and the body under it.
const ROW_SEPARATION: int = 6
const GLYPH_FOLDED: String = "▸ "
const GLYPH_OPEN: String = "▾ "
#endregion

#region Public Variables
## The band the player clicks. A button, so a test can press the real one.
var header: Button
## What the section holds. A caller fills this once, after `setup`.
var body: VBoxContainer
#endregion

#region Private Variables
var _title: String = ""
var _open: bool = false
#endregion

#region Lifecycle Methods
func _init() -> void:
	name = "FoldSection"
	add_theme_constant_override("separation", ROW_SEPARATION)
	header = Button.new()
	header.name = "Header"
	header.alignment = HORIZONTAL_ALIGNMENT_LEFT
	header.focus_mode = Control.FOCUS_NONE
	header.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	header.add_theme_font_size_override("font_size", TITLE_FONT_SIZE)
	header.add_theme_color_override("font_color", TITLE_COLOR)
	header.add_theme_color_override("font_hover_color", Color.WHITE)
	# Every state has to be overridden: the built-in button theme draws a rounded, lighter box, and
	# the band is the same square accent-underlined strip the window's own headings wear.
	for state_name: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		header.add_theme_stylebox_override(state_name, _band_box(state_name))
	header.pressed.connect(_on_header_pressed)
	add_child(header)

	body = VBoxContainer.new()
	body.name = "Body"
	body.add_theme_constant_override("separation", ROW_SEPARATION)
	add_child(body)
#endregion

#region Public Methods
## Names the section and sets whether it starts folded away.
func setup(title: String, open: bool) -> void:
	_title = title
	_render()
	set_open(open)


## Retitles the section, keeping its fold state. Used for the stash count, which changes as the bag
## does.
func set_title(title: String) -> void:
	_title = title
	_render()


## The title as written, without the chevron the band wears.
func title_text() -> String:
	return _title


## True while the body is showing.
func is_open() -> bool:
	return _open


## Shows or hides the body.
func set_open(open: bool) -> void:
	_open = open
	body.visible = open
	_render()
	if open:
		toggled.emit(true)
	else:
		toggled.emit(false)


## Folds an open section away and opens a folded one.
func toggle() -> void:
	set_open(not _open)
#endregion

#region Private Methods
func _render() -> void:
	header.text = (GLYPH_OPEN if _open else GLYPH_FOLDED) + _title


func _band_box(state_name: String) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = BAND_BG
	if state_name == "hover" or state_name == "focus":
		box.bg_color = BAND_BG.lightened(0.10)
	elif state_name == "pressed":
		box.bg_color = BAND_BG.lightened(0.18)
	elif state_name == "disabled":
		box.bg_color = BAND_BG.darkened(0.25)
	box.border_color = ACCENT
	box.set_border_width_all(0)
	box.border_width_bottom = BORDER_WIDTH
	box.set_corner_radius_all(0)
	box.content_margin_left = BAND_PAD_H
	box.content_margin_right = BAND_PAD_H
	box.content_margin_top = BAND_PAD_V
	box.content_margin_bottom = BAND_PAD_V
	return box
#endregion

#region Signal Handlers
func _on_header_pressed() -> void:
	toggle()
#endregion
