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
#endregion
