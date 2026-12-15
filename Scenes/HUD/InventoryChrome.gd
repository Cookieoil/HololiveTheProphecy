class_name InventoryChrome
extends RefCounted
## The boxes the shared inventory draws its surfaces with: the panel that holds the window, the well a
## grid, an inspector or a stash tray sits in, and the chip a stash entry wears.
##
## Kept out of `Scenes/HUD/InventoryPopup.gd` because the window is already at its size ceiling and
## because the palette is one set of numbers - a well in the bag column and a well in the detail
## column have to be the same well, and a second copy of these margins is how they stop being one.

#region Constants
## The palette the pile viewer and the debug palette share, so the panels are one chrome.
const PANEL_BG: Color = DebugMenuPopup.PANEL_BG
const PANEL_BORDER: Color = DebugMenuPopup.PANEL_BORDER
## The recessed surface the grid, the inspector and the stash tray sit in: one step below the panel.
const WELL_BG: Color = Color(0.055, 0.065, 0.085, 1.0)
const WELL_BORDER: Color = Color(0.20, 0.25, 0.32, 1.0)
const CHIP_ALPHA: float = 0.18
## The rail a collapsible sidebar keeps on the window's left edge.
const RAIL_BG: Color = Color(0.075, 0.090, 0.115, 1.0)
const RAIL_BORDER: Color = Color(0.162, 0.204, 0.260, 1.0)
## The drawer a sidebar section opens onto the main area, one step above the rail.
const DRAWER_BG: Color = Color(0.086, 0.102, 0.128, 1.0)
## A segmented switch cell (Items / Stones); the selected one wears the accent underline.
const SEGMENT_BG: Color = Color(0.075, 0.090, 0.115, 1.0)
const SEGMENT_SELECTED_BG: Color = Color(0.130, 0.180, 0.240, 1.0)
const SEGMENT_BORDER: Color = Color(0.20, 0.25, 0.32, 1.0)
const ACCENT: Color = Color(0.34, 0.62, 0.80, 0.9)
const ACCENT_BRIGHT: Color = Color(0.62, 0.88, 1.0)
## The frame an item wears while it is locked in the viewer for socketing.
const LOCK_ACCENT: Color = Color(0.96, 0.78, 0.34, 0.95)
## The heading band above the grid and the tray, at the options window's band tones.
const BAND_BG: Color = Color(0.13, 0.19, 0.26, 1.0)
const BAND_TEXT: Color = Color(0.74, 0.86, 0.97)
const BAND_FONT_SIZE: int = 13
const BAND_WIDTH: int = 2
const BAND_PAD_H: float = 6.0
const BAND_PAD_V: float = 2.0
#endregion

#region Public Methods
## The window's own surface.
static func panel_box(radius: int, border_width: int) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = PANEL_BG
	box.border_color = PANEL_BORDER
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(radius)
	return box


## A recessed surface with the same padding on every edge.
static func well_box(pad: int, radius: int, border_width: int) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = WELL_BG
	box.border_color = WELL_BORDER
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(radius)
	box.content_margin_left = float(pad)
	box.content_margin_right = float(pad)
	box.content_margin_top = float(pad)
	box.content_margin_bottom = float(pad)
	return box


## A stash chip in the fill of the item it carries. The fill is decided by `InventoryItemVisuals`,
## which is what knows a component from a finished item, and the border is the one its tiles wear.
static func chip_box(
	fill: Color, border: Color, radius: int, pad_h: float, pad_v: float
) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(fill.r, fill.g, fill.b, CHIP_ALPHA)
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	box.content_margin_left = pad_h
	box.content_margin_right = pad_h
	box.content_margin_top = pad_v
	box.content_margin_bottom = pad_v
	return box


## The sidebar rail: a recessed strip one step below the panel, separated from the main area.
static func rail_box() -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = RAIL_BG
	box.border_color = RAIL_BORDER
	box.border_width_right = 1
	box.set_corner_radius_all(0)
	return box


## The drawer a sidebar section opens onto the main area: the panel tone with even padding.
static func drawer_box(pad: int) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = DRAWER_BG
	box.border_color = RAIL_BORDER
	box.set_border_width_all(1)
	box.set_corner_radius_all(0)
	box.content_margin_left = float(pad)
	box.content_margin_right = float(pad)
	box.content_margin_top = float(pad)
	box.content_margin_bottom = float(pad)
	return box


## A segment of the Items / Stones switch: the selected one is filled and underlined; `lit` is the
## hover and press state, a step brighter than the resting segment.
static func segment_box(selected: bool, lit: bool = false) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = SEGMENT_SELECTED_BG if selected else SEGMENT_BG
	box.border_color = ACCENT_BRIGHT if selected else SEGMENT_BORDER
	if lit:
		box.bg_color = box.bg_color.lightened(0.10)
		box.border_color = box.border_color.lightened(0.25)
	box.set_border_width_all(1)
	box.border_width_bottom = 2 if selected else 1
	box.set_corner_radius_all(0)
	box.content_margin_left = 8.0
	box.content_margin_right = 8.0
	box.content_margin_top = 2.0
	box.content_margin_bottom = 2.0
	return box


## The inspector's well while an item is locked: the same well, framed in the lock accent.
static func locked_well_box(pad: int) -> StyleBoxFlat:
	var box: StyleBoxFlat = well_box(pad, 0, 2)
	box.border_color = LOCK_ACCENT
	return box


## The heading band above the grid and the tray, matching the options window's bands.
static func band_box() -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = BAND_BG
	box.border_color = ACCENT
	box.border_width_bottom = BAND_WIDTH
	box.set_corner_radius_all(0)
	box.content_margin_left = BAND_PAD_H
	box.content_margin_right = BAND_PAD_H
	box.content_margin_top = BAND_PAD_V
	box.content_margin_bottom = BAND_PAD_V
	return box


## Opens a heading band on `page` and returns the row inside it, so a caller can put a control - the
## rotate button - on the same line as the title.
static func add_band(page: VBoxContainer, band_name: String, text: String) -> HBoxContainer:
	var band: PanelContainer = PanelContainer.new()
	band.name = band_name
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.add_theme_stylebox_override("panel", band_box())
	page.add_child(band)
	var row: HBoxContainer = HBoxContainer.new()
	row.name = band_name + "Row"
	row.add_theme_constant_override("separation", 8)
	band.add_child(row)
	var label: Label = Label.new()
	label.name = "BandLabel"
	label.text = text
	label.add_theme_font_size_override("font_size", BAND_FONT_SIZE)
	label.add_theme_color_override("font_color", BAND_TEXT)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(label)
	return row
#endregion
